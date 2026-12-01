#!/usr/bin/env python3
"""Fills snap/snapcraft.yaml with the version and the English store texts
(summary and description from the Google Play listing), so that every snap
sent to the Snap Store carries its up-to-date listing: the store updates the
title, summary, description, icon, license and links from the snap on
release (setting "Update metadata on release" in the snap's listing page).

Usage: python3 tool/snap_metadata.py --version 2.0.0+80
"""

import argparse
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SNAPCRAFT = ROOT / "snap/snapcraft.yaml"
PLAY = ROOT / "fastlane/metadata/android/en-US"
SUMMARY_LIMIT = 78
DESCRIPTION_LIMIT = 4096


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--version", help="snap version (default: keep the current one)")
    args = parser.parse_args()

    summary = (PLAY / "short_description.txt").read_text(encoding="utf-8").strip()
    description = (PLAY / "full_description.txt").read_text(encoding="utf-8").strip()
    errors = []
    if len(summary) > SUMMARY_LIMIT:
        errors.append(f"summary: {len(summary)} characters, limit {SUMMARY_LIMIT}")
    if len(description) > DESCRIPTION_LIMIT:
        errors.append(f"description: {len(description)} characters, limit {DESCRIPTION_LIMIT}")
    if errors:
        sys.exit("\n".join(errors))

    text = SNAPCRAFT.read_text(encoding="utf-8")
    block = "description: |\n" + "\n".join(
        ("  " + line) if line else "" for line in description.splitlines()) + "\n"
    text, n = re.subn(r"^description: \|\n(?:(?:  .*)?\n)*?(?=\S)", block, text, count=1, flags=re.M)
    if n != 1:
        sys.exit("description block not found in snap/snapcraft.yaml")
    text = re.sub(r"^summary: .*$", "summary: " + summary.replace("'", "''").join("''"), text,
                  count=1, flags=re.M)
    if args.version:
        text = re.sub(r"^version: .*$", f"version: '{args.version}'", text, count=1, flags=re.M)
    SNAPCRAFT.write_text(text, encoding="utf-8")
    print(f"snap/snapcraft.yaml: summary, description ({len(description)} characters)"
          + (f", version {args.version}" if args.version else ""))


if __name__ == "__main__":
    main()
