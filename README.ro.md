[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | [Español](README.es.md) | [Italiano](README.it.md) | [Polski](README.pl.md) | **Română** | [Lietuvių](README.lt.md)

# Money Converter

Convertor valutar bazat pe
[cursurile de schimb de referință ale euro publicate de Banca Centrală Europeană](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.ro.html),
puse la dispoziție ca date deschise în fiecare zi lucrătoare în jurul orei 16:00 CET.

Aplicație Flutter: Android, iOS, macOS, web, Windows și Linux dintr-o singură bază de cod.

## Funcționalități

- Conversie în timp real pe măsură ce tastezi, între toate valutele publicate de BCE (plus euro).
- Valute cu paritate fixă față de euro, pe care BCE nu le publică: escudo capverdian (CVE), francii CFA (XOF, XAF), francul comorian (KMF), francul CFP (XPF), marca convertibilă bosniacă (BAM) și dobra (STN). Cursurile lor provin din paritatea oficială și din cursurile BCE ale zilei (`lib/models/euro_pegs.dart`).
- Inversarea perechii, căutarea unei valute după cod sau după nume.
- Cursurile zilei și un grafic al valorilor anterioare (1 săptămână, 1 lună, 3 luni); atingerea graficului afișează valoarea dintr-o zi.
- Funcționează offline cu ultimele cursuri salvate.
- Steaguri în SVG (pachetul `country_flags`), vizibile pe toate platformele, inclusiv Windows și Linux.
- Engleză, franceză, germană, spaniolă, italiană, poloneză, română și lituaniană: implicit limba dispozitivului (engleză dacă nu este tradusă), modificabilă în aplicație și memorată; temă deschisă și întunecată.

Politica de confidențialitate (cerută de magazine): `site/privacy.html`, publicată la https://juadde.github.io/money_converter/privacy.html.

## De unde provin cursurile

1. **Direct de la BCE**: `eurofxref-hist-90d.xml` (90 de zile, deci cursurile zilei și istoricul într-o singură cerere).
2. **Rezervă**: `rates.json`, o copie JSON a aceluiași fișier, regenerată de workflow-ul `Scheduled` și servită de GitHub Pages lângă aplicația web.
3. **Cache local**: ultimul răspuns, refolosit timp de o oră, apoi ca ultimă soluție când rețeaua nu este disponibilă.

Serverul BCE nu trimite antet CORS, deci un browser nu îi poate citi XML-ul. De aceea versiunea web citește direct `rates.json` (aceeași origine).

URL-ul de rezervă se poate schimba la compilare:

```sh
flutter run --dart-define=RATES_FALLBACK_URL=https://example.org/rates.json
```

## Dezvoltare

Folderele `android/`, `ios/`, `macos/`, `web/`, `windows/` și `linux/` nu sunt versionate: un script le generează cu `flutter create` și aplică setările necesare aplicației (permisiunea Internet, numele aplicației, pictogramele).

```sh
bash tool/bootstrap_platforms.sh
flutter pub get
flutter test
flutter run
```

Pentru a rula versiunea web local este nevoie de un `rates.json` lângă aplicație sau de un URL de rezervă:

```sh
python3 tool/ecb_to_json.py --output web/rates.json
flutter run -d chrome
```

## Pictogramă

Pictograma (o bancnotă verde) este desenată în SVG în `assets/icon/`. După o modificare, se regenerează fișierele PNG, apoi pictogramele platformelor:

```sh
rsvg-convert -w 1024 -h 1024 assets/icon/bill.svg -o assets/icon/icon.png
rsvg-convert -w 1024 -h 1024 assets/icon/bill_foreground.svg -o assets/icon/icon_foreground.png
dart run flutter_launcher_icons
```

## Organizarea codului

| Folder | Conținut |
| --- | --- |
| `lib/models` | Cursurile unei zile, instantaneu, istoricul unei perechi, parități cu euro |
| `lib/data` | Citirea XML-ului BCE și a JSON-ului, surse HTTP, cache, depozit cu rezervă |
| `lib/state` | Provideri Riverpod (cursuri, pereche, sumă și limbă memorate) |
| `lib/ui` | Ecranul principal, selectorul de valută, graficul, steagurile |
| `lib/l10n` | Textele în cele 8 limbi |
| `screenshots` | Generarea capturilor de ecran pentru magazine |
| `fastlane/metadata/android` | Fișa Google Play în cele 8 limbi |
| `site` | Pagina politicii de confidențialitate |
| `tool` | Generarea platformelor, XML BCE în JSON, grafica și verificările pentru magazine |
| `assets/icon` | Pictograma aplicației (surse SVG și PNG de 1024 px) |

## Integrare și livrare continuă

- **Pipeline** (`.github/workflows/ci.yml`), la fiecare PR, la fiecare push pe `main` și manual din fila Actions (alegând ce se publică). În paralel: verificări (analiză, teste, teste unitare ale scripturilor din `tool/`, fișa din magazin, pachete Dart și GitHub Actions la zi), scanarea vulnerabilităților și fiecare build o singură dată: APK și App Bundle Android, zip și MSIX Windows, tar.gz și snap Linux, zip macOS, `.ipa` iOS nesemnat, aplicația web, capturile pentru magazine. Apoi, în afara pull request-urilor și numai dacă totul a trecut: pre-release-ul GitHub `v<versiune>-<build>`, aplicația web pe GitHub Pages și canalul de test al fiecărui magazin după activare (pista de testare Google Play, package flight Microsoft Store, `edge` în Snap Store). Un singur număr de build pentru toate platformele: numărul de rulare al acestui workflow.
- **Production** (`.github/workflows/production.yml`): trece unul dintre aceste build-uri în producție, magazin cu magazin, și îl marchează cu un tag (vezi „Lansări în producție”).
- **Scheduled** (`.github/workflows/scheduled.yml`): în fiecare zi lucrătoare după publicarea BCE, redistribuirea web cu un `rates.json` la zi.
- **Security** (`.github/workflows/security.yml`): scanarea vulnerabilităților în fiecare luni și manual; pipeline-ul o rulează și la fiecare PR și push.
- Componente comune: `.github/actions/` (instalarea Flutter, cheia de încărcare Android, issue-urile magazinelor) și workflow-ul reutilizabil `reusable-web.yml`.
- O încărcare într-un magazin care cere o intervenție (trimitere Microsoft Store încă în așteptare, modificări Google Play de trimis la examinare) nu face rularea să eșueze: deschide un issue GitHub cu eticheta `store:<magazin>`, care trimite un e-mail proprietarului depozitului, iar următoarea publicare în acel magazin îl închide.

### Setări unice pe GitHub

- **Pages**: Settings → Pages → Source: „GitHub Actions”. Pentru un depozit privat, Pages cere un abonament plătit; altfel depozitul trebuie să fie public.
- **Android**: APK-ul din release-urile GitHub este semnat cu cheia de încărcare, deci nu poate actualiza o versiune instalată din Google Play (dezinstaleaz-o mai întâi). Build-urile pentru Play Store sunt semnate cu cheia de încărcare (vezi mai jos).
- **macOS și iOS**: release-urile GitHub conțin o aplicație macOS (semnată ad hoc, dar nenotarizată: macOS cere o confirmare prima dată) și un `.ipa` iOS nesemnat, care se poate instala doar cu un instrument de sideloading ce îl semnează cu propriul cont Apple. App Store, TestFlight sau o aplicație macOS notarizată ar cere un cont Apple Developer și certificatele lui ca secrete.

## Securitate și SBOM

Pentru a raporta o vulnerabilitate, vezi [SECURITY.md](SECURITY.md) (raport privat pe GitHub, fără issue public).

- **SBOM**: fiecare build are lista de componente software în format SPDX, generată cu [Syft](https://github.com/anchore/syft) (pachetele Dart și Flutter din `pubspec.lock` și componentele găsite în build). Release-urile GitHub au câte una pentru fiecare fișier (`<fișier>.spdx.json`); aplicația web o publică pe a sa la [sbom.spdx.json](https://juadde.github.io/money_converter/sbom.spdx.json); build-urile pentru magazine o păstrează ca artefact al rulării.
- **Atestări**: fișierele release-urilor au o atestare de proveniență a build-ului și o atestare SBOM, semnate cu Sigstore. Pentru a verifica un fișier: `gh attestation verify money-converter-android.apk -R juadde/money_converter`.
- **Scanarea vulnerabilităților**: job-ul `Security` din pipeline scanează SBOM-ul cu [Grype](https://github.com/anchore/grype). Un pull request eșuează la o vulnerabilitate ridicată sau critică pentru care există o corecție. Pe `main` și în fiecare luni, toate rezultatele ajung în fila Security (Code scanning), iar dependențele în graficul de dependențe.
- **Dependabot** (`.github/dependabot.yml`): în fiecare luni, un pull request pentru pachetele Dart și unul pentru GitHub Actions; actualizările de securitate imediat.

Setare unică: Settings → Code security → se activează „Private vulnerability reporting”, „Dependabot alerts” și „Dependabot security updates”.

## Play Store

Pipeline-ul creează un Android App Bundle (`.aab`) semnat cu cheia de încărcare și îl încarcă, cu noutățile lui, pe o pistă de testare Google Play cu [fastlane](https://docs.fastlane.tools/actions/upload_to_play_store/). Workflow-ul `Production` publică apoi același build în producție, cu întreaga fișă: texte, pictogramă, imagine prezentată și capturi (vezi „Lansări în producție”). `versionCode` este numărul de rulare al workflow-ului, deci crește la fiecare încărcare. ID-ul aplicației este `com.juadde.moneyconverter`; nu se mai poate schimba după ce aplicația există pe Google Play.

| Declanșator | Ce se întâmplă |
| --- | --- |
| Push pe `main` | Nimic cât timp variabila `PLAY_STORE_ENABLED` nu este `true`; apoi încărcare pe pista de testare `PLAY_TRACK` (implicit `internal`), fără fișă |
| Rulare manuală (fila Actions) | Build și încărcare pe pista de testare aleasă; fără cont de serviciu, bundle-ul este disponibil doar ca artefact al rulării |
| Pull request | Build semnat cu o cheie de unică folosință, nu se încarcă nimic |

Dacă Google Play nu acceptă trimiterea automată a modificărilor la examinare (aplicație supusă examinării, publicare gestionată, modificări în așteptare în Play Console), versiunea este încărcată fără a fi trimisă la examinare, iar un issue cere selectarea opțiunii „Trimite spre examinare” în Play Console (`tool/play_publish.sh`).

### Fișa din Play Store

Întreaga fișă se află în depozit și se publică la fiecare lansare în producție, pentru cele 8 limbi (`fastlane/metadata/android/<limbă>/`):

| Fișier | Conținut | Limită |
| --- | --- | --- |
| `title.txt` | Numele aplicației | 30 de caractere |
| `short_description.txt` | Descriere scurtă | 80 de caractere |
| `full_description.txt` | Descriere completă | 4.000 de caractere |
| `changelogs/default.txt` | Noutățile versiunii („What's new”) | 500 de caractere |
| `images/icon.png`, `images/featureGraphic.png` | Pictogramă de 512 px și grafică de prezentare 1024 × 500 (`tool/store_graphics.py`) | |
| `images/phoneScreenshots/` | 4 capturi de ecran 1080 × 1920, **generate** la fiecare publicare de `screenshots/screenshots_test.dart` cu cursurile BCE ale zilei | |

`tool/check_store_metadata.py` verifică limitele (rulat de CI). Pentru a vedea capturile local:

```sh
python3 tool/ecb_to_json.py --output screenshots/rates.json
flutter test --update-goldens screenshots/
```

### Configurare (o singură dată)

1. **Cheia de încărcare.** Pe calculatorul tău (cu Java instalat):

   ```sh
   keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
     -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 upload-keystore.jks   # macOS: base64 -i upload-keystore.jks
   ```

   Păstrează fișierul `.jks` și parolele lui într-un loc sigur, în afara depozitului. Evită barele oblice inverse în parole.

2. **Secrete GitHub** (Settings → Secrets and variables → Actions → Secrets):
   `ANDROID_KEYSTORE_BASE64` (rezultatul `base64`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` (opțional dacă este identică cu parola keystore-ului). Variabilă (nu secret): `ANDROID_KEY_ALIAS` (`upload`); nu este sensibilă, iar ca secret GitHub ar ascunde acel cuvânt peste tot în loguri.

3. **Aplicația în Play Console**: crearea aplicației, completarea fișei și a chestionarelor (conținut, confidențialitate…), apoi activarea semnării aplicațiilor de către Google Play.

4. **Prima încărcare manuală** (cerută de Google): rularea workflow-ului `Pipeline` din fila Actions, descărcarea artefactului `android` (`money-converter-android.aab`), apoi încărcarea lui în Play Console pe canalul „Testare internă”.

5. **Cont de serviciu** pentru încărcările automate: în Google Cloud se creează un cont de serviciu și o cheie JSON, se activează Google Play Android Developer API, apoi se invită adresa contului de serviciu în Play Console (Utilizatori și permisiuni) cu dreptul de a publica pe canalele de testare. Conținutul JSON se pune în secretul `PLAY_SERVICE_ACCOUNT_JSON`.

6. **Activarea încărcărilor automate** (Settings → Secrets and variables → Actions → Variables):
   - `PLAY_STORE_ENABLED` = `true`
   - `PLAY_TRACK` (opțional): `internal`, `alpha` (testare închisă) sau `beta` (testare deschisă); producția trece prin workflow-ul `Production`
   - `PLAY_RELEASE_STATUS` (opțional): implicit `completed`; se folosește `draft` cât timp aplicația nu a fost niciodată publicată, altfel Google respinge încărcarea.

### Bine de știut

- Pentru un cont personal de dezvoltator creat după 13 noiembrie 2023, Google cere, înainte de deschiderea producției, o testare închisă cu cel puțin 12 testeri înscriși timp de 14 zile consecutive. Testarea internă nu contează: folosește canalul `alpha` pentru această testare închisă.
- **„Semnat cu cheia greșită” în Play Console**: se compară amprentele keystore-ului tău, afișate pe calculatorul tău de `keytool -list -v -keystore upload-keystore.jks -alias upload` (jurnalele rulărilor sunt publice și nu le arată niciodată), cu Play Console → Testare și lansare → Integritatea aplicației → Certificatul cheii de încărcare. Se încarcă doar artefactele `android`: cele `android-dry-run` provin din pull requesturi și sunt semnate cu o cheie de unică folosință. Dacă la Google este înregistrată altă cheie decât a ta, cere acolo resetarea cheii de încărcare cu certificatul exportat prin `keytool -export -rfc -keystore upload-keystore.jks -alias upload -file upload_certificate.pem`.

## Windows și Linux

Workflow-ul `Pipeline` creează, la fiecare push pe `main` (sau manual din fila Actions):

- **Linux**: un snap (`money-converter`, bază `core24`, extensia GNOME);
- **Windows**: un pachet MSIX pentru Microsoft Store.

Ambele pachete sunt mereu disponibile ca artefacte ale rulării. Publicarea urmează aceeași logică precum Play Store:

| Declanșator | Snap Store | Microsoft Store |
| --- | --- | --- |
| Push pe `main` | Când variabila `SNAP_STORE_ENABLED` este `true`: canalul `SNAP_CHANNEL` (`edge`) | Când variabila `MSSTORE_ENABLED` este `true` și este definit un package flight (`MSSTORE_FLIGHT_ID`) |
| Rulare manuală (fila Actions) | Dacă datele de autentificare sunt configurate | Dacă datele de autentificare sunt configurate |
| Pull request | Niciodată (doar build) | Niciodată (doar build) |

### Snap Store (o singură dată)

1. Se creează un cont pe [snapcraft.io](https://snapcraft.io) și se rezervă numele: `snapcraft register money-converter`. Dacă numele este ocupat, se alege altul și se schimbă în `snap/snapcraft.yaml` (câmpul `name`, numele aplicației și numele fișierului `.desktop` din `snap/gui/`).
2. Se generează date de autentificare pentru CI:

   ```sh
   snapcraft export-login --snaps=money-converter --acls=package_access,package_push,package_update,package_release -
   ```

3. Rezultatul se pune în secretul `SNAPCRAFT_STORE_CREDENTIALS`.
4. Se activează publicarea automată: variabila `SNAP_STORE_ENABLED` = `true`.
5. Opțional: variabila `SNAP_CHANNEL` alege canalul de test al `main` (implicit `edge`, `beta` sau `candidate`); `stable` trece prin workflow-ul `Production`.
6. Fișa: pipeline-ul pune în fiecare snap textele în engleză (rezumatul și descrierea din fișa Google Play), pictograma, licența și linkurile (`tool/snap_metadata.py`), iar magazinul le aplică atunci când o revizie este publicată pe `stable`: se verifică faptul că „Update metadata on release” este activat pe pagina fișei snap-ului. Snap Store nu are API pentru capturi: când se schimbă, se încarcă manual cele din artefactul `snap-listing-…` (capturi și bannerul 1920 × 640 `store/snap/banner.png`).

### Microsoft Store (o singură dată)

1. Este nevoie de un cont de dezvoltator în [Partner Center](https://partner.microsoft.com/dashboard), unde se rezervă numele aplicației.
2. Pe pagina aplicației, la „Identitatea produsului”, se copiază în **variabilele** GitHub:
   - `MSSTORE_IDENTITY_NAME` (Package/Identity/Name)
   - `MSSTORE_PUBLISHER` (Package/Identity/Publisher, de forma `CN=…`)
   - `MSSTORE_PUBLISHER_DISPLAY_NAME` (Package/Properties/PublisherDisplayName)
   - `MSSTORE_PRODUCT_ID` (Store ID, 12 caractere)
3. Se face **prima trimitere manual** (cerută de Microsoft): se rulează workflow-ul `Pipeline`, se descarcă artefactul `windows` (`money-converter-windows-x64.msix`) și se încarcă într-o trimitere din Partner Center, împreună cu fișa, capturile de ecran și clasificarea pe vârste. Artefactul `windows-store-listing-…` al aceleiași rulări conține întreaga fișă pentru cele 8 limbi (texte, capturi desktop 1920 × 1080, sigle): se dezarhivează și se importă folderul `msstore-listing` în Fișe Store → Importă fișa. Este generat de `tool/msstore_listing.py` din textele Google Play și din `store/windows/listing_template.csv` (șablonul exportat din Partner Center).
4. Se asociază un director Microsoft Entra ID (Azure AD) cu contul Partner Center, se creează în el o aplicație cu rolul „Manager”, apoi se pun în **secretele** GitHub: `PARTNER_CENTER_TENANT_ID`, `PARTNER_CENTER_CLIENT_ID`, `PARTNER_CENTER_CLIENT_SECRET`.
5. Se activează publicarea automată: variabila `MSSTORE_ENABLED` = `true`.

Producția trece prin workflow-ul `Production`: o nouă trimitere (versiunea `2.0.<build>.0`) cu întreaga fișă a celor 8 limbi: texte, noutăți, funcții, termeni de căutare, capturile și logourile acelui build (`tool/msstore_submit.py`, API-ul de trimitere Microsoft Store). Dacă o trimitere este încă în așteptare (în certificare, în curs de publicare sau ciornă deschisă în Partner Center), nu se trimite nimic și se deschide un issue: magazinul acceptă o singură trimitere în așteptare.

**Beta (package flight).** După publicarea aplicației, Partner Center → aplicația → Package flights permite crearea unui flight pentru un grup de utilizatori cunoscuți (adresele conturilor Microsoft ale testerilor). ID-ul lui se pune în variabila `MSSTORE_FLIGHT_ID`: fiecare push pe `main` trimite atunci pachetul în acel flight (doar pachetul: flight-urile nu au fișă proprie). Testerii din grup primesc această versiune din magazin; ceilalți păstrează versiunea de producție.

## Lansări în producție

`main` alimentează doar canalele de test. Pentru a trece un build în producție, se folosește workflow-ul `Production` (`.github/workflows/production.yml`). Nu construiește nimic: publică, magazin cu magazin, exact build-ul care a trecut prin canalele de test.

| Magazin (prefixul tag-ului) | Canal de test, din `main` | Producție |
| --- | --- | --- |
| `github` | Pre-release `v<versiune>-<build>` | Marcat drept cel mai recent release |
| `play` | Pista `PLAY_TRACK` (`internal`) | Pista de producție, cu fișa acelui build (`tool/play_release.py`) |
| `msstore` | Package flight `MSSTORE_FLIGHT_ID` | Trimitere de producție cu întreaga fișă |
| `snap` | Canalul `SNAP_CHANNEL` (`edge`) | Aceeași revizie publicată pe `stable` (`tool/snap_promote.py`) |

Două moduri de pornire:

- **Manual**: Actions → Production → Run workflow, se alege build-ul (`latest` sau un tag de release, de exemplu `v2.0.0-87`) și magazinele. Workflow-ul pune apoi tag-ul `<magazin>/<tag de release>` pe commit.
- **Cu un tag**: `git tag play/v2.0.0-87 v2.0.0-87 && git push origin play/v2.0.0-87` (un tag pentru fiecare magazin, pe commit-ul acelui build).

Ce este în producție și unde: tag-urile (`git tag --list 'play/*'`, cel mai recent la final), secțiunea „Production” adăugată fiecărui release GitHub și Deployments ale depozitului (mediile `play-production`, `msstore-production`, `snap-stable`, `github-release`). Doar build-urile al căror pipeline a publicat un release GitHub pot trece în producție, în 90 de zile (cât se păstrează artefactele fișei). Variabilă opțională: `PLAY_PRODUCTION_ROLLOUT` (de exemplu `0.2`) pentru o lansare treptată pe Google Play. Aplicația web are un singur site: urmează `main`.

**Confirmare înainte de producție** (recomandat): în Settings → Environments, pentru fiecare dintre `play-production`, `msstore-production`, `snap-stable`, `github-release` (creați-le cu aceste nume dacă prima rulare nu a făcut-o încă):

- **Required reviewers**: adăugați-vă pe dumneavoastră, lăsând „Prevent self-review” nebifat. Jobul magazinului așteaptă atunci să apăsați „Review deployments” în rulare (GitHub trimite și un e-mail).
- **Deployment branches and tags**: „Selected branches and tags”, cu ramura `main` (pornire manuală) și tagul magazinului, de exemplu `play/v*` (pornire prin tag). Fără producție din altă ramură.

## Licență

Copyright (C) 2026 Julien Addé

Acest program este software liber: îl puteți redistribui și/sau modifica în condițiile Licenței Publice Generale GNU publicate de Free Software Foundation, fie versiunea 3 a licenței, fie (la alegerea dumneavoastră) orice versiune ulterioară (`GPL-3.0-or-later`).

Acest program este distribuit în speranța că va fi util, dar FĂRĂ NICIO GARANȚIE, chiar și fără garanția implicită de VANDABILITATE sau de ADECVARE PENTRU UN ANUMIT SCOP. Pentru detalii, consultați fișierul [LICENSE](LICENSE). Doar textul în limba engleză al licenței are valoare juridică.
