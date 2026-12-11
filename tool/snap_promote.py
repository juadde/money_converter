#!/usr/bin/env python3
"""Releases to a channel (stable by default) the Snap Store revision that
carries a given version, already uploaded to a test channel by the
pipeline: the very build that was tested, without uploading it again.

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
    parser.add_argument("--channel", default="stable")
    args = parser.parse_args()

    listing = subprocess.run(["snapcraft", "list-revisions", SNAP],
                             capture_output=True, text=True, check=True).stdout
    revision = find_revision(listing, args.version)
    if revision is None:
        print(listing)
        sys.exit(f"No revision of {SNAP} with version {args.version}: was it uploaded "
                 "by the pipeline (SNAP_STORE_ENABLED)?")
    print(f"Releasing revision {revision} ({args.version}) to {args.channel}")
    subprocess.run(["snapcraft", "release", SNAP, str(revision), args.channel], check=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
