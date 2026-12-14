#!/usr/bin/env python3
"""Writes the Chocolatey package of the Windows app from choco/: the nuspec
(version, description, release notes) and the install script, which
downloads the zip of the GitHub release and checks its SHA-256.

The package version is <version>.<build> (2.2.2.153): Chocolatey needs a new
version for every package, and the build number keeps increasing.

The description is the English store listing (full_description.txt) and the
release notes its changelog, both of that build. --url points at a local
file for the install test of the pipeline; by default, the zip of the
release.

Usage:
    python3 tool/choco_package.py --zip dist/money-converter-windows-x64.zip \\
        --version 2.2.2 --build 153 --tag v2.2.2-153 --commit <sha> \\
        [--owner juadde] [--url URL] [--metadata fastlane/metadata/android] \\
        --output choco/out
"""

import argparse
import hashlib
import pathlib
import re
import shutil
import sys
from xml.sax.saxutils import escape

ROOT = pathlib.Path(__file__).resolve().parent.parent
RELEASES = "https://github.com/juadde/money_converter/releases/download"
ZIP = "money-converter-windows-x64.zip"


def sha256(path):
    return hashlib.sha256(pathlib.Path(path).read_bytes()).hexdigest()


def render(template, values):
    """The template with every @NAME@ replaced; fails on a missing value."""
    missing = sorted(set(re.findall(r"@([A-Z_0-9]+)@", template)) - set(values))
    if missing:
        sys.exit(f"No value for {', '.join(missing)}")
    return re.sub(r"@([A-Z_0-9]+)@", lambda m: str(values[m.group(1)]), template)


def package_version(version, build):
    """<version>.<build>, for a version a.b.c."""
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        sys.exit(f"Not an a.b.c version: {version}")
    return f"{version}.{build}"


def listing_text(metadata, name):
    path = pathlib.Path(metadata) / "en-US" / name
    return path.read_text(encoding="utf-8").strip() if path.is_file() else ""


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--zip", required=True, type=pathlib.Path)
    parser.add_argument("--version", required=True)
    parser.add_argument("--build", required=True, type=int)
    parser.add_argument("--tag", required=True)
    parser.add_argument("--commit", required=True)
    parser.add_argument("--owner", default="juadde")
    parser.add_argument("--url", help="where the install downloads the zip (default: the release)")
    parser.add_argument("--metadata", default=str(ROOT / "fastlane/metadata/android"))
    parser.add_argument("--output", required=True, type=pathlib.Path)
    args = parser.parse_args()
    values = {
        "PACKAGE_VERSION": package_version(args.version, args.build),
        "VERSION": args.version, "BUILD": args.build, "TAG": args.tag, "COMMIT": args.commit,
        "OWNER": escape(args.owner),
        "URL": args.url or f"{RELEASES}/{args.tag}/{ZIP}",
        "SHA256": sha256(args.zip),
        "DESCRIPTION": escape(listing_text(args.metadata, "full_description.txt")),
        "RELEASE_NOTES": escape(listing_text(args.metadata, "changelogs/default.txt")),
    }
    if not values["DESCRIPTION"]:
        sys.exit("No full_description.txt in the en-US listing")
    out = args.output
    if out.exists():
        shutil.rmtree(out)
    (out / "tools").mkdir(parents=True)
    source = ROOT / "choco"
    (out / "money-converter.nuspec").write_text(
        render((source / "money-converter.nuspec.in").read_text(encoding="utf-8"), values),
        encoding="utf-8")
    (out / "tools/chocolateyinstall.ps1").write_text(
        render((source / "tools/chocolateyinstall.ps1.in").read_text(encoding="utf-8"), values),
        encoding="utf-8")
    shutil.copy(source / "tools/chocolateyuninstall.ps1", out / "tools")
    print(f"{out}: money-converter {values['PACKAGE_VERSION']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
