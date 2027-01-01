# Maintaining Money Converter

How the app is built, published and set up: continuous integration, stores and release channels. The README (in 8 languages) is for users; this page, in English only, is for whoever maintains the project.

## Where the rates come from (details)

1. **ECB, directly**: `eurofxref-hist-90d.xml` (90 days, so today's rates and the history in one request).
2. **Fallback**: `rates.json`, a JSON copy of the same file, rebuilt by the `Scheduled` workflow and served by GitHub Pages next to the web app.
3. **Local cache**: the last response, shown at once when the app opens (or comes back to the foreground) and replaced as soon as newer rates arrive; nothing is downloaded when it is less than an hour old.

The ECB server sends no CORS header, so a browser cannot read its XML. The web version therefore reads `rates.json` directly (same origin).

**Kyrgyzstani som**: the `Scheduled` workflow also deploys `nbkr.json` (same layout as `rates.json`), the som value of the euro day by day from the NBKR: its history `dailyeng.xls` (last 100 days) and its current table `daily.xml` (the newest rate). Each rate is dated the day it applies from. Every build, the web one included, adds KGS from `nbkr.json` to each day of the rates it loads, with the rate in force that day (`tool/nbkr_to_json.py`, `withCurrenciesFrom`). If `nbkr.json` cannot be downloaded, KGS comes from the cache, and the ECB rates load anyway. The app itself never contacts the NBKR.

The fallback URL can be changed at build time:

```sh
flutter run --dart-define=RATES_FALLBACK_URL=https://example.org/rates.json
```

## Icon

The icon (a green banknote) is drawn in SVG in `assets/icon/`. After a change, render the PNGs again, then the platform icons:

```sh
rsvg-convert -w 1024 -h 1024 assets/icon/bill.svg -o assets/icon/icon.png
rsvg-convert -w 1024 -h 1024 assets/icon/bill_foreground.svg -o assets/icon/icon_foreground.png
dart run flutter_launcher_icons
```

## Code layout

| Folder | Content |
| --- | --- |
| `lib/models` | Rates of a day, snapshot, history of a pair, euro parities |
| `lib/data` | ECB XML and JSON parsing, HTTP sources, cache, repository with fallback, links to a conversion |
| `lib/state` | Riverpod providers (rates, remembered pair, amount, language, theme and recent currencies) |
| `lib/ui` | Main screen, currency picker, chart, flags |
| `lib/l10n` | Texts in the 8 languages |
| `screenshots` | Store screenshot generator |
| `fastlane/metadata/android` | Google Play listing in the 8 languages |
| `site` | Privacy policy page |
| `tool` | Platform generation, ECB XML to JSON, store graphics and checks |
| `assets/icon` | App icon (SVG sources and 1024 px PNG) |

## Continuous integration and deployment

- **Pipeline** (`.github/workflows/ci.yml`), on every PR, every push on `main`, and by hand from the Actions tab (choosing what to publish). In parallel: checks (analysis, tests with their coverage in the run summary, unit tests of the `tool/` scripts, store listing, Dart packages and GitHub Actions up to date), vulnerability scan, and every build once: Android APK and App Bundle, Windows zip and MSIX, Linux tar.gz, snap, .deb, .rpm and Arch Linux packages, Flatpak, macOS zip, unsigned iOS `.ipa`, web app, store screenshots. Then, outside pull requests and only if all of that passed: the GitHub pre-release `v<version>-<build>`, the web app at `/edge/` on GitHub Pages, and the edge level of each store once enabled (Google Play internal testing, Snap Store `edge`). One build number for every platform: the run number of this workflow.
- **Retry** (`.github/workflows/retry.yml`): GitHub sometimes has no macOS machine left; the job then fails after 15 minutes without having started, which blocks the pre-release and the edge web app. Such jobs are run again automatically, at most 8 attempts in all, unless a job really failed or the branch has a newer run.
- **Promote** (`.github/workflows/promote.yml`): moves one of these builds to the closed tests, the open tests or production, store by store, and tags it (see "Release channels").
- **Scheduled** (`.github/workflows/scheduled.yml`): every working day after the ECB publication, the site is deployed again with an up-to-date `rates.json`, without building anything: the web apps come from the GitHub releases.
- **Security** (`.github/workflows/security.yml`): vulnerability, configuration, workflow and code scans, every Monday and by hand; the pipeline also runs them on every PR and push.
- Shared pieces: [`juadde/automation`](https://github.com/juadde/automation) (Flutter setup, Android upload key: actions shared with the other projects), `.github/actions/` (store issues, promotion tags) and the reusable workflow `reusable-pages.yml` (the GitHub Pages site).
- A store upload that needs you (Microsoft Store submission still pending, Google Play changes to send for review) does not fail the run: it opens a GitHub issue labelled `store:<store>`, so you get an email, and the next publication on that store closes it.

### One-time GitHub settings

- **Pages**: Settings → Pages → Source: "GitHub Actions". On a private repository, Pages needs a paid plan; otherwise the repository must be public. To promote the web app with a tag, also allow the `web/*/v*` tags in Settings → Environments → `github-pages` → Deployment branches and tags.
- **Android**: the APK of the GitHub releases is signed with the upload key, so it cannot update a version installed from Google Play (uninstall it first). Play Store builds are signed with the upload key too (see below).
- **macOS and iOS**: the GitHub releases have a macOS app (signed ad hoc but not notarized: macOS asks for confirmation the first time) and an unsigned iOS `.ipa`, installable only with a sideloading tool that signs it with your own Apple account. The App Store, TestFlight or a notarized macOS app would need an Apple Developer account and its certificates as secrets.

## Security and SBOM

Reporting a vulnerability is for users and lives in the [README](../README.md#security) (private report on GitHub, no public issue); [SECURITY.md](../SECURITY.md) keeps the supported versions and the scope.

- **SBOM**: every build has a software bill of materials in SPDX format, made by [Syft](https://github.com/anchore/syft) (Dart and Flutter packages from `pubspec.lock`, and the components found in the build). The GitHub releases have one per file (`<file>.spdx.json`); the web app publishes its own at [sbom.spdx.json](https://juadde.github.io/money_converter/sbom.spdx.json); the store builds keep theirs as run artifacts.
- **Attestations**: the release files have a build provenance and an SBOM attestation, signed with Sigstore. To check a file: `gh attestation verify money-converter-android.apk -R juadde/money_converter`.
- **Web app**: it loads nothing from another server. It is built with `--no-web-resources-cdn` (engine and font included, instead of downloaded from Google), and `tool/web_finalize.py` adds a Content Security Policy, so the browser refuses any other origin. `tool/web_smoke.py` then opens the build in headless Chrome in the 8 languages: a policy mistake gives a blank page, and a letter missing from the font an empty box. A web build with a `RATES_FALLBACK_URL` on another origin needs that origin in the `connect-src` of the policy.
- **Vulnerability scan**: the pipeline's `Security` job scans the SBOM with [Grype](https://github.com/anchore/grype). A pull request fails on a high or critical vulnerability that has a fix. On `main` and every Monday, all the results go to the Security tab (Code scanning), and the dependencies to the dependency graph.
- **Configuration scan**: the `Configuration scan (Checkov)` job of the same workflow runs [Checkov](https://www.checkov.io/) on the repository: the GitHub workflows and local actions (permissions, injection of untrusted inputs, risky steps, secrets in clear) and any other configuration it knows (Dockerfile, Kubernetes, Terraform…). It fails on any failed check, pull requests included. A justified exception goes next to the code, as `# checkov:skip=<check>: <reason>` (today only `CKV_GHA_7` on the inputs of `promote.yml`, which rebuilds nothing). On `main` and every Monday, the results go to the Security tab too (category `checkov`). To run it locally: `pip install checkov && checkov -d . --quiet`.
- **Workflow scan**: the `Workflow scan` job runs [actionlint](https://github.com/rhysd/actionlint) (syntax, expressions, shell scripts) and [zizmor](https://docs.zizmor.sh/) (script injection, unpinned actions, credentials left on disk…) on the workflows and local actions; any finding fails it. Settings and their reasons: `.github/zizmor.yml`; versions: `tool/requirements-ci.txt`. Locally: `pip install -r tool/requirements-ci.txt && actionlint && zizmor .github`.
- **Code scan**: [CodeQL](https://codeql.github.com/) reads the Python scripts of `tool/` and the workflows. It does not support Dart, which `flutter analyze` covers.
- **Pinned actions**: every action is pinned to a commit, with its version as a comment (`uses: actions/checkout@<commit> # v7.0.1`): a tag can be moved to other code, a commit cannot. Dependabot updates both; `tool/check_actions.py` fails when they do not match or when a newer major version exists. The tools installed by the workflows (nFPM, fastlane) have an exact version too, which the same script compares with the newest one.
- **Provenance checked before publishing**: the files that the site, the AUR and Chocolatey take from a GitHub release must have the build attestation of the pipeline (`gh attestation verify`): a file replaced by hand in a release is refused.
- **Dependabot** (`.github/dependabot.yml`): every Monday, one pull request for the Dart packages and one for the GitHub Actions; security updates right away.

One-time settings:

- Settings → Code security → enable "Private vulnerability reporting", "Dependabot alerts" and "Dependabot security updates".
- Settings → Rules → `protect-main` → "Require status checks to pass": without it, a pull request can be merged while its checks fail. Add the jobs of the `Pipeline` workflow (`Checks`, `Security / …`, and the builds).

## Play Store

The pipeline builds an Android App Bundle (`.aab`) signed with the upload key and uploads it with its release notes to Google Play internal testing with [fastlane](https://docs.fastlane.tools/actions/upload_to_play_store/). The `Promote` workflow then moves that same build to closed testing, open testing and production, the latter with the whole store listing: texts, icon, feature graphic and screenshots (see "Release channels"). The `versionCode` is the workflow run number, so it increases with every upload. The app ID is `com.juadde.moneyconverter`; it can no longer change once the app exists on Google Play.

| Trigger | What happens |
| --- | --- |
| Push on `main` | Nothing until the `PLAY_STORE_ENABLED` variable is `true`; then upload to internal testing (edge), without the store listing |
| Manual run (Actions tab) | Build and upload to internal testing; without a service account, the bundle is only available as a run artifact |
| `Promote` workflow | Closed testing, open testing, production (see "Release channels") |
| Pull request | Build signed with a throwaway key, nothing is uploaded |

If Google Play does not accept sending the changes for review automatically (app under review, managed publishing, changes pending in the Play Console), the version is uploaded without being sent for review and an issue asks you to select "Send for review" in the Play Console (`tool/play_publish.sh`, `tool/play_release.py`).

### Play Store listing

The whole listing lives in the repository and is published with every production release, for the 8 languages (`fastlane/metadata/android/<locale>/`):

| File | Content | Limit |
| --- | --- | --- |
| `title.txt` | App name | 30 characters |
| `short_description.txt` | Short description | 80 characters |
| `full_description.txt` | Full description | 4,000 characters |
| `changelogs/default.txt` | Release notes ("What's new") | 500 characters |
| `images/icon.png`, `images/featureGraphic.png` | 512 px icon and 1024 × 500 feature graphic (`tool/store_graphics.py`) | |
| `images/phoneScreenshots/` | 4 screenshots, 1080 × 1920, **generated** on every publication by `screenshots/screenshots_test.dart` with the ECB rates of the day | |

`tool/check_store_metadata.py` checks the limits (run by the CI). To see the screenshots locally:

```sh
python3 tool/ecb_to_json.py --output screenshots/rates.json
flutter test --update-goldens screenshots/
```

### Setup (once)

1. **Upload key.** On your computer (with Java installed):

   ```sh
   keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
     -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 upload-keystore.jks   # macOS: base64 -i upload-keystore.jks
   ```

   Keep the `.jks` file and its passwords somewhere safe, outside the repository. Avoid backslashes in the passwords.

2. **GitHub secrets** (Settings → Secrets and variables → Actions → Secrets):
   `ANDROID_KEYSTORE_BASE64` (output of `base64`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` (optional when it is the same as the keystore password). Variable (not a secret): `ANDROID_KEY_ALIAS` (`upload`); it is not sensitive, and as a secret GitHub would hide that word everywhere in the logs.

3. **App in the Play Console**: create the app, fill in the listing and the questionnaires (content, privacy…), then enable Play App Signing.

4. **First upload by hand** (required by Google): run the `Pipeline` workflow from the Actions tab, download the `android` (`money-converter-android.aab`) artifact, then upload it in the Play Console to the "Internal testing" track.

5. **Service account** for automatic uploads: in Google Cloud, create a service account and a JSON key, enable the Google Play Android Developer API, then invite the service account address in the Play Console (Users and permissions) with permission to release to testing tracks and to production. Put the JSON content in the `PLAY_SERVICE_ACCOUNT_JSON` secret.

6. **Enable automatic uploads** (Settings → Secrets and variables → Actions → Variables):
   - `PLAY_STORE_ENABLED` = `true`
   - `PLAY_RELEASE_STATUS` (optional): `completed` by default; use `draft` as long as the app has never been published, otherwise Google rejects the upload.

### Good to know

- On a personal developer account created after November 13, 2023, Google requires a closed test with at least 12 testers opted in for 14 days in a row before opening production. Internal testing does not count: promote builds to the `alpha` level (closed testing track) for this closed test.
- **"Signed with the wrong key" in the Play Console**: compare the fingerprints of your keystore, printed on your computer by `keytool -list -v -keystore upload-keystore.jks -alias upload` (the run logs are public, so they never show them), with Play Console → Test and release → App integrity → Upload key certificate. Only upload `android` artifacts: `android-dry-run` ones come from pull requests and are signed with a throwaway key. If the key registered with Google is not yours, request an upload key reset there with the certificate exported by `keytool -export -rfc -keystore upload-keystore.jks -alias upload -file upload_certificate.pem`.

## Windows and Linux

The `Pipeline` workflow builds, on every push on `main` (or by hand from the Actions tab):

- **Linux**: a snap (`money-converter`, `core24` base, GNOME extension), plus `.deb`, `.rpm` and Arch Linux (`.pkg.tar.zst`) packages made with [nFPM](https://nfpm.goreleaser.com/) from `linux/packaging/` and attached to every GitHub release (the app in `/usr/lib/money-converter`, a `money-converter` command and a menu entry; the `.deb` is installed and checked in the pipeline);
- **Flatpak**: a single `.flatpak` file attached to every GitHub release, made from `linux/packaging/flatpak.yaml` and `linux/packaging/metainfo.xml.in`, then installed and started in the pipeline. It has no automatic updates, and its freedesktop runtime (`runtime-version`) is supported for two years: move to a newer one before September 2028. It is not meant for Flathub, which wants a build from source and a manifest written without AI;
- **Windows**: an MSIX package for the Microsoft Store.

Both packages are always available as run artifacts. Publishing follows the same logic as the Play Store:

| Trigger | Snap Store | Microsoft Store |
| --- | --- | --- |
| Push on `main` | When the `SNAP_STORE_ENABLED` variable is `true`: `edge` channel | Never: no edge on the Microsoft Store (see "Release channels") |
| Manual run (Actions tab) | When the credentials are set: `edge` channel | Never |
| `Promote` workflow | `beta`, `candidate`, `stable` | Package flight, gradual rollout, production |
| Pull request | Never (build only) | Never (build only) |

### Snap Store (once)

1. Create an account on [snapcraft.io](https://snapcraft.io) and register the name: `snapcraft register money-converter`. If the name is taken, pick another one and change it in `snap/snapcraft.yaml` (`name` field, app name and name of the `.desktop` file in `snap/gui/`).
2. Generate credentials for the CI:

   ```sh
   snapcraft export-login --snaps=money-converter --acls=package_access,package_push,package_update,package_release -
   ```

3. Put the output in the `SNAPCRAFT_STORE_CREDENTIALS` secret.
4. Enable automatic publishing: variable `SNAP_STORE_ENABLED` = `true`.
5. The pipeline only publishes to `edge`; `beta`, `candidate` and `stable` go through the `Promote` workflow (see "Release channels").
6. Listing: the pipeline puts the English texts (summary and description of the Google Play listing), the icon, the license and the links in every snap (`tool/snap_metadata.py`), and the store applies them when a revision is released to `stable`: check that "Update metadata on release" is on in the snap's listing page. The Snap Store has no API for screenshots: when they change, upload those of the `snap-listing-…` artifact by hand (screenshots and the 1920 × 640 banner `store/snap/banner.png`).

### Microsoft Store (once)

1. Have a developer account in [Partner Center](https://partner.microsoft.com/dashboard) and reserve the app name there.
2. On the app page, "Product identity", copy into GitHub **variables**:
   - `MSSTORE_IDENTITY_NAME` (Package/Identity/Name)
   - `MSSTORE_PUBLISHER` (Package/Identity/Publisher, in the form `CN=…`)
   - `MSSTORE_PUBLISHER_DISPLAY_NAME` (Package/Properties/PublisherDisplayName)
   - `MSSTORE_PRODUCT_ID` (Store ID, 12 characters)
3. Make the **first submission by hand** (required by Microsoft): run the `Pipeline` workflow, download the `windows` (`money-converter-windows-x64.msix`) artifact and upload it in a Partner Center submission, with the listing, the screenshots and the age rating. The `windows-store-listing-…` artifact of the same run holds the whole listing for the 8 languages (texts, desktop screenshots 1920 × 1080, logos): unzip it and import the `msstore-listing` folder in Store listings → Import listing. It is built by `tool/msstore_listing.py` from the Google Play texts and from `store/windows/listing_template.csv` (the layout exported from Partner Center).
4. Associate a Microsoft Entra ID (Azure AD) directory with the Partner Center account, create an application with the "Manager" role there, then put into GitHub **secrets**: `PARTNER_CENTER_TENANT_ID`, `PARTNER_CENTER_CLIENT_ID`, `PARTNER_CENTER_CLIENT_SECRET`.

Production goes through the `Promote` workflow (`prod` level): a new submission (version `2.0.<build>.0`) with the whole listing of the 8 languages: texts, release notes, features, search terms, screenshots and logos of that build (`tool/msstore_submit.py`, Microsoft Store submission API). If a submission is still pending (in certification, being published, or a draft opened in Partner Center), nothing is sent and an issue is opened: the Store accepts only one pending submission.

**Closed and open tests (package flights).** Once the app is published, Partner Center → the app → Package flights lets you create flights for known user groups (the testers' Microsoft account addresses). Put the name of the closed-test flight as shown in Partner Center (for example `Tests fermés`), or its ID, in the `MSSTORE_ALPHA_FLIGHT_ID` variable. The `Promote` workflow then sends the package of a build to the flight of its level (the package only: flights have no listing). Testers in a group get that version from the Store; everyone else keeps the production one. When a flight is created, Partner Center opens a draft submission that the API cannot replace: upload the MSIX of a build (artifact `windows` of its `Pipeline` run) into it and submit it once; the next promotions go through the pipeline (until then, Promote opens an issue with the link to the draft). Do not delete that first draft: the flight goes with it. A draft left by the pipeline itself is replaced.

## Release channels

Each store has four levels. `main` feeds edge on every push; the `Promote` workflow (`.github/workflows/promote.yml`) moves a build up the next levels. It builds nothing: each level gets the very build that went through the previous ones.

| Level | How | GitHub (`github`) | Google Play (`play`) | Microsoft Store (`msstore`) | Snap Store (`snap`) | Web app (`web`) |
| --- | --- | --- | --- | --- | --- | --- |
| edge | Every push on `main` | Pre-release `v<version>-<build>`, title ending `· edge` | Internal testing | — | `edge` | `/edge/` |
| alpha: closed tests | Tag `<store>/alpha/…` | Pre-release, title ending `· alpha` | Closed testing (`alpha` track) | Package flight `MSSTORE_ALPHA_FLIGHT_ID` | `beta` | `/alpha/` |
| preprod: open tests | Tag `<store>/preprod/…` | Pre-release, title ending `· preprod` | Open testing (`beta` track) | Production to 50 % of the customers, with the store listing | `candidate` | `/preprod/` |
| prod | Tag `<store>/prod/…` | Latest release | Production, with the store listing | Production submission, with the store listing | `stable` | Root of the site |

- **No edge on the Microsoft Store**: every submission goes through certification (hours to days) and only one can be pending, so a submission on every push would mostly be refused. The Store has no public beta either: preprod is a production submission offered to part of the customers (gradual rollout, `MSSTORE_PREPROD_ROLLOUT` %, 50 by default), with the listing; prod finalizes it for every customer when it is the same build, without a new certification.
- **Listings**: Google Play and the Microsoft Store have one listing for every channel, so the texts and screenshots of a build go out with prod only (already with preprod on the Microsoft Store); the test channels get its release notes.
- **Snap channels follow down**: snap channels are independent, so a promotion also releases the revision to each lower channel (down to `edge`) that holds an older build number; a lower channel holding a newer build keeps it. Without that, someone tracking `beta` would stay on an older build than `stable`. Google Play testers already get the highest version of the tracks they can use, and the web app does the same through its addresses.

Two ways to move a build up:

- **With a tag** on the commit of the build, one per store: `git tag play/alpha/v2.1.0-95 v2.1.0-95 && git push origin play/alpha/v2.1.0-95`.
- **By hand**: Actions → Promote → Run workflow, pick the build (`latest`, or a release tag such as `v2.1.0-95`), the level and the stores. The workflow then creates the tags `<store>/<level>/<release tag>`.

Where each build is: the tags (`git tag -l '*/prod/*'` for production, `git tag -l 'play/*'` for one store, newest last), the "Channels" section added to each GitHub release, and the repository's Deployments (one environment per store and level: `play-edge`, `play-alpha`, …, `snap-prod`). Only builds whose pipeline published a GitHub release can move up, within 90 days (how long the listing artifacts are kept). Optional variable: `PLAY_PRODUCTION_ROLLOUT` (for example `0.2`) for a staged rollout in production on Google Play. Web app: `https://juadde.github.io/money_converter/` serves prod, `/preprod/` and `/alpha/` the open and closed tests, `/edge/` the newest build of `main`. Each address serves the newest build promoted to its level or a higher one (`web/<level>/…` tags; to roll back, delete the newer tags), and the edge build until a first promotion; all get the ECB rates of the day every working day.

**Release GitHub App** (tags of the promotions): GitHub refuses the workflow token a tag on a commit whose workflows differ from those of `main`, so promoting a build older than the last workflow change would fail. The tags are therefore created with a token of a GitHub App of your own: Settings → Developer settings → GitHub Apps → New GitHub App (webhook off, installable on this account only), Repository permissions **Contents** and **Workflows** set to "Read and write"; under Credentials → Key pairs, generate a private key; install the app on this repository. Then the `RELEASE_APP_CLIENT_ID` variable (the Client ID of the app) and the `RELEASE_APP_PRIVATE_KEY` secret (the whole `.pem` file). A tag pushed by that app does not start a promotion again.

**AUR** (`aur`, prod only): the `money-converter-bin` package, a recipe that installs the Linux tar.gz of the release like the packages above, is updated on the AUR by the `Promote` workflow with each production release; the pipeline already builds and installs it on Arch Linux. One-time setup: an account on aur.archlinux.org with a dedicated SSH public key, the private key in the `AUR_SSH_PRIVATE_KEY` secret, and the `AUR_USERNAME` and `AUR_EMAIL` variables, used for the AUR commits and the Maintainer line. The first push creates the package.

**Chocolatey** (`choco`, prod only): the `money-converter` package (`choco/`, `tool/choco_package.py`), whose install script downloads the Windows zip of the release and checks its SHA-256, is sent to the Chocolatey community repository by the `Promote` workflow with each production release (version `<version>.<build>`, for example 2.2.2.153); the pipeline already installs and removes it on Windows. Every version goes through the moderation of the community repository before users get it (the first one is reviewed by a person, which can take days). One-time setup: an account on community.chocolatey.org, its API key in the `CHOCOLATEY_API_KEY` secret, and the `CHOCOLATEY_USERNAME` variable if the account is not `juadde` (owner of the package).

**Confirmation before production** (recommended): in Settings → Environments, for each of `github-prod`, `play-prod`, `msstore-prod`, `snap-prod`, `aur-prod` and `choco-prod` (create them with these names if the first run has not yet done so; the same works for the preprod ones):

- **Required reviewers**: add yourself, and leave "Prevent self-review" unchecked. The store job then waits until you click "Review deployments" on the run (GitHub also sends you an email).
- **Deployment branches and tags**: "Selected branches and tags", with the `main` branch (runs by hand) and the tags of that store and level, such as `play/prod/v*` (runs by tag). No production from another branch.

## Windows code signing (not in use)

The Windows zip of the GitHub releases is published **unsigned**: Windows SmartScreen may ask for confirmation, and the Microsoft Store package, signed by Microsoft, is the signed alternative. The signing steps of the `windows` job in `ci.yml` are kept, dormant, to sign `moneyconverter.exe` with [SignPath](https://signpath.io) when it becomes possible.

- **SignPath Foundation** (free for open source): it declined the project in December 2026 for lack of public visibility (stars, forks, contributors, external articles or discussions); it welcomes a new application once the project is better known.
- **Paid SignPath subscription**: from $500 a year, but SignPath only issues its certificates to registered organizations; an individual would have to bring a certificate of their own.
- **Azure Artifact Signing** (formerly Trusted Signing): individual developers only in the USA and Canada.

To turn signing on once a SignPath organization is available:

1. **Code signing policy.** SignPath requires a public page linked from the README and from the download page: what is signed (`moneyconverter.exe`, built by GitHub Actions from this repository; third-party DLLs are not signed), the team roles (authors, reviewers, approvers), multi-factor authentication on GitHub and SignPath, a privacy statement (the app only downloads public exchange rates), and the attribution "Free code signing provided by SignPath.io, certificate by SignPath Foundation" (Foundation only). The release notes must link to it too (`tool/release_notes.sh`, `WINDOWS_SIGNED`).
2. **In SignPath**: project `money_converter`, artifact configuration `windows` pasted from `store/signpath/artifact-configuration.xml` (only `moneyconverter.exe` is signed, after its product name `Money Converter` and version are checked; the workflow sends `<version>+<build>`), signing policy `release-signing` with manual approval, linked to this GitHub repository as a trusted build system.
3. **In GitHub**: secret `SIGNPATH_API_TOKEN` (token of a CI user allowed to submit), variables `SIGNPATH_ORGANIZATION_ID` and `SIGNPATH_SIGN_EVERY_BUILD` = `true`; `SIGNPATH_PROJECT_SLUG`, `SIGNPATH_SIGNING_POLICY_SLUG`, `SIGNPATH_ARTIFACT_CONFIGURATION_SLUG` only if the names differ.
4. **How it runs**: on every push on `main`, the job uploads the unsigned build, SignPath fetches it from the run, and the job waits (up to 2 hours) for the signing request to be approved by hand in SignPath; the zip and the MSIX then hold the signed executable and the release notes say so. Pull requests are never signed. Every signing request needs an approval, so the variable can also be left unset and set only for the builds to sign.
