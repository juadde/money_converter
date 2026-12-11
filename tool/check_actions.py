#!/usr/bin/env python3
"""Fails when a workflow uses an older major version of a GitHub Action.

Every `uses: owner/repo[/path]@vN` of .github/workflows and of the local
actions (.github/actions) is compared with
the newest major tag (vN) of the action's repository, read with
`git ls-remote` (no token needed for public actions). Dependabot opens the
update pull requests; this check makes the build say so in the meantime.
It also fails when the tag does not exist (some actions publish only vX.Y.Z
tags, without a moving vN tag).

Tools installed with `go install github.com/owner/repo/...@vX.Y.Z` (nFPM)
are pinned to an exact version, which Dependabot does not follow: they are
compared with the newest vX.Y.Z tag of their repository.
"""

import pathlib
import re
import subprocess
import sys

USES = re.compile(r"^\s*-?\s*uses:\s*([\w.-]+/[\w.-]+)(?:/[\w./-]+)?@(\S+)", re.M)
GO_INSTALL = re.compile(r"go install github\.com/([\w.-]+/[\w.-]+)(?:/[\w./-]+)?@v(\d+\.\d+\.\d+)")


def tags(repo):
    return subprocess.run(
        ["git", "ls-remote", "--tags", f"https://github.com/{repo}"],
        capture_output=True, text=True, check=True, timeout=60).stdout


def newest_version(listing):
    """The highest vX.Y.Z release tag of a `git ls-remote --tags` listing."""
    versions = [tuple(map(int, v)) for v in
                re.findall(r"refs/tags/v(\d+)\.(\d+)\.(\d+)(?:\^\{\})?$", listing, re.M)]
    return max(versions) if versions else None


def newest_major(listing):
    """The highest major N of the vN[.x[.y]] tags of a `git ls-remote --tags` listing."""
    majors = {int(m) for m in re.findall(r"refs/tags/v(\d+)(?:\.\d+)*(?:\^\{\})?$", listing, re.M)}
    return max(majors) if majors else None


def has_tag(listing, ref):
    """Whether `ref` is a tag of the listing (a `uses:` of a missing tag fails the job)."""
    return re.search(rf"refs/tags/{re.escape(ref)}(?:\^\{{\}})?$", listing, re.M) is not None


def main():
    used = {}
    workflows = sorted(pathlib.Path(".github/workflows").glob("*.y*ml"))
    workflows += sorted(pathlib.Path(".github/actions").glob("*/action.y*ml"))
    for workflow in workflows:
        for repo, ref in USES.findall(workflow.read_text(encoding="utf-8")):
            used.setdefault((repo, ref), []).append(str(workflow))
    problems = 0
    for (repo, ref), files in sorted(used.items()):
        match = re.fullmatch(r"v(\d+)(?:\.\d+)*", ref)
        if not match:
            print(f"::notice::{repo}@{ref} is not a version tag, not checked")
            continue
        listing = tags(repo)
        if not has_tag(listing, ref):
            problems += 1
            print(f"::error::{repo}@{ref} in {', '.join(files)}: no such tag")
            continue
        latest = newest_major(listing)
        if latest is not None and int(match.group(1)) < latest:
            problems += 1
            print(f"::error::{repo}@{ref} in {', '.join(files)}: v{latest} is available")
        else:
            print(f"{repo}@{ref}: up to date")
    pinned = {}
    for workflow in workflows:
        for repo, version in GO_INSTALL.findall(workflow.read_text(encoding="utf-8")):
            pinned.setdefault((repo, version), []).append(str(workflow))
    for (repo, version), where in sorted(pinned.items()):
        latest = newest_version(tags(repo))
        if latest and tuple(map(int, version.split("."))) < latest:
            problems += 1
            newest = ".".join(map(str, latest))
            print(f"::error::{repo} v{version} (go install) in {', '.join(where)}: v{newest} is available")
        else:
            print(f"{repo} v{version}: up to date")
    if problems:
        print(f"{problems} action(s) or tool(s) not up to date.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
