[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | [Español](README.es.md) | **Italiano** | [Polski](README.pl.md) | [Română](README.ro.md) | [Lietuvių](README.lt.md)

# Money Converter

Convertitore di valute basato sui
[tassi di cambio di riferimento dell'euro della Banca centrale europea](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.it.html),
pubblicati come open data ogni giorno lavorativo verso le 16:00 (CET).

App Flutter: Android, iOS, macOS, web, Windows e Linux con un unico codice sorgente.

## Scaricare l'app

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [App web](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [Release GitHub](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows: vedere la [Code signing policy](CODE_SIGNING.md) (politica di firma).

## Funzionalità

- Conversione istantanea durante la digitazione, tra tutte le valute pubblicate dalla BCE (più l'euro).
- Valute a parità fissa con l'euro, che la BCE non pubblica: escudo capoverdiano (CVE), franchi CFA (XOF, XAF), franco delle Comore (KMF), franco CFP (XPF), marco convertibile bosniaco (BAM) e dobra (STN). I loro tassi derivano dalla parità ufficiale e dai tassi BCE del giorno (`lib/models/euro_pegs.dart`).
- Som kirghiso (KGS), che neanche la BCE pubblica e che non è legato all'euro: tasso ufficiale della Banca nazionale della Repubblica del Kirghizistan (`lib/models/nbkr.dart`).
- Inversione della coppia, ricerca di una valuta per codice o per nome.
- Valute recenti in cima all'elenco, importo convertito anche in ciascuna, e copia del risultato con un tocco.
- Importi con separatori delle migliaia (1.000 o 1 000) compresi; valute senza centesimi (JPY, KRW, franchi CFA…) mostrate senza decimali.
- Link a una conversione (`?from=EUR&to=JPY&amount=50`): l'app ne copia uno da condividere; l'app web si apre su di esso e tiene aggiornato il suo indirizzo.
- Tassi del giorno e grafico dei valori passati (1 settimana, 1 mese, 3 mesi); toccando il grafico si vede il valore di un giorno.
- Funziona offline con gli ultimi tassi salvati.
- Bandiere in SVG (pacchetto `country_flags`), visibili su tutte le piattaforme, Windows e Linux compresi.
- Inglese, francese, tedesco, spagnolo, italiano, polacco, rumeno e lituano: lingua del dispositivo per impostazione predefinita (inglese se non è tradotta), modificabile nell'app e memorizzata; tema chiaro e scuro.

Informativa sulla privacy (richiesta dagli store): `site/privacy.html`, pubblicata su https://juadde.github.io/money_converter/privacy.html.

## Da dove vengono i tassi

1. **BCE, direttamente**: `eurofxref-hist-90d.xml` (90 giorni, quindi i tassi del giorno e lo storico in una sola richiesta).
2. **Riserva**: `rates.json`, una copia JSON dello stesso file, rigenerata dal workflow `Scheduled` e servita da GitHub Pages accanto all'app web.
3. **Cache locale**: l'ultima risposta, riutilizzata per un'ora e poi come ultima risorsa se la rete non è disponibile.

Il server della BCE non invia l'intestazione CORS, quindi un browser non può leggerne l'XML. La versione web legge perciò direttamente `rates.json` (stessa origine).

**Som kirghiso**: il workflow `Scheduled` pubblica anche `nbkr.json` (stesso formato di `rates.json`), il valore dell'euro in som giorno per giorno secondo la NBKR: dal suo storico `dailyeng.xls` (ultimi 100 giorni) e dalla sua tabella del giorno `daily.xml` (il tasso più recente). Ogni tasso è datato al giorno da cui si applica. Ogni build, web compresa, aggiunge il KGS di `nbkr.json` a ogni giorno dei tassi che carica, con il tasso in vigore quel giorno (`tool/nbkr_to_json.py`, `withCurrenciesFrom`). Se `nbkr.json` non si scarica, il KGS viene dalla cache e i tassi della BCE si caricano comunque. L'app non contatta mai la NBKR.

L'URL di riserva si può cambiare in fase di build:

```sh
flutter run --dart-define=RATES_FALLBACK_URL=https://example.org/rates.json
```

## Sviluppo

Le cartelle `android/`, `ios/`, `macos/`, `web/`, `windows/` e `linux/` non sono versionate: uno script le genera con `flutter create` e applica le impostazioni necessarie all'app (permesso Internet, nome dell'app, icone).

```sh
bash tool/bootstrap_platforms.sh
flutter pub get
flutter test
flutter run
```

Per avviare la versione web in locale serve un `rates.json` accanto all'app, oppure un URL di riserva:

```sh
python3 tool/ecb_to_json.py --output web/rates.json
flutter run -d chrome
```

## Icona

L'icona (una banconota verde) è disegnata in SVG in `assets/icon/`. Dopo una modifica, rigenerare i PNG e poi le icone delle piattaforme:

```sh
rsvg-convert -w 1024 -h 1024 assets/icon/bill.svg -o assets/icon/icon.png
rsvg-convert -w 1024 -h 1024 assets/icon/bill_foreground.svg -o assets/icon/icon_foreground.png
dart run flutter_launcher_icons
```

## Organizzazione del codice

| Cartella | Contenuto |
| --- | --- |
| `lib/models` | Tassi di un giorno, istantanea, storico di una coppia, parità con l'euro |
| `lib/data` | Lettura dell'XML della BCE e del JSON, sorgenti HTTP, cache, repository con riserva, link a una conversione |
| `lib/state` | Provider Riverpod (tassi, coppia, importo, lingua e valute recenti memorizzati) |
| `lib/ui` | Schermata principale, selettore di valuta, grafico, bandiere |
| `lib/l10n` | Testi nelle 8 lingue |
| `screenshots` | Generazione degli screenshot per gli store |
| `fastlane/metadata/android` | Scheda di Google Play nelle 8 lingue |
| `site` | Pagina dell'informativa sulla privacy |
| `tool` | Generazione delle piattaforme, XML della BCE in JSON, grafiche e controlli degli store |
| `assets/icon` | Icona dell'app (sorgenti SVG e PNG da 1024 px) |

## Integrazione e distribuzione continue

- **Pipeline** (`.github/workflows/ci.yml`), a ogni PR, a ogni push su `main` e a mano dalla scheda Actions (scegliendo cosa pubblicare). In parallelo: controlli (analisi, test con la loro copertura nel riepilogo dell'esecuzione, test unitari degli script di `tool/`, scheda dello store, pacchetti Dart e GitHub Actions aggiornati), analisi delle vulnerabilità e ogni build una sola volta: APK e App Bundle Android, zip e MSIX Windows, tar.gz, snap e pacchetti .deb, .rpm e Arch Linux, zip macOS, `.ipa` iOS non firmato, app web, screenshot degli store. Poi, tranne che nelle pull request e solo se tutto è passato: la pre-release GitHub `v<versione>-<build>`, l'app web in `/edge/` su GitHub Pages e il livello edge di ogni store una volta attivato (test interni di Google Play, `edge` dello Snap Store). Un solo numero di build per tutte le piattaforme: il numero di esecuzione di questo workflow.
- **Promote** (`.github/workflows/promote.yml`): porta una di queste build in test chiuso, test aperto o produzione, store per store, e la contrassegna con un tag (vedi «Canali di rilascio»).
- **Scheduled** (`.github/workflows/scheduled.yml`): ogni giorno lavorativo dopo la pubblicazione della BCE, il sito viene ridistribuito con un `rates.json` aggiornato, senza compilare nulla: le app web provengono dalle release GitHub.
- **Security** (`.github/workflows/security.yml`): analisi delle vulnerabilità ogni lunedì e a mano; la pipeline la esegue anche a ogni PR e push.
- Parti condivise: `.github/actions/` (installazione di Flutter, chiave di caricamento Android, issue degli store) e il workflow riutilizzabile `reusable-pages.yml` (il sito GitHub Pages).
- Un caricamento su uno store che richiede un intervento (invio al Microsoft Store ancora in sospeso, modifiche Google Play da inviare in revisione) non fa fallire l'esecuzione: apre una issue GitHub con l'etichetta `store:<store>`, che invia un'e-mail al proprietario del repository, e la pubblicazione successiva su quello store la chiude.

### Impostazioni una tantum su GitHub

- **Pages**: Settings → Pages → Source: «GitHub Actions». Su un repository privato, Pages richiede un piano a pagamento; altrimenti il repository deve essere pubblico. Per far salire l'app web con un tag, consentire anche i tag `web/*/v*` in Settings → Environments → `github-pages` → Deployment branches and tags.
- **Android**: l'APK delle release GitHub è firmato con la chiave di caricamento, quindi non può aggiornare una versione installata da Google Play (disinstallarla prima). Le build del Play Store sono firmate con la chiave di caricamento (vedi sotto).
- **macOS e iOS**: le release GitHub contengono un'app macOS (firmata ad hoc ma non notarizzata: macOS chiede una conferma la prima volta) e un `.ipa` iOS non firmato, installabile solo con uno strumento di sideloading che lo firmi con il proprio account Apple. App Store, TestFlight o un'app macOS notarizzata richiederebbero un account Apple Developer e i relativi certificati come secret.

## Sicurezza e SBOM

Per segnalare una vulnerabilità, vedi [SECURITY.md](SECURITY.md) (segnalazione privata su GitHub, nessuna issue pubblica).

- **SBOM**: ogni build ha la sua distinta base del software in formato SPDX, prodotta con [Syft](https://github.com/anchore/syft) (pacchetti Dart e Flutter da `pubspec.lock` e componenti trovati nella build). Le release GitHub ne hanno una per file (`<file>.spdx.json`); l'app web pubblica la sua su [sbom.spdx.json](https://juadde.github.io/money_converter/sbom.spdx.json); le build per gli store la conservano come artefatto dell'esecuzione.
- **Attestazioni**: i file delle release hanno un'attestazione di provenienza della build e una della SBOM, firmate con Sigstore. Per verificare un file: `gh attestation verify money-converter-android.apk -R juadde/money_converter`.
- **Analisi delle vulnerabilità**: il job `Security` della pipeline analizza la SBOM con [Grype](https://github.com/anchore/grype). Una pull request fallisce in caso di vulnerabilità alta o critica con una correzione disponibile. Su `main` e ogni lunedì, tutti i risultati vanno nella scheda Security (Code scanning) e le dipendenze nel grafo delle dipendenze.
- **Dependabot** (`.github/dependabot.yml`): ogni lunedì, una pull request per i pacchetti Dart e una per le GitHub Actions; gli aggiornamenti di sicurezza subito.

Impostazione una tantum: Settings → Code security → attivare «Private vulnerability reporting», «Dependabot alerts» e «Dependabot security updates».

## Play Store

La pipeline crea un Android App Bundle (`.aab`) firmato con la chiave di caricamento e lo carica con le sue novità nei test interni di Google Play con [fastlane](https://docs.fastlane.tools/actions/upload_to_play_store/). Il workflow `Promote` porta poi la stessa build in test chiuso, test aperto e produzione, quest'ultima con l'intera scheda: testi, icona, grafica in primo piano e screenshot (vedi «Canali di rilascio»). Il `versionCode` è il numero di esecuzione del workflow, quindi aumenta a ogni caricamento. L'ID dell'app è `com.juadde.moneyconverter`; non può più cambiare una volta che l'app esiste su Google Play.

| Attivazione | Cosa succede |
| --- | --- |
| Push su `main` | Niente finché la variabile `PLAY_STORE_ENABLED` non vale `true`; poi caricamento nei test interni (edge), senza la scheda |
| Avvio manuale (scheda Actions) | Build e caricamento nei test interni; senza account di servizio, il bundle è disponibile solo come artefatto dell'esecuzione |
| Workflow `Promote` | Test chiuso, test aperto, produzione (vedi «Canali di rilascio») |
| Pull request | Build firmata con una chiave usa e getta, non viene caricato nulla |

Se Google Play non accetta di inviare automaticamente le modifiche in revisione (app soggetta a revisione, pubblicazione gestita, modifiche in sospeso in Play Console), la versione viene caricata senza essere inviata in revisione e una issue chiede di selezionare «Invia per la revisione» in Play Console (`tool/play_publish.sh`, `tool/play_release.py`).

### Scheda del Play Store

L'intera scheda è nel repository e viene pubblicata a ogni messa in produzione, per le 8 lingue (`fastlane/metadata/android/<lingua>/`):

| File | Contenuto | Limite |
| --- | --- | --- |
| `title.txt` | Nome dell'app | 30 caratteri |
| `short_description.txt` | Descrizione breve | 80 caratteri |
| `full_description.txt` | Descrizione completa | 4000 caratteri |
| `changelogs/default.txt` | Novità della versione («What's new») | 500 caratteri |
| `images/icon.png`, `images/featureGraphic.png` | Icona da 512 px e grafica in primo piano 1024 × 500 (`tool/store_graphics.py`) | |
| `images/phoneScreenshots/` | 4 screenshot 1080 × 1920, **generati** a ogni pubblicazione da `screenshots/screenshots_test.dart` con i tassi BCE del giorno | |

`tool/check_store_metadata.py` controlla i limiti (eseguito dalla CI). Per vedere gli screenshot in locale:

```sh
python3 tool/ecb_to_json.py --output screenshots/rates.json
flutter test --update-goldens screenshots/
```

### Configurazione (una sola volta)

1. **Chiave di caricamento.** Sul tuo computer (con Java installato):

   ```sh
   keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
     -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 upload-keystore.jks   # macOS: base64 -i upload-keystore.jks
   ```

   Conserva il file `.jks` e le relative password in un luogo sicuro, fuori dal repository. Evita le barre rovesciate nelle password.

2. **Secret di GitHub** (Settings → Secrets and variables → Actions → Secrets):
   `ANDROID_KEYSTORE_BASE64` (output di `base64`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` (facoltativo se coincide con la password del keystore). Variabile (non secret): `ANDROID_KEY_ALIAS` (`upload`); non è sensibile e, come secret, GitHub nasconderebbe quella parola ovunque nei log.

3. **App in Play Console**: creare l'app, compilare la scheda e i questionari (contenuti, privacy…), poi attivare la firma delle app di Google Play.

4. **Primo caricamento a mano** (richiesto da Google): avviare il workflow `Pipeline` dalla scheda Actions, scaricare l'artefatto `android` (`money-converter-android.aab`) e caricarlo in Play Console sul canale «Test interno».

5. **Account di servizio** per i caricamenti automatici: in Google Cloud, creare un account di servizio e una chiave JSON, attivare l'API Google Play Android Developer, poi invitare l'indirizzo dell'account di servizio in Play Console (Utenti e autorizzazioni) con il permesso di pubblicare sui canali di test e in produzione. Inserire il contenuto del JSON nel secret `PLAY_SERVICE_ACCOUNT_JSON`.

6. **Attivare i caricamenti automatici** (Settings → Secrets and variables → Actions → Variables):
   - `PLAY_STORE_ENABLED` = `true`
   - `PLAY_RELEASE_STATUS` (facoltativo): `completed` per impostazione predefinita; usare `draft` finché l'app non è mai stata pubblicata, altrimenti Google rifiuta il caricamento.

### Da sapere

- Su un account sviluppatore personale creato dopo il 13 novembre 2023, Google richiede un test chiuso con almeno 12 tester iscritti per 14 giorni consecutivi prima di aprire la produzione. I test interni non contano: porta le build al livello `alpha` (canale di test chiuso) per questo test chiuso.
- **«Firmato con la chiave sbagliata» in Play Console**: confrontare le impronte del tuo keystore, mostrate sul tuo computer da `keytool -list -v -keystore upload-keystore.jks -alias upload` (i log delle esecuzioni sono pubblici e non le mostrano mai), con Play Console → Test e release → Integrità dell'app → Certificato della chiave di caricamento. Caricare solo gli artefatti `android`: i `android-dry-run` provengono dalle pull request e sono firmati con una chiave usa e getta. Se la chiave registrata presso Google non è la tua, richiedi lì il ripristino della chiave di caricamento con il certificato esportato da `keytool -export -rfc -keystore upload-keystore.jks -alias upload -file upload_certificate.pem`.

## Windows e Linux

Il workflow `Pipeline` crea, a ogni push su `main` (o a mano dalla scheda Actions):

- **Linux**: uno snap (`money-converter`, base `core24`, estensione GNOME), più pacchetti `.deb`, `.rpm` e Arch Linux (`.pkg.tar.zst`) creati con [nFPM](https://nfpm.goreleaser.com/) da `linux/packaging/` e allegati a ogni release GitHub (l'app in `/usr/lib/money-converter`, un comando `money-converter` e una voce di menu; il `.deb` viene installato e verificato nella pipeline);
- **Windows**: un pacchetto MSIX per il Microsoft Store.

Entrambi i pacchetti sono sempre disponibili come artefatti dell'esecuzione. La pubblicazione segue la stessa logica del Play Store:

| Attivazione | Snap Store | Microsoft Store |
| --- | --- | --- |
| Push su `main` | Se la variabile `SNAP_STORE_ENABLED` vale `true`: canale `edge` | Mai: nessun edge sul Microsoft Store (vedi «Canali di rilascio») |
| Avvio manuale (scheda Actions) | Se le credenziali sono impostate: canale `edge` | Mai |
| Workflow `Promote` | `beta`, `candidate`, `stable` | Package flight, rilascio graduale, produzione |
| Pull request | Mai (solo build) | Mai (solo build) |

### Snap Store (una sola volta)

1. Creare un account su [snapcraft.io](https://snapcraft.io) e registrare il nome: `snapcraft register money-converter`. Se il nome è occupato, sceglierne un altro e cambiarlo in `snap/snapcraft.yaml` (campo `name`, nome dell'app e nome del file `.desktop` in `snap/gui/`).
2. Generare le credenziali per la CI:

   ```sh
   snapcraft export-login --snaps=money-converter --acls=package_access,package_push,package_update,package_release -
   ```

3. Inserire l'output nel secret `SNAPCRAFT_STORE_CREDENTIALS`.
4. Attivare la pubblicazione automatica: variabile `SNAP_STORE_ENABLED` = `true`.
5. La pipeline pubblica solo su `edge`; `beta`, `candidate` e `stable` passano dal workflow `Promote` (vedi «Canali di rilascio»).
6. Scheda: la pipeline inserisce in ogni snap i testi in inglese (riepilogo e descrizione della scheda Google Play), l'icona, la licenza e i link (`tool/snap_metadata.py`), e lo store li applica quando una revisione viene pubblicata su `stable`: verificare che «Update metadata on release» sia attivo nella pagina della scheda dello snap. Lo Snap Store non ha API per gli screenshot: quando cambiano, caricare a mano quelli dell'artefatto `snap-listing-…` (screenshot e banner 1920 × 640 `store/snap/banner.png`).

### Microsoft Store (una sola volta)

1. Avere un account sviluppatore in [Partner Center](https://partner.microsoft.com/dashboard) e riservarvi il nome dell'app.
2. Nella pagina dell'app, «Identità del prodotto», copiare nelle **variabili** di GitHub:
   - `MSSTORE_IDENTITY_NAME` (Package/Identity/Name)
   - `MSSTORE_PUBLISHER` (Package/Identity/Publisher, nella forma `CN=…`)
   - `MSSTORE_PUBLISHER_DISPLAY_NAME` (Package/Properties/PublisherDisplayName)
   - `MSSTORE_PRODUCT_ID` (Store ID, 12 caratteri)
3. Fare il **primo invio a mano** (richiesto da Microsoft): avviare il workflow `Pipeline`, scaricare l'artefatto `windows` (`money-converter-windows-x64.msix`) e caricarlo in un invio di Partner Center, con la scheda, gli screenshot e la classificazione per età. L'artefatto `windows-store-listing-…` della stessa esecuzione contiene l'intera scheda per le 8 lingue (testi, screenshot desktop 1920 × 1080, loghi): estrarlo e importare la cartella `msstore-listing` in Schede dello Store → Importa scheda. È generato da `tool/msstore_listing.py` a partire dai testi di Google Play e da `store/windows/listing_template.csv` (il modello esportato da Partner Center).
4. Associare una directory Microsoft Entra ID (Azure AD) all'account Partner Center, crearvi un'applicazione con il ruolo «Manager» e poi inserire nei **secret** di GitHub: `PARTNER_CENTER_TENANT_ID`, `PARTNER_CENTER_CLIENT_ID`, `PARTNER_CENTER_CLIENT_SECRET`.

La produzione passa dal workflow `Promote` (livello `prod`): un nuovo invio (versione `2.0.<build>.0`) con l'intera scheda delle 8 lingue: testi, novità, funzionalità, termini di ricerca, screenshot e loghi di quella build (`tool/msstore_submit.py`, API di invio del Microsoft Store). Se un invio è ancora in sospeso (in certificazione, in pubblicazione o bozza aperta in Partner Center), non viene inviato nulla e viene aperta una issue: lo Store accetta un solo invio in sospeso.

**Test chiusi e aperti (package flight).** Una volta pubblicata l'app, Partner Center → l'app → Package flight permette di crearne per gruppi di utenti noti (indirizzi dell'account Microsoft dei tester). Inserire il nome del flight del test chiuso come appare in Partner Center (ad esempio `Tests fermés`), o il suo ID, nella variabile `MSSTORE_ALPHA_FLIGHT_ID`. Il workflow `Promote` invia allora il pacchetto di una build al flight del suo livello (solo il pacchetto: i flight non hanno una scheda). I tester di un gruppo ricevono quella versione dallo Store; gli altri mantengono quella di produzione. Alla creazione di un flight, Partner Center apre una bozza di invio che l'API non può sostituire: caricatevi una volta l'MSIX di una build (artefatto `windows` della sua esecuzione `Pipeline`) e inviatela; le promozioni successive passano dalla pipeline (fino ad allora Promote apre una issue con il link alla bozza). Non eliminate questa prima bozza: il flight se ne va con lei. Una bozza lasciata dalla pipeline stessa viene sostituita.

## Canali di rilascio

Ogni store ha quattro livelli. `main` alimenta edge a ogni push; il workflow `Promote` (`.github/workflows/promote.yml`) fa salire una build ai livelli successivi. Non compila nulla: ogni livello riceve la stessa build passata dai precedenti.

| Livello | Come | GitHub (`github`) | Google Play (`play`) | Microsoft Store (`msstore`) | Snap Store (`snap`) | App web (`web`) |
| --- | --- | --- | --- | --- | --- | --- |
| edge | Ogni push su `main` | Pre-release `v<versione>-<build>`, titolo che termina con `· edge` | Test interni | — | `edge` | `/edge/` |
| alpha: test chiusi | Tag `<store>/alpha/…` | Pre-release, titolo che termina con `· alpha` | Test chiuso (canale `alpha`) | Package flight `MSSTORE_ALPHA_FLIGHT_ID` | `beta` | `/alpha/` |
| preprod: test aperti | Tag `<store>/preprod/…` | Pre-release, titolo che termina con `· preprod` | Test aperto (canale `beta`) | Produzione per il 50 % dei clienti, con la scheda | `candidate` | `/preprod/` |
| prod | Tag `<store>/prod/…` | Ultima release | Produzione, con la scheda | Invio di produzione, con la scheda | `stable` | Radice del sito |

- **Nessun edge sul Microsoft Store**: ogni invio passa dalla certificazione (da ore a giorni) e può essercene uno solo in sospeso, quindi un invio a ogni push verrebbe quasi sempre rifiutato. Lo Store non ha nemmeno una beta pubblica: preprod è lì un invio di produzione offerto a una parte dei clienti (rilascio graduale, `MSSTORE_PREPROD_ROLLOUT` %, 50 per impostazione predefinita), con la scheda; prod lo finalizza per tutti i clienti quando è la stessa build, senza nuova certificazione.
- **Schede**: Google Play e il Microsoft Store hanno una sola scheda per tutti i canali, quindi i testi e gli screenshot di una build partono solo con prod (già con preprod sul Microsoft Store); i canali di test ricevono le sue novità.
- **I canali Snap seguono verso il basso**: i canali Snap sono indipendenti, quindi una promozione pubblica la revisione anche in ogni canale inferiore (fino a `edge`) che contiene una build più vecchia; un canale inferiore con una build più recente la mantiene. Senza questo, chi segue `beta` resterebbe su una build più vecchia di `stable`. I tester di Google Play ricevono già la versione più alta dei canali a cui hanno accesso, e l'app web fa lo stesso con i suoi indirizzi.

Due modi per far salire una build:

- **Con un tag** sul commit della build, uno per store: `git tag play/alpha/v2.1.0-95 v2.1.0-95 && git push origin play/alpha/v2.1.0-95`.
- **A mano**: Actions → Promote → Run workflow, scegliere la build (`latest` o un tag di release come `v2.1.0-95`), il livello e gli store. Il workflow crea allora i tag `<store>/<livello>/<tag di release>`.

Dove si trova ogni build: i tag (`git tag -l '*/prod/*'` per la produzione, `git tag -l 'play/*'` per uno store, i più recenti per ultimi), la sezione «Channels» aggiunta a ogni release GitHub e i Deployments del repository (un ambiente per store e livello: `play-edge`, `play-alpha`, …, `snap-prod`). Possono salire solo le build la cui pipeline ha pubblicato una release GitHub, entro 90 giorni (la durata di conservazione degli artefatti delle schede). Variabile facoltativa: `PLAY_PRODUCTION_ROLLOUT` (ad esempio `0.2`) per un rilascio graduale in produzione su Google Play. App web: `https://juadde.github.io/money_converter/` serve prod, `/preprod/` e `/alpha/` i test aperti e chiusi, `/edge/` la build più recente di `main`. Ogni indirizzo serve la build più recente arrivata al suo livello o a uno superiore (tag `web/<livello>/…`; per tornare indietro, eliminare i tag più recenti), e la build edge fino a una prima promozione; tutti ricevono i tassi BCE del giorno ogni giorno lavorativo.

**GitHub App di pubblicazione** (tag delle promozioni): GitHub rifiuta al token del workflow un tag su un commit i cui workflow differiscono da quelli di `main`, quindi promuovere una build più vecchia dell'ultima modifica a un workflow fallirebbe. I tag vengono quindi creati con il token di una GitHub App propria: Settings → Developer settings → GitHub Apps → New GitHub App (webhook disattivato, installabile solo su questo account), Repository permissions **Contents** e **Workflows** su «Read and write»; in Credentials → Key pairs, generare una chiave privata; installare l'app su questo repository. Poi la variabile `RELEASE_APP_CLIENT_ID` (il Client ID dell'app) e il secret `RELEASE_APP_PRIVATE_KEY` (l'intero file `.pem`). Un tag inviato da quell'app non avvia di nuovo una promozione.

**AUR** (`aur`, solo prod): il pacchetto `money-converter-bin`, una ricetta che installa il tar.gz Linux della release come i pacchetti sopra, viene aggiornato sull'AUR dal workflow `Promote` a ogni rilascio in produzione; la pipeline lo costruisce e lo installa già su Arch Linux. Configurazione, una volta: un account su aur.archlinux.org con una chiave SSH pubblica dedicata, la chiave privata nel secret `AUR_SSH_PRIVATE_KEY` e le variabili `AUR_USERNAME` e `AUR_EMAIL`, usate per i commit AUR e la riga Maintainer. Il primo invio crea il pacchetto.

**Chocolatey** (`choco`, solo prod): il pacchetto `money-converter` (`choco/`, `tool/choco_package.py`), il cui script di installazione scarica lo zip Windows della release e ne verifica lo SHA-256, viene inviato al repository comunitario di Chocolatey dal workflow `Promote` a ogni release di produzione (versione `<version>.<build>`, per esempio 2.2.2.153); la pipeline lo installa e lo disinstalla già su Windows. Ogni versione passa dalla moderazione del repository comunitario prima di arrivare agli utenti (la prima viene rivista da una persona, il che può richiedere giorni). Configurazione, una volta: un account su community.chocolatey.org, la sua chiave API nel secret `CHOCOLATEY_API_KEY` e la variabile `CHOCOLATEY_USERNAME` se l'account non è `juadde` (proprietario del pacchetto).

**Conferma prima della produzione** (consigliato): in Settings → Environments, per ciascuno di `github-prod`, `play-prod`, `msstore-prod`, `snap-prod`, `aur-prod` e `choco-prod` (crearli con questi nomi se la prima esecuzione non l'ha ancora fatto; vale anche per quelli di preprod):

- **Required reviewers**: aggiungete voi stessi, lasciando «Prevent self-review» non selezionato. Il job dello store attende allora che facciate clic su «Review deployments» nell'esecuzione (GitHub invia anche un'e-mail).
- **Deployment branches and tags**: «Selected branches and tags», con il branch `main` (avvio a mano) e i tag di quello store e di quel livello, ad esempio `play/prod/v*` (avvio tramite tag). Niente produzione da un altro branch.

## Firma del codice Windows

[Code signing policy](CODE_SIGNING.md) (politica di firma). L'app Windows (`moneyconverter.exe`, nello zip delle release GitHub e nell'MSIX) sarà firmata gratuitamente dalla SignPath Foundation, un programma per il software open source: **candidatura in corso**, l'app non è ancora firmata. Fino ad allora, e senza le impostazioni seguenti, viene pubblicata senza firma.

1. Candidarsi su [signpath.org](https://signpath.org) con questo repository (licenza GPL-3.0). Attivare l'autenticazione a due fattori su GitHub e su SignPath.
2. Una volta accettati, in SignPath: progetto `money_converter`, configurazione dell'artefatto `windows` copiata da `store/signpath/artifact-configuration.xml` (viene firmato solo `moneyconverter.exe`, con verifica del nome prodotto e della versione), politica di firma `release-signing` con approvazione manuale, collegata a questo repository GitHub come sistema di build attendibile.
3. GitHub: secret `SIGNPATH_API_TOKEN` (token di un utente CI autorizzato a inviare richieste), variabile `SIGNPATH_ORGANIZATION_ID`. Facoltativo: `SIGNPATH_PROJECT_SLUG`, `SIGNPATH_SIGNING_POLICY_SLUG`, `SIGNPATH_ARTIFACT_CONFIGURATION_SLUG` se i nomi sono diversi.
4. Ogni richiesta di firma si approva a mano in SignPath (il job attende fino a 2 ore), quindi vengono firmate solo queste build: un'esecuzione manuale di `Pipeline` con **sign-windows**, oppure ogni push su `main` se la variabile `SIGNPATH_SIGN_EVERY_BUILD` vale `true`. Promuovere la build firmata: le note della release indicano se lo zip è firmato.

Once accepted: free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org).

## Licenza

Copyright (C) 2026 Julien Addé

Questo programma è software libero: è possibile ridistribuirlo e/o modificarlo secondo i termini della GNU General Public License pubblicata dalla Free Software Foundation, nella versione 3 della licenza o (a propria scelta) in qualsiasi versione successiva (`GPL-3.0-or-later`).

Questo programma è distribuito nella speranza che sia utile, ma SENZA ALCUNA GARANZIA, nemmeno la garanzia implicita di COMMERCIABILITÀ o IDONEITÀ PER UN PARTICOLARE SCOPO. Vedere il file [LICENSE](LICENSE) per maggiori dettagli. Fa fede solo il testo inglese della licenza.
