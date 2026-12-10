#!/usr/bin/env python3
"""Records in the notes of a GitHub release when it was put in production
on each store, under a "Production" heading:

    ## Production

    - 2026-12-10: Google Play
    - 2026-12-11: Microsoft Store

Usage:
    python3 tool/release_in_production.py --tag v2.0.0-87 --stores play,snap
(needs GH_TOKEN and GH_REPO for the gh CLI).
"""

import argparse
import datetime
import subprocess
import sys

HEADING = "## Production"
NAMES = {
    "github": "GitHub release (latest)",
    "play": "Google Play",
    "msstore": "Microsoft Store",
    "snap": "Snap Store (stable)",
}


def add_entries(body, stores, date):
    """The release notes with one line per store under the Production
    heading, added once per store."""
    lines = body.rstrip("\n").split("\n") if body.strip() else []
    if HEADING not in lines:
        lines += ["", HEADING, ""]
    start = lines.index(HEADING) + 1
    end = start
    while end < len(lines) and not lines[end].startswith("## "):
        end += 1
    section = [line for line in lines[start:end] if line.strip()]
    for store in stores:
        entry = f"- {date}: {NAMES.get(store, store)}"
        if entry not in section:
            section.append(entry)
    lines[start:end] = [""] + section + ([""] if end < len(lines) else [])
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--tag", required=True)
    parser.add_argument("--stores", required=True, help="comma-separated: github,play,msstore,snap")
    parser.add_argument("--date", default=datetime.date.today().isoformat())
    args = parser.parse_args()
    stores = [store for store in args.stores.split(",") if store]
    if not stores:
        return 0
    body = subprocess.run(["gh", "release", "view", args.tag, "--json", "body", "--jq", ".body"],
                          capture_output=True, text=True, check=True).stdout
    subprocess.run(["gh", "release", "edit", args.tag, "--notes-file", "-"],
                   input=add_entries(body, stores, args.date), text=True, check=True)
    print(f"{args.tag}: production recorded for {', '.join(stores)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
