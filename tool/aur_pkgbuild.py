#!/usr/bin/env python3
"""Writes the PKGBUILD of the money-converter-bin AUR package from
aur/PKGBUILD.in: version, build number, release tag, commit, maintainer and
the SHA-256 of every source (the Linux bundle of the release, and the menu
entry, icon and license of that commit, read here from the checkout).

The AUR keeps only build recipes, no binaries: the package downloads the
tar.gz of the GitHub release and installs it like the .deb/.rpm/Arch
packages of the pipeline (linux/packaging/nfpm.yaml).

Usage:
    python3 tool/aur_pkgbuild.py --bundle dist/money-converter-linux-x64.tar.gz \\
        --version 2.1.0 --build 125 --tag v2.1.0-125 --commit <sha> \\
        --maintainer "Name <email>" --output aur/out/PKGBUILD
"""

import argparse
import hashlib
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
FILES = {
    "SHA_DESKTOP": "linux/packaging/money-converter.desktop",
    "SHA_ICON": "snap/gui/icon.png",
    "SHA_LICENSE": "LICENSE",
}


def sha256(path):
    return hashlib.sha256(pathlib.Path(path).read_bytes()).hexdigest()


def render(template, values):
    """The template with every @NAME@ replaced; fails on a missing value."""
    missing = sorted(set(re.findall(r"@([A-Z_]+)@", template)) - set(values))
    if missing:
        sys.exit(f"No value for {', '.join(missing)}")
    return re.sub(r"@([A-Z_]+)@", lambda m: str(values[m.group(1)]), template)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--bundle", required=True, type=pathlib.Path)
    parser.add_argument("--version", required=True)
    parser.add_argument("--build", required=True, type=int)
    parser.add_argument("--tag", required=True)
    parser.add_argument("--commit", required=True)
    parser.add_argument("--maintainer", required=True)
    parser.add_argument("--output", required=True, type=pathlib.Path)
    args = parser.parse_args()
    if not re.fullmatch(r"[0-9a-zA-Z._]+", args.version):
        sys.exit(f"Not a valid pkgver: {args.version}")
    values = {
        "MAINTAINER": args.maintainer, "VERSION": args.version, "BUILD": args.build,
        "TAG": args.tag, "COMMIT": args.commit, "SHA_BUNDLE": sha256(args.bundle),
    }
    values.update({key: sha256(ROOT / path) for key, path in FILES.items()})
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(render((ROOT / "aur/PKGBUILD.in").read_text(encoding="utf-8"), values),
                           encoding="utf-8")
    print(f"{args.output}: money-converter-bin {args.version}-{args.build}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
