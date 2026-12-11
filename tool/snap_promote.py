#!/usr/bin/env python3
"""Releases to a channel (stable by default) the Snap Store revision that
carries a given version, already uploaded to a test channel by the
pipeline: the very build that was tested, without uploading it again.

The lower channels follow (beta and edge for alpha, up to edge for prod),
so that nobody tracking them stays on an older build than the one they
should get: a lower channel gets the revision only when the build it holds
has a smaller build number (or it holds none). The requested channel always
gets it, which also allows a rollback there.

On a release to stable, the Snap Store also updates the listing (title,
summary, description, icon, links) from that revision.

Environment: SNAPCRAFT_STORE_CREDENTIALS.
Usage: python3 tool/snap_promote.py --version 2.0.0+87 [--channel stable]
"""

import argparse
import re
import subprocess
import sys

SNAP = "money-converter"
# From the lowest to the highest risk level... and back: edge < beta <
# candidate < stable.
CHANNELS = ["edge", "beta", "candidate", "stable"]


def build_number(version):
    """2.1.0+120 -> 120, or None."""
    match = re.search(r"\+(\d+)$", version or "")
    return int(match.group(1)) if match else None


def rows(listing):
    """The rows of `snapcraft list-revisions` as dicts keyed by the header."""
    lines = [line for line in listing.splitlines() if line.strip()]
    if not lines:
        return []
    header = [name.strip().rstrip(".").lower() for name in re.split(r"\s{2,}", lines[0].strip())]
    return [dict(zip(header, re.split(r"\s{2,}", line.strip()))) for line in lines[1:]]


def current_builds(listing, arch="amd64"):
    """{channel: build number} of the revisions now released in each channel
    (marked with * in the Channels column) of the default track."""
    current = {}
    for row in rows(listing):
        if arch not in row.get("arches", arch):
            continue
        for channel in re.split(r",\s*", row.get("channels", "")):
            if not channel.endswith("*"):
                continue
            name = channel[:-1].removeprefix("latest/")
            if name in CHANNELS:
                current[name] = build_number(row.get("version"))
    return current


def channels_to_release(target, build, current):
    """The requested channel, then each lower channel whose build is older."""
    channels, skipped = [target], []
    for channel in reversed(CHANNELS[:CHANNELS.index(target)]):
        held = current.get(channel)
        if held is None or held < build:
            channels.append(channel)
        else:
            skipped.append((channel, held))
    return channels, skipped


def find_revision(listing, version, arch="amd64"):
    """Revision number for `version` in the output of
    `snapcraft list-revisions`, or None."""
    lines = [line for line in listing.splitlines() if line.strip()]
    if not lines:
        return None
    header = [name.strip().rstrip(".").lower() for name in re.split(r"\s{2,}", lines[0].strip())]
    try:
        rev_col, version_col = header.index("rev"), header.index("version")
    except ValueError:
        return None
    arch_col = header.index("arches") if "arches" in header else None
    for line in lines[1:]:
        cells = re.split(r"\s{2,}", line.strip())
        if len(cells) <= max(rev_col, version_col):
            continue
        if cells[version_col] != version:
            continue
        if arch_col is not None and len(cells) > arch_col and arch not in cells[arch_col]:
            continue
        if cells[rev_col].isdigit():
            return int(cells[rev_col])
    return None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--version", required=True, help="snap version, e.g. 2.0.0+87")
    parser.add_argument("--channel", default="stable", choices=CHANNELS)
    args = parser.parse_args()

    listing = subprocess.run(["snapcraft", "list-revisions", SNAP],
                             capture_output=True, text=True, check=True).stdout
    revision = find_revision(listing, args.version)
    if revision is None:
        print(listing)
        sys.exit(f"No revision of {SNAP} with version {args.version}: was it uploaded "
                 "by the pipeline (SNAP_STORE_ENABLED)?")
    build = build_number(args.version)
    channels, skipped = channels_to_release(args.channel, build, current_builds(listing))
    for channel, held in skipped:
        print(f"{channel}: keeps build {held}, newer than {build}")
    print(f"Releasing revision {revision} ({args.version}) to {', '.join(channels)}")
    subprocess.run(["snapcraft", "release", SNAP, str(revision), ",".join(channels)], check=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
