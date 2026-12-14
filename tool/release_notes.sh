#!/usr/bin/env bash
# Prints the notes of a GitHub release (Markdown).
# Usage: tool/release_notes.sh <commit> > notes.md
set -euo pipefail
cd "$(dirname "$0")/.."
commit="${1:-HEAD}"
title=$(git log -1 --format=%s "$commit")
repo="${GITHUB_REPOSITORY:-juadde/money_converter}"

echo "**${title}**"
echo ""
echo "## What's new"
echo ""
cat fastlane/metadata/android/en-US/changelogs/default.txt
echo ""
echo "## Nouveautés"
echo ""
cat fastlane/metadata/android/fr-FR/changelogs/default.txt
echo ""
echo "## Downloads"
echo ""
echo "| File | Platform | How to install |"
echo "| --- | --- | --- |"
echo "| \`money-converter-android.apk\` | Android 5.0+ | Open the file on the phone (allow installs from this source). Signed with the developer's own key: uninstall a Google Play version first. |"
if [ "${WINDOWS_SIGNED:-}" = true ]; then
  echo "| \`money-converter-windows-x64.zip\` | Windows 10/11 (x64) | Unzip and run \`moneyconverter.exe\`. Signed: free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org) ([code signing policy](https://github.com/juadde/money_converter/blob/main/CODE_SIGNING.md)). |"
else
  echo "| \`money-converter-windows-x64.zip\` | Windows 10/11 (x64) | Unzip and run \`moneyconverter.exe\`. Not signed yet (SignPath Foundation application pending): Windows SmartScreen may ask for confirmation ([code signing policy](https://github.com/juadde/money_converter/blob/main/CODE_SIGNING.md)). |"
fi
echo "| \`money-converter-linux-x64.tar.gz\` | Linux (x64, GTK 3) | Extract and run \`./moneyconverter\`. |"
echo "| \`money-converter-linux-amd64.snap\` | Linux (snapd) | \`sudo snap install --dangerous money-converter-linux-amd64.snap\` |"
echo "| \`money-converter-linux-amd64.deb\` | Debian, Ubuntu, Linux Mint… (x64) | \`sudo apt install ./money-converter-linux-amd64.deb\` |"
echo "| \`money-converter-linux-x86_64.rpm\` | Fedora, openSUSE, RHEL… (x64) | \`sudo dnf install ./money-converter-linux-x86_64.rpm\` (openSUSE: \`sudo zypper install\`) |"
echo "| \`money-converter-linux-x86_64.pkg.tar.zst\` | Arch Linux, Manjaro… (x64) | \`sudo pacman -U money-converter-linux-x86_64.pkg.tar.zst\` |"
echo "| \`money-converter-macos.zip\` | macOS 10.15+ (Apple silicon and Intel) | Unzip and move \`Money Converter.app\` to Applications. Not notarized by Apple: the first time, macOS blocks it; open System Settings → Privacy & Security and select \"Open Anyway\". |"
echo "| \`money-converter-ios-unsigned.ipa\` | iOS 13+ | Not signed: only for sideloading tools that sign the app with your own Apple account. |"
echo "| \`money-converter-web.zip\` | Web | The web app files, served by GitHub Pages; to host them elsewhere, unzip and set \`<base href>\` in \`index.html\` to their address. |"
echo ""
echo "Web version: https://juadde.github.io/money_converter/ (tests: https://juadde.github.io/money_converter/preprod/ and https://juadde.github.io/money_converter/alpha/; newest build of main: https://juadde.github.io/money_converter/edge/)"
echo ""
echo "## Software bill of materials and provenance"
echo ""
echo "Each file comes with its SBOM (\`<file>.spdx.json\`, SPDX 2.3): the Dart and Flutter packages and other components it contains."
echo "Build provenance and SBOM attestations are signed with Sigstore. To check a file:"
echo ""
echo '```'
echo "gh attestation verify money-converter-android.apk -R ${repo}"
echo '```'
