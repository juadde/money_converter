#!/usr/bin/env python3
"""Fails when a workflow uses an older major version of a GitHub Action, or
an action that is not pinned to a commit.

Every `uses: owner/repo[/path]@<commit> # vX.Y.Z` of .github/workflows and of
the local actions (.github/actions) is compared with the tags of the action's
repository, read with `git ls-remote` (no token needed for public actions):
- the commit is the one of the tag in the comment: a tag can be moved to other
  code, a commit cannot. Not checked for a moving tag (vN), for the actions
  that publish nothing more precise;
- the major version is the newest one. Dependabot opens the update pull
  requests (commit and comment); this check makes the build say so meanwhile.

Tools installed with `go install github.com/owner/repo/...@vX.Y.Z` (nFPM) or
`gem install name -v X.Y.Z` (fastlane) are pinned to an exact version, which
Dependabot does not follow: they are compared with the newest X.Y.Z tag of
their repository.
"""

import pathlib
import re
import subprocess
import sys

USES = re.compile(r"^\s*-?\s*uses:\s*([\w.-]+/[\w.-]+)(?:/[\w./-]+)?@(\S+)(?:[ \t]+#[ \t]*(\S+))?", re.M)
COMMIT = re.compile(r"[0-9a-f]{40}")
GO_INSTALL = re.compile(r"go install github\.com/([\w.-]+/[\w.-]+)(?:/[\w./-]+)?@v(\d+\.\d+\.\d+)")
GEM_INSTALL = re.compile(r"gem install ([\w-]+)(?: -v (\d+\.\d+\.\d+))?")
# The repository of each gem the workflows install.
GEMS = {"fastlane": "fastlane/fastlane"}


def tags(repo):
    return subprocess.run(
        ["git", "ls-remote", "--tags", f"https://github.com/{repo}"],
        capture_output=True, text=True, check=True, timeout=60).stdout


def newest_version(listing):
    """The highest X.Y.Z or vX.Y.Z release tag of a `git ls-remote --tags` listing."""
    versions = [tuple(map(int, v)) for v in
                re.findall(r"refs/tags/v?(\d+)\.(\d+)\.(\d+)(?:\^\{\})?$", listing, re.M)]
    return max(versions) if versions else None


def newest_major(listing):
    """The highest major N of the vN[.x[.y]] tags of a `git ls-remote --tags` listing."""
    majors = {int(m) for m in re.findall(r"refs/tags/v(\d+)(?:\.\d+)*(?:\^\{\})?$", listing, re.M)}
    return max(majors) if majors else None


def has_tag(listing, ref):
    """Whether `ref` is a tag of the listing (a `uses:` of a missing tag fails the job)."""
    return re.search(rf"refs/tags/{re.escape(ref)}(?:\^\{{\}})?$", listing, re.M) is not None


def commit_of(listing, tag):
    """The commit of a tag of the listing: for an annotated tag, the peeled
    line (`^{}`) has it, not the line of the tag object."""
    commits = dict(reversed(line.split("\t", 1)) for line in listing.splitlines() if "\t" in line)
    return commits.get(f"refs/tags/{tag}^{{}}") or commits.get(f"refs/tags/{tag}")


def problem(listing, ref, version):
    """What is wrong with a `uses: action@ref # version`, or None."""
    if not COMMIT.fullmatch(ref):
        return "not pinned to a commit (action@<commit> # vX.Y.Z)"
    match = re.fullmatch(r"v(\d+)((?:\.\d+)*)", version or "")
    if not match:
        return "no version comment after the commit (# vX.Y.Z)"
    if not has_tag(listing, version):
        return f"no such tag {version}"
    if match.group(2) and commit_of(listing, version) != ref:
        return f"the commit is not the one of {version} ({commit_of(listing, version)})"
    latest = newest_major(listing)
    if latest is not None and int(match.group(1)) < latest:
        return f"v{latest} is available"
    return None


def main():
    used = {}
    workflows = sorted(pathlib.Path(".github/workflows").glob("*.y*ml"))
    workflows += sorted(pathlib.Path(".github/actions").glob("*/action.y*ml"))
    for workflow in workflows:
        for repo, ref, version in USES.findall(workflow.read_text(encoding="utf-8")):
            used.setdefault((repo, ref, version), set()).add(str(workflow))
    problems = 0
    listings = {repo: tags(repo) for repo in sorted({repo for repo, _, _ in used})}
    for (repo, ref, version), files in sorted(used.items()):
        name = f"{repo}@{ref[:12]} {version}".rstrip()
        found = problem(listings[repo], ref, version)
        if found:
            problems += 1
            print(f"::error::{name} in {', '.join(sorted(files))}: {found}")
        else:
            print(f"{name}: up to date")
    pinned = {}
    for workflow in workflows:
        text = workflow.read_text(encoding="utf-8")
        gems = [(GEMS[gem], version) for gem, version in GEM_INSTALL.findall(text)]
        for repo, version in GO_INSTALL.findall(text) + gems:
            pinned.setdefault((repo, version), []).append(str(workflow))
    for (repo, version), where in sorted(pinned.items()):
        if not version:
            problems += 1
            print(f"::error::{repo} in {', '.join(where)}: no exact version (gem install name -v X.Y.Z)")
            continue
        latest = newest_version(tags(repo))
        if latest and tuple(map(int, version.split("."))) < latest:
            problems += 1
            newest = ".".join(map(str, latest))
            print(f"::error::{repo} v{version} in {', '.join(where)}: v{newest} is available")
        else:
            print(f"{repo} v{version}: up to date")
    if problems:
        print(f"{problems} action(s) or tool(s) not up to date.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
