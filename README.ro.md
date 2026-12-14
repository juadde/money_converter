[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | [Español](README.es.md) | [Italiano](README.it.md) | [Polski](README.pl.md) | **Română** | [Lietuvių](README.lt.md)

# Money Converter

Convertor valutar bazat pe
[cursurile de schimb de referință ale euro publicate de Banca Centrală Europeană](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.ro.html),
puse la dispoziție ca date deschise în fiecare zi lucrătoare în jurul orei 16:00 CET.

Aplicație Flutter: Android, iOS, macOS, web, Windows și Linux dintr-o singură bază de cod.

## Descarcă aplicația

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [Aplicația web](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [Lansări GitHub](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows: vezi [Code signing policy](CODE_SIGNING.md) (politica de semnare).

## Funcționalități

- Conversie în timp real pe măsură ce tastezi, între toate valutele publicate de BCE (plus euro).
- Valute cu paritate fixă față de euro, pe care BCE nu le publică: escudo capverdian (CVE), francii CFA (XOF, XAF), francul comorian (KMF), francul CFP (XPF), marca convertibilă bosniacă (BAM) și dobra (STN). Cursurile lor provin din paritatea oficială și din cursurile BCE ale zilei (`lib/models/euro_pegs.dart`).
- Somul kârgâz (KGS), pe care BCE nu îl publică nici el și care nu este legat de euro: cursul oficial al Băncii Naționale a Republicii Kârgâze (`lib/models/nbkr.dart`).
- Inversarea perechii, căutarea unei valute după cod sau după nume.
- Valutele recente primele în listă, suma convertită și în fiecare, iar rezultatul se copiază cu o atingere.
- Sumele cu separatori de mii (1.000 sau 1 000) sunt înțelese; valutele fără subdiviziuni (JPY, KRW, franci CFA…) sunt afișate fără zecimale.
- Linkuri către o conversie (`?from=EUR&to=JPY&amount=50`): aplicația copiază unul pentru partajare; aplicația web se deschide pe el și își ține adresa la zi.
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

**Somul kârgâz**: workflow-ul `Scheduled` publică și `nbkr.json` (același format ca `rates.json`), valoarea euro în somi zi de zi după NBKR: din istoricul său `dailyeng.xls` (ultimele 100 de zile) și din tabelul zilei `daily.xml` (cel mai recent curs). Fiecare curs este datat cu ziua de la care se aplică. Fiecare build, inclusiv cel web, adaugă KGS din `nbkr.json` fiecărei zile din cursurile încărcate, cu cursul în vigoare în acea zi (`tool/nbkr_to_json.py`, `withCurrenciesFrom`). Dacă `nbkr.json` nu se poate descărca, KGS vine din cache, iar cursurile BCE se încarcă oricum. Aplicația nu contactează niciodată NBKR.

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
| `lib/data` | Citirea XML-ului BCE și a JSON-ului, surse HTTP, cache, depozit cu rezervă, linkuri către o conversie |
| `lib/state` | Provideri Riverpod (cursuri, pereche, sumă, limbă și valute recente memorate) |
| `lib/ui` | Ecranul principal, selectorul de valută, graficul, steagurile |
| `lib/l10n` | Textele în cele 8 limbi |
| `screenshots` | Generarea capturilor de ecran pentru magazine |
| `fastlane/metadata/android` | Fișa Google Play în cele 8 limbi |
| `site` | Pagina politicii de confidențialitate |
| `tool` | Generarea platformelor, XML BCE în JSON, grafica și verificările pentru magazine |
| `assets/icon` | Pictograma aplicației (surse SVG și PNG de 1024 px) |

## Integrare și livrare continuă

- **Pipeline** (`.github/workflows/ci.yml`), la fiecare PR, la fiecare push pe `main` și manual din fila Actions (alegând ce se publică). În paralel: verificări (analiză, teste cu acoperirea lor în rezumatul rulării, teste unitare ale scripturilor din `tool/`, fișa din magazin, pachete Dart și GitHub Actions la zi), scanarea vulnerabilităților și fiecare build o singură dată: APK și App Bundle Android, zip și MSIX Windows, tar.gz, snap și pachete .deb, .rpm și Arch Linux, zip macOS, `.ipa` iOS nesemnat, aplicația web, capturile pentru magazine. Apoi, în afara pull request-urilor și numai dacă totul a trecut: pre-release-ul GitHub `v<versiune>-<build>`, aplicația web la `/edge/` pe GitHub Pages și nivelul edge al fiecărui magazin după activare (testarea internă Google Play, `edge` în Snap Store). Un singur număr de build pentru toate platformele: numărul de rulare al acestui workflow.
- **Promote** (`.github/workflows/promote.yml`): trece unul dintre aceste build-uri în testare închisă, testare deschisă sau producție, magazin cu magazin, și îl marchează cu un tag (vezi „Canale de lansare”).
- **Scheduled** (`.github/workflows/scheduled.yml`): în fiecare zi lucrătoare după publicarea BCE, site-ul este redistribuit cu un `rates.json` la zi, fără a construi nimic: aplicațiile web vin din release-urile GitHub.
- **Security** (`.github/workflows/security.yml`): scanarea vulnerabilităților în fiecare luni și manual; pipeline-ul o rulează și la fiecare PR și push.
- Componente comune: `.github/actions/` (instalarea Flutter, cheia de încărcare Android, issue-urile magazinelor) și workflow-ul reutilizabil `reusable-pages.yml` (site-ul GitHub Pages).
- O încărcare într-un magazin care cere o intervenție (trimitere Microsoft Store încă în așteptare, modificări Google Play de trimis la examinare) nu face rularea să eșueze: deschide un issue GitHub cu eticheta `store:<magazin>`, care trimite un e-mail proprietarului depozitului, iar următoarea publicare în acel magazin îl închide.

### Setări unice pe GitHub

- **Pages**: Settings → Pages → Source: „GitHub Actions”. Pentru un depozit privat, Pages cere un abonament plătit; altfel depozitul trebuie să fie public. Pentru a urca aplicația web printr-un tag, permiteți și tagurile `web/*/v*` în Settings → Environments → `github-pages` → Deployment branches and tags.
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

Pipeline-ul creează un Android App Bundle (`.aab`) semnat cu cheia de încărcare și îl încarcă, cu noutățile lui, în testarea internă Google Play cu [fastlane](https://docs.fastlane.tools/actions/upload_to_play_store/). Workflow-ul `Promote` trece apoi același build în testare închisă, testare deschisă și producție, aceasta din urmă cu întreaga fișă: texte, pictogramă, imagine prezentată și capturi (vezi „Canale de lansare”). `versionCode` este numărul de rulare al workflow-ului, deci crește la fiecare încărcare. ID-ul aplicației este `com.juadde.moneyconverter`; nu se mai poate schimba după ce aplicația există pe Google Play.

| Declanșator | Ce se întâmplă |
| --- | --- |
| Push pe `main` | Nimic cât timp variabila `PLAY_STORE_ENABLED` nu este `true`; apoi încărcare în testarea internă (edge), fără fișă |
| Rulare manuală (fila Actions) | Build și încărcare în testarea internă; fără cont de serviciu, bundle-ul este disponibil doar ca artefact al rulării |
| Workflow-ul `Promote` | Testare închisă, testare deschisă, producție (vezi „Canale de lansare”) |
| Pull request | Build semnat cu o cheie de unică folosință, nu se încarcă nimic |

Dacă Google Play nu acceptă trimiterea automată a modificărilor la examinare (aplicație supusă examinării, publicare gestionată, modificări în așteptare în Play Console), versiunea este încărcată fără a fi trimisă la examinare, iar un issue cere selectarea opțiunii „Trimite spre examinare” în Play Console (`tool/play_publish.sh`, `tool/play_release.py`).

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

5. **Cont de serviciu** pentru încărcările automate: în Google Cloud se creează un cont de serviciu și o cheie JSON, se activează Google Play Android Developer API, apoi se invită adresa contului de serviciu în Play Console (Utilizatori și permisiuni) cu dreptul de a publica pe canalele de testare și în producție. Conținutul JSON se pune în secretul `PLAY_SERVICE_ACCOUNT_JSON`.

6. **Activarea încărcărilor automate** (Settings → Secrets and variables → Actions → Variables):
   - `PLAY_STORE_ENABLED` = `true`
   - `PLAY_RELEASE_STATUS` (opțional): implicit `completed`; se folosește `draft` cât timp aplicația nu a fost niciodată publicată, altfel Google respinge încărcarea.

### Bine de știut

- Pentru un cont personal de dezvoltator creat după 13 noiembrie 2023, Google cere, înainte de deschiderea producției, o testare închisă cu cel puțin 12 testeri înscriși timp de 14 zile consecutive. Testarea internă nu contează: trece build-urile la nivelul `alpha` (pista de testare închisă) pentru această testare închisă.
- **„Semnat cu cheia greșită” în Play Console**: se compară amprentele keystore-ului tău, afișate pe calculatorul tău de `keytool -list -v -keystore upload-keystore.jks -alias upload` (jurnalele rulărilor sunt publice și nu le arată niciodată), cu Play Console → Testare și lansare → Integritatea aplicației → Certificatul cheii de încărcare. Se încarcă doar artefactele `android`: cele `android-dry-run` provin din pull requesturi și sunt semnate cu o cheie de unică folosință. Dacă la Google este înregistrată altă cheie decât a ta, cere acolo resetarea cheii de încărcare cu certificatul exportat prin `keytool -export -rfc -keystore upload-keystore.jks -alias upload -file upload_certificate.pem`.

## Windows și Linux

Workflow-ul `Pipeline` creează, la fiecare push pe `main` (sau manual din fila Actions):

- **Linux**: un snap (`money-converter`, bază `core24`, extensia GNOME), plus pachete `.deb`, `.rpm` și Arch Linux (`.pkg.tar.zst`) făcute cu [nFPM](https://nfpm.goreleaser.com/) din `linux/packaging/` și atașate fiecărui release GitHub (aplicația în `/usr/lib/money-converter`, o comandă `money-converter` și o intrare în meniu; `.deb`-ul este instalat și verificat în pipeline);
- **Windows**: un pachet MSIX pentru Microsoft Store.

Ambele pachete sunt mereu disponibile ca artefacte ale rulării. Publicarea urmează aceeași logică precum Play Store:

| Declanșator | Snap Store | Microsoft Store |
| --- | --- | --- |
| Push pe `main` | Când variabila `SNAP_STORE_ENABLED` este `true`: canalul `edge` | Niciodată: Microsoft Store nu are edge (vezi „Canale de lansare”) |
| Rulare manuală (fila Actions) | Dacă datele de autentificare sunt configurate: canalul `edge` | Niciodată |
| Workflow-ul `Promote` | `beta`, `candidate`, `stable` | Package flight, lansare treptată, producție |
| Pull request | Niciodată (doar build) | Niciodată (doar build) |

### Snap Store (o singură dată)

1. Se creează un cont pe [snapcraft.io](https://snapcraft.io) și se rezervă numele: `snapcraft register money-converter`. Dacă numele este ocupat, se alege altul și se schimbă în `snap/snapcraft.yaml` (câmpul `name`, numele aplicației și numele fișierului `.desktop` din `snap/gui/`).
2. Se generează date de autentificare pentru CI:

   ```sh
   snapcraft export-login --snaps=money-converter --acls=package_access,package_push,package_update,package_release -
   ```

3. Rezultatul se pune în secretul `SNAPCRAFT_STORE_CREDENTIALS`.
4. Se activează publicarea automată: variabila `SNAP_STORE_ENABLED` = `true`.
5. Pipeline-ul publică doar pe `edge`; `beta`, `candidate` și `stable` trec prin workflow-ul `Promote` (vezi „Canale de lansare”).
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

Producția trece prin workflow-ul `Promote` (nivelul `prod`): o nouă trimitere (versiunea `2.0.<build>.0`) cu întreaga fișă a celor 8 limbi: texte, noutăți, funcții, termeni de căutare, capturile și logourile acelui build (`tool/msstore_submit.py`, API-ul de trimitere Microsoft Store). Dacă o trimitere este încă în așteptare (în certificare, în curs de publicare sau ciornă deschisă în Partner Center), nu se trimite nimic și se deschide un issue: magazinul acceptă o singură trimitere în așteptare.

**Testări închise și deschise (package flights).** După publicarea aplicației, Partner Center → aplicația → Package flights permite crearea de flight-uri pentru grupuri de utilizatori cunoscuți (adresele conturilor Microsoft ale testerilor). Numele flight-ului testării închise, așa cum apare în Partner Center (de exemplu `Tests fermés`), sau ID-ul lui se pune în variabila `MSSTORE_ALPHA_FLIGHT_ID`. Workflow-ul `Promote` trimite atunci pachetul unui build în flight-ul nivelului său (doar pachetul: flight-urile nu au fișă proprie). Testerii dintr-un grup primesc această versiune din magazin; ceilalți păstrează versiunea de producție. La crearea unui flight, Partner Center deschide o ciornă de trimitere pe care API-ul nu o poate înlocui: încărcați o dată în ea MSIX-ul unui build (artefactul `windows` al rulării sale `Pipeline`) și trimiteți-o; promovările următoare trec prin pipeline (până atunci, Promote deschide o issue cu linkul spre ciornă). Nu ștergeți această primă ciornă: flight-ul dispare odată cu ea. O ciornă lăsată de pipeline este înlocuită.

## Canale de lansare

Fiecare magazin are patru niveluri. `main` alimentează edge la fiecare push; workflow-ul `Promote` (`.github/workflows/promote.yml`) urcă un build în nivelurile următoare. Nu construiește nimic: fiecare nivel primește exact build-ul care a trecut prin cele anterioare.

| Nivel | Cum | GitHub (`github`) | Google Play (`play`) | Microsoft Store (`msstore`) | Snap Store (`snap`) | Aplicația web (`web`) |
| --- | --- | --- | --- | --- | --- | --- |
| edge | Fiecare push pe `main` | Pre-release `v<versiune>-<build>`, titlu terminat în `· edge` | Testare internă | — | `edge` | `/edge/` |
| alpha: testări închise | Tag `<store>/alpha/…` | Pre-release, titlu terminat în `· alpha` | Testare închisă (pista `alpha`) | Package flight `MSSTORE_ALPHA_FLIGHT_ID` | `beta` | `/alpha/` |
| preprod: testări deschise | Tag `<store>/preprod/…` | Pre-release, titlu terminat în `· preprod` | Testare deschisă (pista `beta`) | Producție pentru 50 % din clienți, cu fișa | `candidate` | `/preprod/` |
| prod | Tag `<store>/prod/…` | Cel mai recent release | Producție, cu fișa | Trimitere de producție, cu fișa | `stable` | Rădăcina site-ului |

- **Fără edge în Microsoft Store**: fiecare trimitere trece prin certificare (de la ore la zile) și doar una poate fi în așteptare, deci o trimitere la fiecare push ar fi de cele mai multe ori refuzată. Nici beta publică nu are magazinul: preprod este acolo o trimitere de producție oferită unei părți a clienților (lansare treptată, `MSSTORE_PREPROD_ROLLOUT` %, implicit 50), cu fișa; prod o finalizează pentru toți clienții când este același build, fără o nouă certificare.
- **Fișe**: Google Play și Microsoft Store au o singură fișă pentru toate canalele, deci textele și capturile unui build pleacă doar cu prod (în Microsoft Store deja cu preprod); canalele de test primesc noutățile lui.
- **Canalele Snap urmează în jos**: canalele Snap sunt independente, deci o promovare publică revizia și în fiecare canal inferior (până la `edge`) care conține un build mai vechi; un canal inferior cu un build mai nou îl păstrează. Altfel, cine urmărește `beta` ar rămâne pe un build mai vechi decât `stable`. Testerii Google Play primesc deja cea mai mare versiune din pistele la care au acces, iar aplicația web face la fel prin adresele ei.

Două moduri de a urca un build:

- **Cu un tag** pe commit-ul build-ului, câte unul pe magazin: `git tag play/alpha/v2.1.0-95 v2.1.0-95 && git push origin play/alpha/v2.1.0-95`.
- **Manual**: Actions → Promote → Run workflow, se alege build-ul (`latest` sau un tag de release precum `v2.1.0-95`), nivelul și magazinele. Workflow-ul creează apoi tagurile `<store>/<nivel>/<tag de release>`.

Unde este fiecare build: tagurile (`git tag -l '*/prod/*'` pentru producție, `git tag -l 'play/*'` pentru un magazin, cele mai noi la final), secțiunea „Channels” adăugată fiecărui release GitHub și Deployments ale depozitului (un mediu pentru fiecare magazin și nivel: `play-edge`, `play-alpha`, …, `snap-prod`). Pot urca doar build-urile al căror pipeline a publicat un release GitHub, în cel mult 90 de zile (cât sunt păstrate artefactele fișelor). Variabilă opțională: `PLAY_PRODUCTION_ROLLOUT` (de exemplu `0.2`) pentru o lansare treptată în producție pe Google Play. Aplicația web: `https://juadde.github.io/money_converter/` servește prod, `/preprod/` și `/alpha/` testările deschise și închise, `/edge/` cel mai nou build din `main`. Fiecare adresă servește cel mai nou build ajuns la nivelul ei sau la unul superior (taguri `web/<nivel>/…`; pentru revenire, se șterg tagurile mai noi) și build-ul edge până la prima promovare; toate primesc cursurile BCE ale zilei în fiecare zi lucrătoare.

**GitHub App de publicare** (etichetele promovărilor): GitHub refuză tokenului workflow-ului o etichetă pe un commit ale cărui workflow-uri diferă de cele din `main`, deci promovarea unui build mai vechi decât ultima modificare a unui workflow ar eșua. De aceea etichetele sunt create cu tokenul unei GitHub App proprii: Settings → Developer settings → GitHub Apps → New GitHub App (webhook dezactivat, instalabilă doar pe acest cont), Repository permissions **Contents** și **Workflows** pe „Read and write”; în Credentials → Key pairs, generați o cheie privată; instalați aplicația în acest depozit. Apoi variabila `RELEASE_APP_CLIENT_ID` (Client ID-ul aplicației) și secretul `RELEASE_APP_PRIVATE_KEY` (tot fișierul `.pem`). O etichetă trimisă de această aplicație nu relansează o promovare.

**AUR** (`aur`, doar prod): pachetul `money-converter-bin`, o rețetă care instalează tar.gz-ul Linux al release-ului ca pachetele de mai sus, este actualizat în AUR de workflow-ul `Promote` la fiecare lansare în producție; pipeline-ul îl construiește și îl instalează deja pe Arch Linux. Configurare, o singură dată: un cont pe aur.archlinux.org cu o cheie SSH publică dedicată, cheia privată în secretul `AUR_SSH_PRIVATE_KEY` și variabilele `AUR_USERNAME` și `AUR_EMAIL`, folosite pentru commiturile AUR și linia Maintainer. Prima trimitere creează pachetul.

**Chocolatey** (`choco`, doar prod): pachetul `money-converter` (`choco/`, `tool/choco_package.py`), al cărui script de instalare descarcă arhiva zip Windows a lansării și îi verifică SHA-256, este trimis în depozitul comunitar Chocolatey de workflow-ul `Promote` la fiecare lansare în producție (versiunea `<version>.<build>`, de exemplu 2.2.2.153); pipeline-ul îl instalează și îl dezinstalează deja pe Windows. Fiecare versiune trece prin moderarea depozitului comunitar înainte să ajungă la utilizatori (prima este verificată de o persoană, ceea ce poate dura zile). Configurare, o singură dată: un cont pe community.chocolatey.org, cheia sa API în secretul `CHOCOLATEY_API_KEY` și variabila `CHOCOLATEY_USERNAME` dacă contul nu este `juadde` (proprietarul pachetului).

**Confirmare înainte de producție** (recomandat): în Settings → Environments, pentru fiecare dintre `github-prod`, `play-prod`, `msstore-prod`, `snap-prod`, `aur-prod` și `choco-prod` (creați-le cu aceste nume dacă prima rulare nu a făcut-o încă; la fel și pentru cele de preprod):

- **Required reviewers**: adăugați-vă pe dumneavoastră, lăsând „Prevent self-review” nebifat. Jobul magazinului așteaptă atunci să apăsați „Review deployments” în rulare (GitHub trimite și un e-mail).
- **Deployment branches and tags**: „Selected branches and tags”, cu ramura `main` (pornire manuală) și tagurile magazinului și nivelului respectiv, de exemplu `play/prod/v*` (pornire prin tag). Fără producție din altă ramură.

## Semnarea codului Windows

[Code signing policy](CODE_SIGNING.md) (politica de semnare). Aplicația Windows (`moneyconverter.exe`, în arhiva zip a lansărilor GitHub și în MSIX) va fi semnată gratuit de SignPath Foundation, un program pentru software open source: **candidatură în curs**, aplicația nu este încă semnată. Până atunci, și fără setările de mai jos, este publicată nesemnată.

1. Candidați pe [signpath.org](https://signpath.org) cu acest depozit (licență GPL-3.0). Activați autentificarea în doi pași pe GitHub și pe SignPath.
2. După acceptare, în SignPath: proiectul `money_converter`, configurația de artefact `windows` copiată din `store/signpath/artifact-configuration.xml` (se semnează doar `moneyconverter.exe`, cu verificarea numelui produsului și a versiunii), politica de semnare `release-signing` cu aprobare manuală, legată de acest depozit GitHub ca sistem de build de încredere.
3. GitHub: secretul `SIGNPATH_API_TOKEN` (tokenul unui utilizator CI autorizat să trimită cereri), variabila `SIGNPATH_ORGANIZATION_ID`. Opțional: `SIGNPATH_PROJECT_SLUG`, `SIGNPATH_SIGNING_POLICY_SLUG`, `SIGNPATH_ARTIFACT_CONFIGURATION_SLUG` dacă numele diferă.
4. Fiecare cerere de semnare se aprobă manual în SignPath (jobul așteaptă până la 2 ore), deci se semnează doar aceste build-uri: o rulare manuală a `Pipeline` cu **sign-windows** sau fiecare push pe `main` dacă variabila `SIGNPATH_SIGN_EVERY_BUILD` este `true`. Promovați build-ul semnat: notele lansării arată dacă arhiva zip este semnată.

Once accepted: free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org).

## Licență

Copyright (C) 2026 Julien Addé

Acest program este software liber: îl puteți redistribui și/sau modifica în condițiile Licenței Publice Generale GNU publicate de Free Software Foundation, fie versiunea 3 a licenței, fie (la alegerea dumneavoastră) orice versiune ulterioară (`GPL-3.0-or-later`).

Acest program este distribuit în speranța că va fi util, dar FĂRĂ NICIO GARANȚIE, chiar și fără garanția implicită de VANDABILITATE sau de ADECVARE PENTRU UN ANUMIT SCOP. Pentru detalii, consultați fișierul [LICENSE](LICENSE). Doar textul în limba engleză al licenței are valoare juridică.
