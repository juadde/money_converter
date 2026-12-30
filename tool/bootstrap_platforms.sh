#!/usr/bin/env bash
# Generates the android/, ios/, macos/, web/, windows/ and linux/ folders with `flutter create`, then
# applies the few changes the app needs. Safe to run several times.
set -euo pipefail
cd "$(dirname "$0")/.."

flutter create \
  --platforms=android,ios,macos,web,windows,linux \
  --org com.juadde \
  --project-name moneyconverter \
  .

# Release builds need the INTERNET permission (the template only adds it to
# debug builds).
MANIFEST=android/app/src/main/AndroidManifest.xml
if [ -f "$MANIFEST" ] && ! grep -q 'android.permission.INTERNET' "$MANIFEST"; then
  perl -0pi -e 's|<application|<uses-permission android:name="android.permission.INTERNET"/>\n    <application|' "$MANIFEST"
fi

# Display name on the home screen.
if [ -f "$MANIFEST" ]; then
  perl -pi -e 's|android:label="moneyconverter"|android:label="Money Converter"|' "$MANIFEST"
fi

# Window title on the desktop builds.
if [ -f linux/runner/my_application.cc ]; then
  perl -pi -e 's|"moneyconverter"|"Money Converter"|g' linux/runner/my_application.cc
fi
if [ -f windows/runner/main.cpp ]; then
  perl -pi -e 's|L"moneyconverter"|L"Money Converter"|g' windows/runner/main.cpp
fi
# Windows executable details (a code signing service checks that the product
# name of what it signs is the project name).
if [ -f windows/runner/Runner.rc ]; then
  perl -pi -e 's#(VALUE "(?:FileDescription|ProductName)", )"moneyconverter"#$1"Money Converter"#;
                s#(VALUE "CompanyName", )"[^"]*"#$1"juadde"#;
                s#(VALUE "LegalCopyright", )"[^"]*"#$1"Copyright (C) juadde. GNU GPL v3."#' windows/runner/Runner.rc
fi

# App name on iOS (home screen) and macOS (the .app and its menu).
if [ -f ios/Runner/Info.plist ]; then
  perl -0pi -e 's|(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)|$1Money Converter$2|' ios/Runner/Info.plist
fi
if [ -f macos/Runner/Configs/AppInfo.xcconfig ]; then
  perl -pi -e 's|^PRODUCT_NAME = .*|PRODUCT_NAME = Money Converter|' macos/Runner/Configs/AppInfo.xcconfig
fi

# The macOS app runs in the App Sandbox, which blocks outgoing connections
# unless the entitlement is there (needed to download the rates).
for entitlements in macos/Runner/Release.entitlements macos/Runner/DebugProfile.entitlements; do
  if [ -f "$entitlements" ] && ! grep -q 'com.apple.security.network.client' "$entitlements"; then
    perl -0pi -e 's|</dict>|\t<key>com.apple.security.network.client</key>\n\t<true/>\n</dict>|' "$entitlements"
  fi
done

# Web app: name and description (browser tab, search engines, link previews,
# installed app). The page is shared by the 8 languages: English here, the app
# then sets the tab title in its own language.
if [ -f web/index.html ]; then
  WEB_DESCRIPTION='Free currency converter with the official reference rates of the European Central Bank. No ads, no account, no trackers.'
  export WEB_DESCRIPTION
  perl -0pi -e '
    s|<title>moneyconverter</title>|<title>Money Converter</title>|;
    s|(name="apple-mobile-web-app-title" content=")moneyconverter"|$1Money Converter"|;
    s|<meta name="description" content="A new Flutter project.">|<meta name="description" content="$ENV{WEB_DESCRIPTION}">\n  <meta name="theme-color" content="#1E8E4E">\n  <meta property="og:title" content="Money Converter">\n  <meta property="og:description" content="$ENV{WEB_DESCRIPTION}">\n  <meta property="og:type" content="website">\n  <meta property="og:image" content="https://juadde.github.io/money_converter/icons/Icon-512.png">|;
  ' web/index.html
  perl -0pi -e '
    s|("(?:short_)?name": )"moneyconverter"|$1"Money Converter"|g;
    s|("description": )"A new Flutter project."|$1"$ENV{WEB_DESCRIPTION}"|;
    s|("orientation": )"portrait-primary"|$1"any"|;
  ' web/manifest.json
  if grep -qE 'moneyconverter|A new Flutter project' web/index.html web/manifest.json; then
    echo "The Flutter web template changed: update tool/bootstrap_platforms.sh." >&2
    exit 1
  fi
fi

# App icons (config in pubspec.yaml).
flutter pub get
dart run flutter_launcher_icons
