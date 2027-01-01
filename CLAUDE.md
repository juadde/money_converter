# Money Converter: notes for Claude

- Work on a branch and open a pull request; the owner validates and asks to merge.
- The app ships in 8 languages (en, fr, de, es, it, pl, ro, lt). Every user-facing text goes
  through `lib/l10n/app_strings.dart` with all 8 translations; English is the fallback.
- **Store listing is part of every user-facing change.** Before opening the PR:
  - write the release notes in `fastlane/metadata/android/<locale>/changelogs/default.txt`
    for the 8 languages (what changed for the user, 500 characters max);
  - update `full_description.txt` (and `short_description.txt` if needed) when a feature
    is added, changed or removed;
  - screenshots are regenerated automatically by `screenshots/screenshots_test.dart` on
    every publication: update that test when a screen changes;
  - the Microsoft Store listing (`tool/msstore_listing.py`) reuses those texts; update its
    features, captions and search terms when a feature changes;
  - run `python3 tool/check_store_metadata.py`.
  - the listings go out with production releases (`promote.yml`, level prod): Google Play (`tool/play_release.py --listing`, in
    the same edit as the release: all fields and screenshots), Microsoft Store (`tool/msstore_submit.py`, all fields and
    screenshots), Snap Store (English texts, icon and links in the snap via
    `tool/snap_metadata.py`, applied on release to stable; its screenshots and banner
    `store/snap/banner.png` are uploaded by hand from the `snap-listing-<build>` artifact).
- The README is for users and exists in the 8 languages (`README.md` in English, `README.<lang>.md`
  for the others), with a language bar at the top: change them all together, and keep it short (what
  the app does, where to get it, how to run it). Everything about building, publishing and setting up
  (CI, stores, release channels, signing) goes in `docs/MAINTAINING.md`, in English only.
- Play locales: en-US, fr-FR, de-DE, es-ES, it-IT, pl-PL, ro, lt.
- Windows: the zip of the GitHub releases is unsigned (the Microsoft Store package is signed by
  Microsoft). The SignPath steps of the `windows` job in `ci.yml` (with
  `store/signpath/artifact-configuration.xml`) are kept, dormant, as the way to sign it if the project
  applies to the SignPath Foundation again (how: `docs/MAINTAINING.md`); no SignPath mention for users until then.
- Flatpak: `linux/packaging/flatpak.yaml`, a `.flatpak` file on the GitHub releases only. Never submit it to
  Flathub or write a manifest for it: Flathub refuses AI-written or AI-assisted manifests and pull requests.
- Every build job publishes an SBOM (`anchore/sbom-action`); a new build or platform gets one too.
  Dependabot (`.github/dependabot.yml`) and the security scan cover the dependencies.
- CI/CD: one pipeline, `.github/workflows/ci.yml` (keep this file name: its run number is the build
  number of every platform and must keep increasing for the stores), plus `security.yml` (also
  weekly), `scheduled.yml` (daily rates), `retry.yml` (runs again the jobs that GitHub gave no
  machine) and the reusable `reusable-pages.yml` (the GitHub Pages
  site, put together from the `money-converter-web.zip` of the releases: prod web app at the root,
  `/preprod/`, `/alpha/` and `/edge/`, each with the rates of the day); shared steps live in `.github/actions/`,
  except the Flutter setup and the Android upload key, in `juadde/automation` (shared with the other projects; change them there).
  Build each platform once in its job; publishing jobs only download artifacts.
- Release levels: `ci.yml` publishes every push on `main` to **edge** only (GitHub pre-release,
  Play internal testing, Snap `edge`, web app at `/edge/`; no Microsoft Store). `.github/workflows/promote.yml` (manual
  run or `<store>/<level>/v<version>-<build>` tags) moves an existing build, without rebuilding it,
  to **alpha** (closed tests: Play `alpha`, Store flight `MSSTORE_ALPHA_FLIGHT_ID`, name or ID, Snap `beta`),
  **preprod** (open tests: Play `beta`, Store production to `MSSTORE_PREPROD_ROLLOUT` % of the
  customers with the listing, finalized by prod for that build, Snap `candidate`) or
  **prod** (with the listings). The web app has the same levels (`web/<level>/` tags: `/alpha/`,
  `/preprod/`, root). A Snap promotion also goes to each lower channel holding an older build
  number (`tool/snap_promote.py`). The AUR package `money-converter-bin` (`aur/PKGBUILD.in`,
  `tool/aur_pkgbuild.py`) follows prod only. So does the Chocolatey package `money-converter` (`choco/`,
  `tool/choco_package.py`, version `<version>.<build>`, installed and removed by the `chocolatey` job of `ci.yml`). Promotion tags are created with a token of the release GitHub App
  (`RELEASE_APP_CLIENT_ID`, `RELEASE_APP_PRIVATE_KEY`: the workflow token cannot tag a build whose
  workflows differ from main's); `promote.yml` ignores tags pushed by a bot (a build whose promote.yml predates that guard is
  not tagged with the app: its tag would promote it again). Its jobs that check out the build
  take the local actions from the workflow's commit (`.promote/.github/actions`), not the build's. Never publish beyond edge from `ci.yml`.
- Actions are pinned to a commit with the version as a comment (`uses: owner/repo@<commit> # vX.Y.Z`),
  checkouts have `persist-credentials: false`, jobs have `timeout-minutes`, and values reach the shell
  scripts through `env`, never `${{ }}` in `run`. Check with `actionlint` and `zizmor .github`.
- `tool/` scripts have unit tests in `tool/tests/` (run by the CI); add tests with new scripts.
- Material widgets come from `package:material_ui/material_ui.dart` (the SDK's `flutter/material.dart`
  is deprecated since Flutter 3.47); `GlobalMaterialLocalizations.delegates` from it brings the
  Cupertino and Widgets delegates too. Never mix it with `flutter/material.dart` or
  `flutter_localizations` imports (distinct types, ambiguous imports).
