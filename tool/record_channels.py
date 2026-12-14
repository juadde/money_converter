#!/usr/bin/env python3
"""Records in the notes of a GitHub release when it reached each release
channel of each store, under a "Channels" heading:

    ## Channels

    - 2026-12-10 · alpha: Google Play closed testing
    - 2026-12-14 · prod: Snap Store stable

Every build of main is on edge (GitHub pre-release, Google Play internal
testing, Snap Store edge): only the promotions are recorded.

Usage:
    python3 tool/record_channels.py --tag v2.1.0-95 --level alpha --stores play,snap
(needs GH_TOKEN and GH_REPO for the gh CLI).
"""

import argparse
import datetime
import subprocess
import sys

HEADING = "## Channels"
LEVELS = ("alpha", "preprod", "prod")
# What each store calls the channel of each level.
CHANNELS = {
    "github": {
        "alpha": "GitHub pre-release · alpha",
        "preprod": "GitHub pre-release · preprod",
        "prod": "GitHub latest release",
    },
    "play": {
        "alpha": "Google Play closed testing",
        "preprod": "Google Play open testing",
        "prod": "Google Play production",
    },
    "msstore": {
        "alpha": "Microsoft Store package flight (alpha)",
        "preprod": "Microsoft Store gradual rollout",
        "prod": "Microsoft Store production",
    },
    "snap": {
        "alpha": "Snap Store beta",
        "preprod": "Snap Store candidate",
        "prod": "Snap Store stable",
    },
    "aur": {"prod": "AUR money-converter-bin"},
    "choco": {"prod": "Chocolatey money-converter (moderation)"},
    "web": {
        "alpha": "Web app /alpha/",
        "preprod": "Web app /preprod/",
        "prod": "Web app (root of GitHub Pages)",
    },
}


def describe(store, level):
    return CHANNELS.get(store, {}).get(level, f"{store} {level}")


def add_entries(body, level, stores, date):
    """The release notes with one line per store under the Channels
    heading, added once per store and level."""
    lines = body.rstrip("\n").split("\n") if body.strip() else []
    if HEADING not in lines:
        lines += ["", HEADING, ""]
    start = lines.index(HEADING) + 1
    end = start
    while end < len(lines) and not lines[end].startswith("## "):
        end += 1
    section = [line for line in lines[start:end] if line.strip()]
    for store in stores:
        channel = describe(store, level)
        if any(line.endswith(f" · {level}: {channel}") for line in section):
            continue
        section.append(f"- {date} · {level}: {channel}")
    lines[start:end] = [""] + section + ([""] if end < len(lines) else [])
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--tag", required=True)
    parser.add_argument("--level", required=True, choices=LEVELS)
    parser.add_argument("--stores", required=True, help="comma-separated: github,play,msstore,snap,web,aur,choco")
    parser.add_argument("--date", default=datetime.date.today().isoformat())
    args = parser.parse_args()
    stores = [store for store in args.stores.split(",") if store]
    if not stores:
        return 0
    body = subprocess.run(["gh", "release", "view", args.tag, "--json", "body", "--jq", ".body"],
                          capture_output=True, text=True, check=True).stdout
    subprocess.run(["gh", "release", "edit", args.tag, "--notes-file", "-"],
                   input=add_entries(body, args.level, stores, args.date), text=True, check=True)
    print(f"{args.tag}: {args.level} recorded for {', '.join(stores)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
