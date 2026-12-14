[English](README.md) | [Français](README.fr.md) | **Deutsch** | [Español](README.es.md) | [Italiano](README.it.md) | [Polski](README.pl.md) | [Română](README.ro.md) | [Lietuvių](README.lt.md)

# Money Converter

Währungsrechner auf Grundlage der
[Euro-Referenzkurse der Europäischen Zentralbank](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.de.html),
die an jedem Arbeitstag gegen 16:00 Uhr MEZ als Open Data veröffentlicht werden.

Flutter-App: Android, iOS, macOS, Web, Windows und Linux aus einer einzigen Codebasis.

## App herunterladen

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [Web-App](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [GitHub-Releases](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows: siehe [Code signing policy](CODE_SIGNING.md) (Signaturrichtlinie).

## Funktionen

- Live-Umrechnung während der Eingabe zwischen allen von der EZB veröffentlichten Währungen (plus Euro).
- Währungen mit festem Kurs zum Euro, die die EZB nicht veröffentlicht: Kap-Verde-Escudo (CVE), CFA-Franc (XOF, XAF), Komoren-Franc (KMF), CFP-Franc (XPF), Konvertible Mark (BAM) und Dobra (STN). Ihre Kurse ergeben sich aus der offiziellen Parität und den EZB-Kursen des Tages (`lib/models/euro_pegs.dart`).
- Kirgisischer Som (KGS), den die EZB ebenfalls nicht veröffentlicht und der nicht an den Euro gebunden ist: amtlicher Kurs der Nationalbank der Kirgisischen Republik (`lib/models/nbkr.dart`).
- Währungspaar tauschen, Währung nach Code oder Name suchen.
- Zuletzt verwendete Währungen oben in der Liste, Betrag auch in sie umgerechnet, Ergebnis mit einem Tippen kopieren.
- Beträge mit Tausendertrennzeichen (1.000 oder 1 000) werden verstanden; Währungen ohne Untereinheit (JPY, KRW, CFA-Franc…) ohne Nachkommastellen.
- Links zu einer Umrechnung (`?from=EUR&to=JPY&amount=50`): die App kopiert einen zum Teilen; die Web-App öffnet sich damit und hält ihre Adresse aktuell.
- Kurse des Tages und ein Diagramm der vergangenen Werte (1 Woche, 1 Monat, 3 Monate); ein Tippen auf das Diagramm zeigt den Wert eines Tages.
- Funktioniert offline mit den zuletzt gespeicherten Kursen.
- SVG-Flaggen (Paket `country_flags`), auf allen Plattformen sichtbar, auch unter Windows und Linux.
- Englisch, Französisch, Deutsch, Spanisch, Italienisch, Polnisch, Rumänisch und Litauisch: standardmäßig die Gerätesprache (Englisch, wenn sie nicht übersetzt ist), in der App änderbar und gespeichert; helles und dunkles Design.

Datenschutzerklärung (von den Stores verlangt): `site/privacy.html`, veröffentlicht unter https://juadde.github.io/money_converter/privacy.html.

## Woher die Kurse kommen

1. **Direkt von der EZB**: `eurofxref-hist-90d.xml` (90 Tage, also die Kurse des Tages und der Verlauf in einer Anfrage).
2. **Ersatz**: `rates.json`, eine JSON-Kopie derselben Datei, vom Workflow `Scheduled` neu erstellt und von GitHub Pages neben der Web-App bereitgestellt.
3. **Lokaler Cache**: die letzte Antwort, eine Stunde lang wiederverwendet, danach als letzter Ausweg, wenn kein Netz verfügbar ist.

Der EZB-Server sendet keinen CORS-Header, daher kann ein Browser das XML nicht lesen. Die Web-Version liest deshalb direkt `rates.json` (gleicher Ursprung).

**Kirgisischer Som**: Der Workflow `Scheduled` veröffentlicht auch `nbkr.json` (gleiches Format wie `rates.json`), den Wert des Euro in Som Tag für Tag laut NBKR: aus ihrer Historie `dailyeng.xls` (letzte 100 Tage) und ihrer aktuellen Tabelle `daily.xml` (der neueste Kurs). Jeder Kurs trägt das Datum, ab dem er gilt. Jeder Build, auch der Web-Build, fügt jedem Tag der geladenen Kurse den an diesem Tag gültigen KGS-Kurs aus `nbkr.json` hinzu (`tool/nbkr_to_json.py`, `withCurrenciesFrom`). Ist `nbkr.json` nicht erreichbar, kommt KGS aus dem Cache, und die EZB-Kurse werden trotzdem geladen. Die App selbst kontaktiert die NBKR nie.

Die Ersatz-URL lässt sich beim Build ändern:

```sh
flutter run --dart-define=RATES_FALLBACK_URL=https://example.org/rates.json
```

## Entwicklung

Die Ordner `android/`, `ios/`, `macos/`, `web/`, `windows/` und `linux/` sind nicht versioniert: Ein Skript erzeugt sie mit `flutter create` und wendet die nötigen Einstellungen an (Internet-Berechtigung, App-Name, Symbole).

```sh
bash tool/bootstrap_platforms.sh
flutter pub get
flutter test
flutter run
```

Für die Web-Version lokal braucht es eine `rates.json` neben der App oder eine Ersatz-URL:

```sh
python3 tool/ecb_to_json.py --output web/rates.json
flutter run -d chrome
```

## Symbol

Das Symbol (ein grüner Geldschein) ist als SVG in `assets/icon/` gezeichnet. Nach einer Änderung die PNGs und danach die Plattform-Symbole neu erzeugen:

```sh
rsvg-convert -w 1024 -h 1024 assets/icon/bill.svg -o assets/icon/icon.png
rsvg-convert -w 1024 -h 1024 assets/icon/bill_foreground.svg -o assets/icon/icon_foreground.png
dart run flutter_launcher_icons
```

## Aufbau des Codes

| Ordner | Inhalt |
| --- | --- |
| `lib/models` | Kurse eines Tages, Momentaufnahme, Verlauf eines Paares, Euro-Paritäten |
| `lib/data` | Einlesen des EZB-XML und des JSON, HTTP-Quellen, Cache, Repository mit Ersatz, Links zu einer Umrechnung |
| `lib/state` | Riverpod-Provider (Kurse, gespeichertes Paar, Betrag, Sprache und zuletzt verwendete Währungen) |
| `lib/ui` | Hauptbildschirm, Währungsauswahl, Diagramm, Flaggen |
| `lib/l10n` | Texte in den 8 Sprachen |
| `screenshots` | Erzeugung der Store-Screenshots |
| `fastlane/metadata/android` | Google-Play-Eintrag in den 8 Sprachen |
| `site` | Seite der Datenschutzerklärung |
| `tool` | Erzeugung der Plattformen, EZB-XML zu JSON, Store-Grafiken und -Prüfungen |
| `assets/icon` | App-Symbol (SVG-Quellen und PNG mit 1024 px) |

## Kontinuierliche Integration und Bereitstellung

- **Pipeline** (`.github/workflows/ci.yml`), bei jedem PR, jedem Push auf `main` und manuell im Tab Actions (mit Auswahl, was veröffentlicht wird). Parallel: Prüfungen (Analyse, Tests mit ihrer Abdeckung in der Zusammenfassung des Laufs, Unit-Tests der Skripte in `tool/`, Store-Eintrag, Dart-Pakete und GitHub Actions aktuell), Schwachstellenprüfung und jeder Build genau einmal: Android-APK und App Bundle, Windows-Zip und MSIX, Linux-tar.gz, Snap sowie .deb-, .rpm- und Arch-Linux-Pakete, macOS-Zip, unsignierte iOS-`.ipa`, Web-App, Store-Screenshots. Danach, außer bei Pull Requests und nur wenn alles erfolgreich war: das GitHub-Pre-Release `v<Version>-<Build>`, die Web-App unter `/edge/` auf GitHub Pages und die Edge-Stufe jedes Stores nach Aktivierung (interner Test bei Google Play, `edge` im Snap Store). Eine Build-Nummer für alle Plattformen: die Laufnummer dieses Workflows.
- **Promote** (`.github/workflows/promote.yml`): bringt einen dieser Builds Store für Store in den geschlossenen Test, den offenen Test oder die Produktion und markiert ihn mit einem Tag (siehe „Veröffentlichungskanäle“).
- **Scheduled** (`.github/workflows/scheduled.yml`): an jedem Arbeitstag nach der EZB-Veröffentlichung wird die Website mit aktueller `rates.json` neu bereitgestellt, ohne etwas zu bauen: Die Web-Apps stammen aus den GitHub-Releases.
- **Security** (`.github/workflows/security.yml`): Schwachstellenprüfung jeden Montag und manuell; die Pipeline führt sie außerdem bei jedem PR und Push aus.
- Gemeinsame Bausteine: `.github/actions/` (Flutter-Einrichtung, Android-Upload-Schlüssel, Store-Issues) und der wiederverwendbare Workflow `reusable-pages.yml` (die GitHub-Pages-Website).
- Ein Store-Upload, der Ihr Eingreifen erfordert (Microsoft-Store-Einreichung noch ausstehend, Google-Play-Änderungen zur Prüfung zu senden), lässt den Lauf nicht fehlschlagen: Er eröffnet ein GitHub-Issue mit dem Label `store:<Store>`, sodass Sie eine E-Mail erhalten; die nächste Veröffentlichung in diesem Store schließt es.

### Einmalige Einstellungen auf GitHub

- **Pages**: Settings → Pages → Source: „GitHub Actions“. Bei einem privaten Repository erfordert Pages ein kostenpflichtiges Abo; sonst muss das Repository öffentlich sein. Um die Web-App per Tag weiterzugeben, zusätzlich die Tags `web/*/v*` unter Settings → Environments → `github-pages` → Deployment branches and tags erlauben.
- **Android**: Das APK der GitHub-Releases ist mit dem Upload-Schlüssel signiert und kann daher keine aus Google Play installierte Version aktualisieren (diese zuerst deinstallieren). Die Play-Store-Builds werden mit dem Upload-Schlüssel signiert (siehe unten).
- **macOS und iOS**: Die GitHub-Releases enthalten eine macOS-App (ad hoc signiert, aber nicht notarisiert: macOS fragt beim ersten Start nach einer Bestätigung) und eine unsignierte iOS-`.ipa`, die nur mit einem Sideloading-Werkzeug installierbar ist, das sie mit dem eigenen Apple-Konto signiert. App Store, TestFlight oder eine notarisierte macOS-App würden ein Apple-Developer-Konto und dessen Zertifikate als Secrets erfordern.

## Sicherheit und SBOM

Zum Melden einer Schwachstelle siehe [SECURITY.md](SECURITY.md) (private Meldung auf GitHub, kein öffentliches Issue).

- **SBOM**: Jeder Build hat eine Software-Stückliste im SPDX-Format, erstellt mit [Syft](https://github.com/anchore/syft) (Dart- und Flutter-Pakete aus `pubspec.lock` sowie die im Build gefundenen Komponenten). Die GitHub-Releases haben eine pro Datei (`<Datei>.spdx.json`); die Web-App veröffentlicht ihre unter [sbom.spdx.json](https://juadde.github.io/money_converter/sbom.spdx.json); die Store-Builds behalten ihre als Artefakt des Laufs.
- **Attestierungen**: Die Release-Dateien haben eine Build-Provenienz- und eine SBOM-Attestierung, signiert mit Sigstore. Prüfen einer Datei: `gh attestation verify money-converter-android.apk -R juadde/money_converter`.
- **Schwachstellenprüfung**: Der Job `Security` der Pipeline prüft die SBOM mit [Grype](https://github.com/anchore/grype). Ein Pull Request schlägt bei einer hohen oder kritischen Schwachstelle fehl, für die es eine Korrektur gibt. Auf `main` und jeden Montag gehen alle Ergebnisse in den Tab Security (Code scanning) und die Abhängigkeiten in den Abhängigkeitsgraphen.
- **Dependabot** (`.github/dependabot.yml`): jeden Montag ein Pull Request für die Dart-Pakete und einer für die GitHub Actions; Sicherheitsupdates sofort.

Einmalige Einstellung: Settings → Code security → „Private vulnerability reporting“, „Dependabot alerts“ und „Dependabot security updates“ aktivieren.

## Play Store

Die Pipeline erstellt ein mit dem Upload-Schlüssel signiertes Android App Bundle (`.aab`) und lädt es mit seinen Neuerungen per [fastlane](https://docs.fastlane.tools/actions/upload_to_play_store/) in den internen Test von Google Play hoch. Der Workflow `Promote` bringt danach genau diesen Build in den geschlossenen Test, den offenen Test und die Produktion, Letztere mit dem gesamten Store-Eintrag: Texte, Symbol, Funktionsgrafik und Screenshots (siehe „Veröffentlichungskanäle“). Der `versionCode` ist die Laufnummer des Workflows und steigt daher bei jedem Upload. Die App-ID ist `com.juadde.moneyconverter`; sie lässt sich nicht mehr ändern, sobald die App bei Google Play existiert.

| Auslöser | Was passiert |
| --- | --- |
| Push auf `main` | Nichts, solange die Variable `PLAY_STORE_ENABLED` nicht `true` ist; danach Upload in den internen Test (edge), ohne Store-Eintrag |
| Manueller Start (Tab Actions) | Build und Upload in den internen Test; ohne Dienstkonto ist das Bundle nur als Artefakt des Laufs verfügbar |
| Workflow `Promote` | Geschlossener Test, offener Test, Produktion (siehe „Veröffentlichungskanäle“) |
| Pull Request | Build mit Wegwerfschlüssel signiert, nichts wird hochgeladen |

Akzeptiert Google Play das automatische Senden der Änderungen zur Prüfung nicht (App mit Prüfpflicht, verwaltete Veröffentlichung, ausstehende Änderungen in der Play Console), wird die Version ohne Prüfungsanfrage hochgeladen und ein Issue bittet Sie, in der Play Console „Zur Prüfung senden“ auszuwählen (`tool/play_publish.sh`, `tool/play_release.py`).

### Eintrag im Play Store

Der gesamte Eintrag liegt im Repository und wird mit jeder Veröffentlichung in der Produktion übertragen, für die 8 Sprachen (`fastlane/metadata/android/<Sprache>/`):

| Datei | Inhalt | Grenze |
| --- | --- | --- |
| `title.txt` | App-Name | 30 Zeichen |
| `short_description.txt` | Kurzbeschreibung | 80 Zeichen |
| `full_description.txt` | Vollständige Beschreibung | 4.000 Zeichen |
| `changelogs/default.txt` | Neuerungen der Version („What's new“) | 500 Zeichen |
| `images/icon.png`, `images/featureGraphic.png` | Symbol mit 512 px und Vorstellungsgrafik 1024 × 500 (`tool/store_graphics.py`) | |
| `images/phoneScreenshots/` | 4 Screenshots 1080 × 1920, bei jeder Veröffentlichung von `screenshots/screenshots_test.dart` mit den EZB-Kursen des Tages **erzeugt** | |

`tool/check_store_metadata.py` prüft die Grenzen (von der CI ausgeführt). Screenshots lokal ansehen:

```sh
python3 tool/ecb_to_json.py --output screenshots/rates.json
flutter test --update-goldens screenshots/
```

### Einrichtung (einmalig)

1. **Upload-Schlüssel.** Auf Ihrem Computer (mit installiertem Java):

   ```sh
   keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
     -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 upload-keystore.jks   # macOS: base64 -i upload-keystore.jks
   ```

   Bewahren Sie die `.jks`-Datei und ihre Passwörter sicher außerhalb des Repositorys auf. Vermeiden Sie Backslashes in den Passwörtern.

2. **GitHub-Secrets** (Settings → Secrets and variables → Actions → Secrets):
   `ANDROID_KEYSTORE_BASE64` (Ausgabe von `base64`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` (optional, wenn identisch mit dem Keystore-Passwort). Variable (kein Secret): `ANDROID_KEY_ALIAS` (`upload`); sie ist nicht vertraulich, und als Secret würde GitHub dieses Wort überall in den Logs ausblenden.

3. **App in der Play Console**: App anlegen, Eintrag und Fragebögen ausfüllen (Inhalt, Datenschutz …), dann die App-Signatur durch Google Play aktivieren.

4. **Erster Upload von Hand** (von Google verlangt): den Workflow `Pipeline` im Tab Actions starten, das Artefakt `android` (`money-converter-android.aab`) herunterladen und in der Play Console im Track „Interner Test“ hochladen.

5. **Dienstkonto** für automatische Uploads: in Google Cloud ein Dienstkonto und einen JSON-Schlüssel erstellen, die Google Play Android Developer API aktivieren und die Adresse des Dienstkontos in der Play Console (Nutzer und Berechtigungen) mit dem Recht einladen, in Test-Tracks und in der Produktion zu veröffentlichen. Den JSON-Inhalt im Secret `PLAY_SERVICE_ACCOUNT_JSON` speichern.

6. **Automatische Uploads aktivieren** (Settings → Secrets and variables → Actions → Variables):
   - `PLAY_STORE_ENABLED` = `true`
   - `PLAY_RELEASE_STATUS` (optional): standardmäßig `completed`; `draft` verwenden, solange die App nie veröffentlicht wurde, sonst lehnt Google den Upload ab.

### Gut zu wissen

- Bei einem privaten Entwicklerkonto, das nach dem 13. November 2023 erstellt wurde, verlangt Google vor der Freigabe der Produktion einen geschlossenen Test mit mindestens 12 Testern, die 14 Tage am Stück angemeldet sind. Interne Tests zählen nicht: Bringen Sie die Builds für diesen geschlossenen Test auf die Stufe `alpha` (Track für geschlossene Tests).
- **„Mit dem falschen Schlüssel signiert“ in der Play Console**: Die Fingerabdrücke Ihres Keystores, auf Ihrem Computer mit `keytool -list -v -keystore upload-keystore.jks -alias upload` ausgegeben (die Protokolle der Läufe sind öffentlich und zeigen sie nie), mit Play Console → Testen und veröffentlichen → App-Integrität → Zertifikat des Uploadschlüssels vergleichen. Nur Artefakte `android` hochladen: `android-dry-run` stammen aus Pull-Requests und sind mit einem Wegwerfschlüssel signiert. Ist bei Google nicht Ihr Schlüssel hinterlegt, dort das Zurücksetzen des Uploadschlüssels beantragen, mit dem Zertifikat aus `keytool -export -rfc -keystore upload-keystore.jks -alias upload -file upload_certificate.pem`.

## Windows und Linux

Der Workflow `Pipeline` erstellt bei jedem Push auf `main` (oder manuell im Tab Actions):

- **Linux**: einen Snap (`money-converter`, Basis `core24`, GNOME-Erweiterung), dazu `.deb`-, `.rpm`- und Arch-Linux-Pakete (`.pkg.tar.zst`), mit [nFPM](https://nfpm.goreleaser.com/) aus `linux/packaging/` erstellt und jedem GitHub-Release beigefügt (die App in `/usr/lib/money-converter`, ein Befehl `money-converter` und ein Menüeintrag; das `.deb` wird in der Pipeline installiert und geprüft);
- **Windows**: ein MSIX-Paket für den Microsoft Store.

Beide Pakete stehen immer als Artefakte des Laufs bereit. Die Veröffentlichung folgt derselben Logik wie beim Play Store:

| Auslöser | Snap Store | Microsoft Store |
| --- | --- | --- |
| Push auf `main` | Wenn die Variable `SNAP_STORE_ENABLED` `true` ist: Kanal `edge` | Nie: kein Edge im Microsoft Store (siehe „Veröffentlichungskanäle“) |
| Manueller Start (Tab Actions) | Wenn die Zugangsdaten hinterlegt sind: Kanal `edge` | Nie |
| Workflow `Promote` | `beta`, `candidate`, `stable` | Paket-Flight, schrittweise Einführung, Produktion |
| Pull Request | Nie (nur Build) | Nie (nur Build) |

### Snap Store (einmalig)

1. Ein Konto auf [snapcraft.io](https://snapcraft.io) anlegen und den Namen registrieren: `snapcraft register money-converter`. Ist der Name vergeben, einen anderen wählen und ihn in `snap/snapcraft.yaml` ändern (Feld `name`, App-Name und Name der `.desktop`-Datei in `snap/gui/`).
2. Zugangsdaten für die CI erzeugen:

   ```sh
   snapcraft export-login --snaps=money-converter --acls=package_access,package_push,package_update,package_release -
   ```

3. Die Ausgabe im Secret `SNAPCRAFT_STORE_CREDENTIALS` speichern.
4. Automatische Veröffentlichung aktivieren: Variable `SNAP_STORE_ENABLED` = `true`.
5. Die Pipeline veröffentlicht nur in `edge`; `beta`, `candidate` und `stable` laufen über den Workflow `Promote` (siehe „Veröffentlichungskanäle“).
6. Store-Eintrag: Die Pipeline legt die englischen Texte (Kurzbeschreibung und Beschreibung des Google-Play-Eintrags), das Symbol, die Lizenz und die Links in jeden Snap (`tool/snap_metadata.py`), und der Store übernimmt sie, wenn eine Revision in `stable` veröffentlicht wird: Prüfen, dass „Update metadata on release“ auf der Eintragsseite des Snaps aktiviert ist. Der Snap Store hat keine API für Screenshots: Wenn sie sich ändern, die aus dem Artefakt `snap-listing-…` von Hand hochladen (Screenshots und das Banner 1920 × 640 `store/snap/banner.png`).

### Microsoft Store (einmalig)

1. Ein Entwicklerkonto im [Partner Center](https://partner.microsoft.com/dashboard) haben und dort den App-Namen reservieren.
2. Auf der Seite der App unter „Produktidentität“ in GitHub-**Variablen** übernehmen:
   - `MSSTORE_IDENTITY_NAME` (Package/Identity/Name)
   - `MSSTORE_PUBLISHER` (Package/Identity/Publisher, in der Form `CN=…`)
   - `MSSTORE_PUBLISHER_DISPLAY_NAME` (Package/Properties/PublisherDisplayName)
   - `MSSTORE_PRODUCT_ID` (Store-ID, 12 Zeichen)
3. Die **erste Einreichung von Hand** vornehmen (von Microsoft verlangt): den Workflow `Pipeline` starten, das Artefakt `windows` (`money-converter-windows-x64.msix`) herunterladen und in einer Partner-Center-Einreichung hochladen, mit Eintrag, Screenshots und Altersfreigabe. Das Artefakt `windows-store-listing-…` desselben Laufs enthält den gesamten Eintrag für die 8 Sprachen (Texte, Desktop-Screenshots 1920 × 1080, Logos): entpacken und den Ordner `msstore-listing` unter Store-Einträge → Eintrag importieren einlesen. Es wird von `tool/msstore_listing.py` aus den Google-Play-Texten und `store/windows/listing_template.csv` (der aus dem Partner Center exportierten Vorlage) erzeugt.
4. Ein Microsoft-Entra-ID-Verzeichnis (Azure AD) mit dem Partner-Center-Konto verknüpfen, dort eine Anwendung mit der Rolle „Manager“ erstellen und dann in GitHub-**Secrets** speichern: `PARTNER_CENTER_TENANT_ID`, `PARTNER_CENTER_CLIENT_ID`, `PARTNER_CENTER_CLIENT_SECRET`.

Die Produktion läuft über den Workflow `Promote` (Stufe `prod`): eine neue Einreichung (Version `2.0.<Build>.0`) mit dem gesamten Eintrag der 8 Sprachen: Texte, Neuerungen, Funktionen, Suchbegriffe, Screenshots und Logos dieses Builds (`tool/msstore_submit.py`, Microsoft-Store-Übermittlungs-API). Ist noch eine Einreichung ausstehend (in der Zertifizierung, in der Veröffentlichung oder als in Partner Center geöffneter Entwurf), wird nichts gesendet und ein Issue eröffnet: Der Store akzeptiert nur eine ausstehende Einreichung.

**Geschlossene und offene Tests (Paket-Flights).** Sobald die App veröffentlicht ist, lassen sich in Partner Center → App → Paket-Flights („Package flights“) Flights für Gruppen bekannter Benutzer anlegen (Microsoft-Konto-Adressen der Tester). Den Namen des Flights für den geschlossenen Test, wie in Partner Center angezeigt (etwa `Tests fermés`), oder seine ID in die Variable `MSSTORE_ALPHA_FLIGHT_ID` eintragen. Der Workflow `Promote` sendet dann das Paket eines Builds an den Flight seiner Stufe (nur das Paket: Flights haben keinen eigenen Eintrag). Die Tester einer Gruppe erhalten diese Version über den Store; alle anderen behalten die Produktionsversion. Beim Anlegen eines Flights öffnet Partner Center einen Einreichungsentwurf, den die API nicht ersetzen kann: Laden Sie einmal das MSIX eines Builds (Artefakt `windows` seines `Pipeline`-Laufs) hoch und reichen Sie ihn ein; die nächsten Promotions laufen über die Pipeline (bis dahin öffnet Promote ein Issue mit dem Link zum Entwurf). Löschen Sie diesen ersten Entwurf nicht: Der Flight wird mit ihm gelöscht. Ein von der Pipeline selbst hinterlassener Entwurf wird ersetzt.

## Veröffentlichungskanäle

Jeder Store hat vier Stufen. `main` speist bei jedem Push edge; der Workflow `Promote` (`.github/workflows/promote.yml`) bringt einen Build in die weiteren Stufen. Er baut nichts: Jede Stufe erhält genau den Build, der die vorherigen durchlaufen hat.

| Stufe | Wie | GitHub (`github`) | Google Play (`play`) | Microsoft Store (`msstore`) | Snap Store (`snap`) | Web-App (`web`) |
| --- | --- | --- | --- | --- | --- | --- |
| edge | Jeder Push auf `main` | Pre-Release `v<Version>-<Build>`, Titel endet auf `· edge` | Interner Test | — | `edge` | `/edge/` |
| alpha: geschlossene Tests | Tag `<store>/alpha/…` | Pre-Release, Titel endet auf `· alpha` | Geschlossener Test (Track `alpha`) | Paket-Flight `MSSTORE_ALPHA_FLIGHT_ID` | `beta` | `/alpha/` |
| preprod: offene Tests | Tag `<store>/preprod/…` | Pre-Release, Titel endet auf `· preprod` | Offener Test (Track `beta`) | Produktion für 50 % der Kunden, mit Store-Eintrag | `candidate` | `/preprod/` |
| prod | Tag `<store>/prod/…` | Neuestes Release | Produktion, mit Store-Eintrag | Produktionseinreichung, mit Store-Eintrag | `stable` | Wurzel der Website |

- **Kein Edge im Microsoft Store**: Jede Einreichung durchläuft die Zertifizierung (Stunden bis Tage), und nur eine kann ausstehen; eine Einreichung bei jedem Push würde also meist abgelehnt. Eine öffentliche Beta hat der Store auch nicht: preprod ist dort eine Produktionseinreichung für einen Teil der Kunden (schrittweise Einführung, `MSSTORE_PREPROD_ROLLOUT` %, standardmäßig 50), mit Store-Eintrag; prod schließt sie für alle Kunden ab, wenn es derselbe Build ist, ohne neue Zertifizierung.
- **Store-Einträge**: Google Play und der Microsoft Store haben einen einzigen Eintrag für alle Kanäle, daher gehen Texte und Screenshots eines Builds nur mit prod hinaus (im Microsoft Store schon mit preprod); die Testkanäle erhalten seine Neuerungen.
- **Snap-Kanäle ziehen nach unten nach**: Snap-Kanäle sind unabhängig, daher veröffentlicht eine Weitergabe die Revision auch in jedem niedrigeren Kanal (bis `edge`), der einen älteren Build enthält; ein niedrigerer Kanal mit einem neueren Build behält ihn. Sonst bliebe, wer `beta` folgt, auf einem älteren Build als `stable`. Google-Play-Tester erhalten ohnehin die höchste Version der Tracks, auf die sie Zugriff haben, und die Web-App macht es über ihre Adressen genauso.

Zwei Wege, einen Build weiterzugeben:

- **Mit einem Tag** auf dem Commit des Builds, einer pro Store: `git tag play/alpha/v2.1.0-95 v2.1.0-95 && git push origin play/alpha/v2.1.0-95`.
- **Manuell**: Actions → Promote → Run workflow, den Build (`latest` oder ein Release-Tag wie `v2.1.0-95`), die Stufe und die Stores wählen. Der Workflow legt dann die Tags `<store>/<stufe>/<release-tag>` an.

Wo welcher Build ist: die Tags (`git tag -l '*/prod/*'` für die Produktion, `git tag -l 'play/*'` für einen Store, neueste zuletzt), der Abschnitt „Channels“ in jedem GitHub-Release und die Deployments des Repositorys (eine Umgebung pro Store und Stufe: `play-edge`, `play-alpha`, …, `snap-prod`). Nur Builds, deren Pipeline ein GitHub-Release veröffentlicht hat, können weitergegeben werden, innerhalb von 90 Tagen (so lange bleiben die Artefakte der Store-Einträge erhalten). Optionale Variable: `PLAY_PRODUCTION_ROLLOUT` (zum Beispiel `0.2`) für eine schrittweise Einführung in der Produktion bei Google Play. Web-App: `https://juadde.github.io/money_converter/` liefert prod, `/preprod/` und `/alpha/` die offenen und geschlossenen Tests, `/edge/` den neuesten Build von `main`. Jede Adresse liefert den neuesten Build, der ihre Stufe oder eine höhere erreicht hat (Tags `web/<stufe>/…`; zum Zurückrollen die neueren Tags löschen), und bis zur ersten Weitergabe den Edge-Build; alle erhalten an jedem Arbeitstag die EZB-Kurse des Tages.

**GitHub App für Veröffentlichungen** (Tags der Promotions): GitHub verweigert dem Workflow-Token einen Tag auf einem Commit, dessen Workflows sich von denen von `main` unterscheiden; ein Build, der älter ist als die letzte Workflow-Änderung, ließe sich also nicht befördern. Die Tags werden daher mit dem Token einer eigenen GitHub App erstellt: Settings → Developer settings → GitHub Apps → New GitHub App (Webhook aus, nur auf diesem Konto installierbar), Repository permissions **Contents** und **Workflows** auf „Read and write“; unter Credentials → Key pairs einen privaten Schlüssel erzeugen; die App in diesem Repository installieren. Dann die Variable `RELEASE_APP_CLIENT_ID` (die Client ID der App) und das Secret `RELEASE_APP_PRIVATE_KEY` (die ganze `.pem`-Datei). Ein von dieser App gepushter Tag startet keine erneute Promotion.

**AUR** (`aur`, nur prod): Das Paket `money-converter-bin`, ein Rezept, das das Linux-tar.gz des Releases wie die obigen Pakete installiert, wird bei jeder Produktionsfreigabe vom Workflow `Promote` im AUR aktualisiert; die Pipeline baut und installiert es bereits unter Arch Linux. Einmalige Einrichtung: ein Konto auf aur.archlinux.org mit einem eigenen öffentlichen SSH-Schlüssel, der private Schlüssel im Secret `AUR_SSH_PRIVATE_KEY` sowie die Variablen `AUR_USERNAME` und `AUR_EMAIL` für die AUR-Commits und die Maintainer-Zeile. Der erste Push legt das Paket an.

**Chocolatey** (`choco`, nur prod): Das Paket `money-converter` (`choco/`, `tool/choco_package.py`), dessen Installationsskript das Windows-Zip des Releases herunterlädt und seinen SHA-256 prüft, wird mit jedem Produktions-Release vom Workflow `Promote` an das Chocolatey Community Repository gesendet (Version `<version>.<build>`, zum Beispiel 2.2.2.153); die Pipeline installiert und entfernt es bereits unter Windows. Jede Version durchläuft die Moderation des Community Repository, bevor Nutzer sie erhalten (die erste prüft ein Mensch, was Tage dauern kann). Einmalige Einrichtung: ein Konto auf community.chocolatey.org, sein API-Schlüssel im Secret `CHOCOLATEY_API_KEY` und die Variable `CHOCOLATEY_USERNAME`, falls das Konto nicht `juadde` (Eigentümer des Pakets) ist.

**Bestätigung vor der Produktion** (empfohlen): unter Settings → Environments für jedes von `github-prod`, `play-prod`, `msstore-prod`, `snap-prod`, `aur-prod` und `choco-prod` (mit genau diesen Namen anlegen, falls der erste Lauf das noch nicht getan hat; das geht ebenso für die preprod-Umgebungen):

- **Required reviewers**: sich selbst eintragen und „Prevent self-review“ nicht ankreuzen. Der Store-Job wartet dann, bis Sie im Lauf auf „Review deployments“ klicken (GitHub schickt auch eine E-Mail).
- **Deployment branches and tags**: „Selected branches and tags“, mit dem Branch `main` (manueller Start) und den Tags dieses Stores und dieser Stufe, etwa `play/prod/v*` (Start per Tag). Keine Produktion von einem anderen Branch.

## Code-Signatur für Windows

[Code signing policy](CODE_SIGNING.md) (Signaturrichtlinie). Die Windows-App (`moneyconverter.exe`, im Zip der GitHub-Releases und im MSIX) wird kostenlos von der SignPath Foundation signiert werden, einem Programm für Open-Source-Software: **Bewerbung läuft**, die App ist noch nicht signiert. Bis dahin und ohne die folgenden Einstellungen wird sie unsigniert veröffentlicht.

1. Bei [signpath.org](https://signpath.org) mit diesem Repository bewerben (Lizenz GPL-3.0). Zwei-Faktor-Authentifizierung auf GitHub und SignPath aktivieren.
2. Nach der Annahme in SignPath: Projekt `money_converter`, Artefaktkonfiguration `windows` aus `store/signpath/artifact-configuration.xml` (nur `moneyconverter.exe` wird signiert, Produktname und Version werden geprüft), Signaturrichtlinie `release-signing` mit manueller Freigabe, mit diesem GitHub-Repository als vertrauenswürdigem Build-System verknüpft.
3. GitHub: Secret `SIGNPATH_API_TOKEN` (Token eines CI-Benutzers, der Anfragen stellen darf), Variable `SIGNPATH_ORGANIZATION_ID`. Optional: `SIGNPATH_PROJECT_SLUG`, `SIGNPATH_SIGNING_POLICY_SLUG`, `SIGNPATH_ARTIFACT_CONFIGURATION_SLUG`, falls die Namen abweichen.
4. Jede Signaturanfrage wird in SignPath von Hand freigegeben (der Job wartet bis zu 2 Stunden); signiert werden daher nur diese Builds: ein manueller Lauf von `Pipeline` mit **sign-windows** oder jeder Push auf `main`, wenn die Variable `SIGNPATH_SIGN_EVERY_BUILD` `true` ist. Den signierten Build befördern: Die Release-Notes geben an, ob das Zip signiert ist.

Once accepted: free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org).

## Lizenz

Copyright (C) 2026 Julien Addé

Dieses Programm ist freie Software: Sie können es unter den Bedingungen der GNU General Public License, wie von der Free Software Foundation veröffentlicht, weitergeben und/oder verändern, entweder gemäß Version 3 der Lizenz oder (nach Ihrer Wahl) jeder späteren Version (`GPL-3.0-or-later`).

Dieses Programm wird in der Hoffnung verbreitet, dass es nützlich ist, aber OHNE JEDE GEWÄHRLEISTUNG, sogar ohne die implizite Gewährleistung der MARKTREIFE oder der EIGNUNG FÜR EINEN BESTIMMTEN ZWECK. Weitere Einzelheiten in der Datei [LICENSE](LICENSE). Rechtlich verbindlich ist allein der englische Lizenztext.
