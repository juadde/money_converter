# Security policy

## Supported versions

Only the latest version is supported: the latest [GitHub release](https://github.com/juadde/money_converter/releases/latest), the web app at https://juadde.github.io/money_converter/ and the current store versions (Google Play, Microsoft Store, Snap Store). Fixes are not backported to older builds.

## Reporting a vulnerability

Please **do not open a public issue**: report it privately with [Security → Report a vulnerability](https://github.com/juadde/money_converter/security/advisories/new). What to include and what to expect are in the [README](README.md#security), available in every language of the app.

## Scope

In scope:

- the app's code in this repository, on every platform;
- the build and release workflows (`.github/workflows`), including signing and the published files;
- the rates data published on GitHub Pages (`rates.json`).

Out of scope:

- the European Central Bank feed itself, GitHub, the app stores and other third-party services: report to them directly;
- vulnerabilities in dependencies with no impact on this app. Those are tracked automatically (Dependabot and the security scans of the pipeline, see [docs/MAINTAINING.md](docs/MAINTAINING.md#security-and-sbom)).

## What the app handles

The app has no accounts, no analytics and no server of its own. It only downloads public exchange rates from the European Central Bank and their backup copy on GitHub Pages, and stores the amounts, the chosen currencies and the language on the device. See the [privacy policy](https://juadde.github.io/money_converter/privacy.html).
