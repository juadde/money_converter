**English** | [Français](README.fr.md) | [Deutsch](README.de.md) | [Español](README.es.md) | [Italiano](README.it.md) | [Polski](README.pl.md) | [Română](README.ro.md) | [Lietuvių](README.lt.md)

# Money Converter

Currency converter based on the
[euro foreign exchange reference rates of the European Central Bank](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.en.html),
published as open data every working day around 16:00 CET.

Flutter app: Android, iOS, macOS, web, Windows and Linux from a single code base.

## Get the app

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [Web app](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [GitHub releases](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows: the [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) version is signed; the zip of the GitHub releases is not (Windows SmartScreen may ask for confirmation).

## Features

- Live conversion while typing, between the euro and every currency the European Central Bank publishes.
- Currencies pegged to the euro (CFA and CFP francs, Cape Verdean escudo, Comorian franc, Bosnia-Herzegovina convertible mark, dobra) and the Kyrgyzstani som at the official rate of its central bank.
- Search by code or name, swap the pair, recent currencies first, tap the result to copy it.
- Links to a conversion (`?from=EUR&to=JPY&amount=50`) to share or bookmark.
- Rates of the day and a chart of the last week, month or three months.
- Works offline with the last saved rates.
- 8 languages, light and dark theme; no ads, no account, no tracking.

## Where the rates come from

Every working day around 16:00 CET, the European Central Bank publishes its euro reference rates. The app downloads them from the ECB, or from a copy on this project's site when the ECB cannot be reached, and keeps the last ones for offline use. A currency the ECB does not publish takes the official rate of its country's central bank: today the Kyrgyzstani som, from the National Bank of the Kyrgyz Republic. [Privacy policy](https://juadde.github.io/money_converter/privacy.html).

## Development

The `android/`, `ios/`, `macos/`, `web/`, `windows/` and `linux/` folders are not versioned: a script generates them with `flutter create` and applies the settings the app needs (Internet permission, app name, icons).

```sh
bash tool/bootstrap_platforms.sh
flutter pub get
flutter test
flutter run
```

To run the web version locally, it needs a `rates.json` next to the app, or a fallback URL:

```sh
python3 tool/ecb_to_json.py --output web/rates.json
flutter run -d chrome
```

## Security

Found a security problem? Please do not open a public issue: report it privately on GitHub with [Security → Report a vulnerability](https://github.com/juadde/money_converter/security/advisories/new), giving the affected version and platform, the steps to reproduce and the impact you see. You get an answer within 7 days and an assessment within 30 days, and you are credited in the advisory unless you prefer not to be. Please leave time for a fix before making it public. Supported versions and scope: [SECURITY.md](SECURITY.md).

Every release file comes with a build provenance and an SBOM attestation: `gh attestation verify <file> -R juadde/money_converter`.

## Maintaining

How the project is built, published and set up (continuous integration, stores, release channels): [docs/MAINTAINING.md](docs/MAINTAINING.md).

## License

Copyright (C) 2026 Julien Addé

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version (`GPL-3.0-or-later`).

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the [LICENSE](LICENSE) file for more details.
