[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | [Español](README.es.md) | [Italiano](README.it.md) | **Polski** | [Română](README.ro.md) | [Lietuvių](README.lt.md)

# Money Converter

Przelicznik walut oparty na
[referencyjnych kursach walut euro Europejskiego Banku Centralnego](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.pl.html),
publikowanych jako otwarte dane w każdy dzień roboczy około 16:00 CET.

Aplikacja Flutter: Android, iOS, macOS, web, Windows i Linux z jednego kodu źródłowego.

## Pobierz aplikację

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [Aplikacja webowa](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [Wydania GitHub](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows: zobacz [Code signing policy](CODE_SIGNING.md) (zasady podpisywania).

## Funkcje

- Przeliczanie na bieżąco podczas wpisywania, między wszystkimi walutami publikowanymi przez EBC (plus euro).
- Waluty o stałym kursie do euro, których EBC nie publikuje: escudo Zielonego Przylądka (CVE), franki CFA (XOF, XAF), frank Komorów (KMF), frank CFP (XPF), marka zamienna Bośni i Hercegowiny (BAM) i dobra (STN). Ich kursy wynikają z oficjalnego parytetu i kursów EBC z danego dnia (`lib/models/euro_pegs.dart`).
- Som kirgiski (KGS), którego EBC również nie publikuje i który nie jest powiązany z euro: oficjalny kurs Narodowego Banku Republiki Kirgiskiej (`lib/models/nbkr.dart`).
- Zamiana pary, wyszukiwanie waluty po kodzie lub nazwie.
- Ostatnio używane waluty na początku listy, kwota przeliczona także na każdą z nich, kopiowanie wyniku jednym dotknięciem.
- Kwoty z separatorami tysięcy (1 000 lub 1.000) są rozumiane; waluty bez groszy (JPY, KRW, franki CFA…) pokazywane bez miejsc po przecinku.
- Linki do przeliczenia (`?from=EUR&to=JPY&amount=50`): aplikacja kopiuje link do udostępnienia; aplikacja web otwiera się na nim i aktualizuje swój adres.
- Kursy z danego dnia i wykres wcześniejszych wartości (1 tydzień, 1 miesiąc, 3 miesiące); dotknięcie wykresu pokazuje wartość z danego dnia.
- Działa offline z ostatnio zapisanymi kursami.
- Flagi w SVG (pakiet `country_flags`), widoczne na wszystkich platformach, także w Windows i Linuksie.
- Angielski, francuski, niemiecki, hiszpański, włoski, polski, rumuński i litewski: domyślnie język urządzenia (angielski, jeśli nie ma tłumaczenia), zmienialny w aplikacji i zapamiętywany; jasny i ciemny motyw.

Polityka prywatności (wymagana przez sklepy): `site/privacy.html`, opublikowana pod adresem https://juadde.github.io/money_converter/privacy.html.

## Skąd pochodzą kursy

1. **Bezpośrednio z EBC**: `eurofxref-hist-90d.xml` (90 dni, czyli bieżące kursy i historia w jednym zapytaniu).
2. **Kopia zapasowa**: `rates.json`, kopia tego samego pliku w formacie JSON, odtwarzana przez workflow `Scheduled` i udostępniana przez GitHub Pages obok aplikacji web.
3. **Lokalna pamięć podręczna**: ostatnia odpowiedź, używana ponownie przez godzinę, a potem w ostateczności, gdy brak sieci.

Serwer EBC nie wysyła nagłówka CORS, więc przeglądarka nie może odczytać jego XML. Wersja web czyta więc bezpośrednio `rates.json` (to samo źródło).

**Som kirgiski**: workflow `Scheduled` publikuje też `nbkr.json` (ten sam format co `rates.json`), wartość euro w somach dzień po dniu według NBKR: z jego historii `dailyeng.xls` (ostatnie 100 dni) i bieżącej tabeli `daily.xml` (najnowszy kurs). Każdy kurs ma datę dnia, od którego obowiązuje. Każdy build, także webowy, dodaje KGS z `nbkr.json` do każdego dnia wczytanych kursów, z kursem obowiązującym tego dnia (`tool/nbkr_to_json.py`, `withCurrenciesFrom`). Jeśli nie da się pobrać `nbkr.json`, KGS pochodzi z pamięci podręcznej, a kursy EBC i tak się wczytują. Sama aplikacja nigdy nie łączy się z NBKR.

Zapasowy adres URL można zmienić przy kompilacji:

```sh
flutter run --dart-define=RATES_FALLBACK_URL=https://example.org/rates.json
```

## Rozwój

Foldery `android/`, `ios/`, `macos/`, `web/`, `windows/` i `linux/` nie są wersjonowane: skrypt tworzy je za pomocą `flutter create` i stosuje ustawienia potrzebne aplikacji (uprawnienie do Internetu, nazwa aplikacji, ikony).

```sh
bash tool/bootstrap_platforms.sh
flutter pub get
flutter test
flutter run
```

Aby uruchomić wersję web lokalnie, potrzebny jest plik `rates.json` obok aplikacji albo zapasowy adres URL:

```sh
python3 tool/ecb_to_json.py --output web/rates.json
flutter run -d chrome
```

## Ikona

Ikona (zielony banknot) jest narysowana w SVG w `assets/icon/`. Po zmianie należy ponownie wygenerować pliki PNG, a potem ikony platform:

```sh
rsvg-convert -w 1024 -h 1024 assets/icon/bill.svg -o assets/icon/icon.png
rsvg-convert -w 1024 -h 1024 assets/icon/bill_foreground.svg -o assets/icon/icon_foreground.png
dart run flutter_launcher_icons
```

## Struktura kodu

| Folder | Zawartość |
| --- | --- |
| `lib/models` | Kursy z jednego dnia, migawka, historia pary, parytety z euro |
| `lib/data` | Odczyt XML EBC i JSON, źródła HTTP, pamięć podręczna, repozytorium z kopią zapasową, linki do przeliczenia |
| `lib/state` | Providery Riverpod (kursy, zapamiętana para, kwota, język i ostatnio używane waluty) |
| `lib/ui` | Ekran główny, wybór waluty, wykres, flagi |
| `lib/l10n` | Teksty w 8 językach |
| `screenshots` | Generowanie zrzutów ekranu do sklepów |
| `fastlane/metadata/android` | Strona w Google Play w 8 językach |
| `site` | Strona polityki prywatności |
| `tool` | Generowanie platform, XML EBC do JSON, grafiki i kontrole sklepów |
| `assets/icon` | Ikona aplikacji (źródła SVG i PNG 1024 px) |

## Ciągła integracja i wdrażanie

- **Pipeline** (`.github/workflows/ci.yml`), przy każdym PR, każdym pushu na `main` i ręcznie z karty Actions (z wyborem, co opublikować). Równolegle: sprawdzenia (analiza, testy z ich pokryciem w podsumowaniu uruchomienia, testy jednostkowe skryptów z `tool/`, strona w sklepie, aktualność pakietów Dart i GitHub Actions), skanowanie podatności i każda kompilacja dokładnie raz: APK i App Bundle dla Androida, zip i MSIX dla Windows, tar.gz, snap oraz pakiety .deb, .rpm i Arch Linux, zip dla macOS, niepodpisany `.ipa` dla iOS, aplikacja web, zrzuty ekranu do sklepów. Następnie, poza pull requestami i tylko jeśli wszystko przeszło: pre-release GitHub `v<wersja>-<build>`, aplikacja web pod `/edge/` na GitHub Pages i poziom edge każdego sklepu po włączeniu (testy wewnętrzne Google Play, `edge` w Snap Store). Jeden numer kompilacji dla wszystkich platform: numer uruchomienia tego workflow.
- **Promote** (`.github/workflows/promote.yml`): przenosi jedną z tych kompilacji do testów zamkniętych, testów otwartych lub produkcji, sklep po sklepie, i oznacza ją tagiem (zob. „Kanały wydań”).
- **Scheduled** (`.github/workflows/scheduled.yml`): w każdy dzień roboczy po publikacji EBC strona jest ponownie wdrażana z aktualnym `rates.json`, bez kompilowania: aplikacje web pochodzą z wydań GitHub.
- **Security** (`.github/workflows/security.yml`): skanowanie podatności w każdy poniedziałek i ręcznie; pipeline uruchamia je też przy każdym PR i pushu.
- Wspólne elementy: `.github/actions/` (instalacja Fluttera, klucz przesyłania Androida, zgłoszenia sklepów) oraz workflow wielokrotnego użytku `reusable-pages.yml` (strona GitHub Pages).
- Przesłanie do sklepu, które wymaga działania (zgłoszenie w Microsoft Store wciąż oczekuje, zmiany w Google Play do wysłania do weryfikacji), nie kończy uruchomienia błędem: otwiera zgłoszenie GitHub (issue) z etykietą `store:<sklep>`, co wysyła e-mail do właściciela repozytorium, a następna publikacja w tym sklepie je zamyka.

### Jednorazowe ustawienia w GitHubie

- **Pages**: Settings → Pages → Source: „GitHub Actions”. W prywatnym repozytorium Pages wymaga płatnego planu; w przeciwnym razie repozytorium musi być publiczne. Aby przenosić aplikację web tagiem, zezwolić też na tagi `web/*/v*` w Settings → Environments → `github-pages` → Deployment branches and tags.
- **Android**: APK z wydań GitHub jest podpisany kluczem przesyłania, więc nie może zaktualizować wersji zainstalowanej z Google Play (najpierw ją odinstaluj). Buildy dla Play Store są podpisywane kluczem przesyłania (zob. niżej).
- **macOS i iOS**: wydania GitHub zawierają aplikację macOS (podpisaną ad hoc, ale bez notaryzacji: przy pierwszym uruchomieniu macOS prosi o potwierdzenie) oraz niepodpisany plik `.ipa` dla iOS, który można zainstalować tylko narzędziem do sideloadingu podpisującym go własnym kontem Apple. App Store, TestFlight lub aplikacja macOS z notaryzacją wymagałyby konta Apple Developer i jego certyfikatów jako sekretów.

## Bezpieczeństwo i SBOM

Aby zgłosić podatność, zob. [SECURITY.md](SECURITY.md) (prywatne zgłoszenie w GitHubie, bez publicznego zgłoszenia issue).

- **SBOM**: każda kompilacja ma wykaz składników oprogramowania w formacie SPDX, tworzony przez [Syft](https://github.com/anchore/syft) (pakiety Dart i Flutter z `pubspec.lock` oraz składniki znalezione w kompilacji). Wydania GitHub mają jeden na plik (`<plik>.spdx.json`); aplikacja webowa publikuje swój pod adresem [sbom.spdx.json](https://juadde.github.io/money_converter/sbom.spdx.json); kompilacje dla sklepów zachowują go jako artefakt uruchomienia.
- **Atestacje**: pliki wydań mają atestację pochodzenia kompilacji i atestację SBOM, podpisane przez Sigstore. Aby sprawdzić plik: `gh attestation verify money-converter-android.apk -R juadde/money_converter`.
- **Skanowanie podatności**: job `Security` w pipeline skanuje SBOM narzędziem [Grype](https://github.com/anchore/grype). Pull request kończy się błędem przy wysokiej lub krytycznej podatności, dla której jest poprawka. Na `main` i w każdy poniedziałek wszystkie wyniki trafiają do karty Security (Code scanning), a zależności do grafu zależności.
- **Dependabot** (`.github/dependabot.yml`): w każdy poniedziałek jeden pull request dla pakietów Dart i jeden dla GitHub Actions; aktualizacje bezpieczeństwa od razu.

Jednorazowe ustawienie: Settings → Code security → włączyć „Private vulnerability reporting”, „Dependabot alerts” i „Dependabot security updates”.

## Play Store

Pipeline tworzy Android App Bundle (`.aab`) podpisany kluczem przesyłania i przesyła go z informacjami o nowościach do testów wewnętrznych Google Play za pomocą [fastlane](https://docs.fastlane.tools/actions/upload_to_play_store/). Workflow `Promote` przenosi następnie tę samą kompilację do testu zamkniętego, testu otwartego i produkcji, tej ostatniej z całą stroną w sklepie: teksty, ikona, grafika promocyjna i zrzuty ekranu (zob. „Kanały wydań”). `versionCode` to numer uruchomienia workflow, więc rośnie przy każdym przesłaniu. Identyfikator aplikacji to `com.juadde.moneyconverter`; nie można go zmienić, gdy aplikacja istnieje już w Google Play.

| Wyzwalacz | Co się dzieje |
| --- | --- |
| Push na `main` | Nic, dopóki zmienna `PLAY_STORE_ENABLED` nie ma wartości `true`; potem przesłanie do testów wewnętrznych (edge), bez strony w sklepie |
| Uruchomienie ręczne (karta Actions) | Kompilacja i przesłanie do testów wewnętrznych; bez konta usługi bundle jest dostępny tylko jako artefakt uruchomienia |
| Workflow `Promote` | Test zamknięty, test otwarty, produkcja (zob. „Kanały wydań”) |
| Pull request | Build podpisany jednorazowym kluczem, nic nie jest przesyłane |

Jeśli Google Play nie przyjmuje automatycznego wysłania zmian do weryfikacji (aplikacja podlegająca weryfikacji, zarządzana publikacja, oczekujące zmiany w Play Console), wersja jest przesyłana bez wysłania do weryfikacji, a zgłoszenie (issue) prosi o wybranie „Wyślij do weryfikacji” w Play Console (`tool/play_publish.sh`, `tool/play_release.py`).

### Strona w Play Store

Cała strona w sklepie jest w repozytorium i jest publikowana przy każdym wydaniu produkcyjnym, dla 8 języków (`fastlane/metadata/android/<język>/`):

| Plik | Zawartość | Limit |
| --- | --- | --- |
| `title.txt` | Nazwa aplikacji | 30 znaków |
| `short_description.txt` | Krótki opis | 80 znaków |
| `full_description.txt` | Pełny opis | 4000 znaków |
| `changelogs/default.txt` | Nowości w wersji („What's new”) | 500 znaków |
| `images/icon.png`, `images/featureGraphic.png` | Ikona 512 px i grafika promocyjna 1024 × 500 (`tool/store_graphics.py`) | |
| `images/phoneScreenshots/` | 4 zrzuty ekranu 1080 × 1920, **generowane** przy każdej publikacji przez `screenshots/screenshots_test.dart` z kursami EBC z danego dnia | |

`tool/check_store_metadata.py` sprawdza limity (uruchamiany przez CI). Aby zobaczyć zrzuty ekranu lokalnie:

```sh
python3 tool/ecb_to_json.py --output screenshots/rates.json
flutter test --update-goldens screenshots/
```

### Konfiguracja (jednorazowo)

1. **Klucz przesyłania.** Na swoim komputerze (z zainstalowaną Javą):

   ```sh
   keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
     -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 upload-keystore.jks   # macOS: base64 -i upload-keystore.jks
   ```

   Przechowuj plik `.jks` i jego hasła w bezpiecznym miejscu, poza repozytorium. Unikaj ukośników wstecznych w hasłach.

2. **Sekrety GitHuba** (Settings → Secrets and variables → Actions → Secrets):
   `ANDROID_KEYSTORE_BASE64` (wynik `base64`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` (opcjonalny, jeśli jest taki sam jak hasło keystore). Zmienna (nie sekret): `ANDROID_KEY_ALIAS` (`upload`); nie jest poufna, a jako sekret GitHub ukrywałby to słowo wszędzie w logach.

3. **Aplikacja w Play Console**: utworzyć aplikację, wypełnić stronę i kwestionariusze (treść, prywatność…), a potem włączyć podpisywanie aplikacji przez Google Play.

4. **Pierwsze przesłanie ręcznie** (wymagane przez Google): uruchomić workflow `Pipeline` z karty Actions, pobrać artefakt `android` (`money-converter-android.aab`) i przesłać go w Play Console na ścieżkę „Testy wewnętrzne”.

5. **Konto usługi** do automatycznych przesłań: w Google Cloud utworzyć konto usługi i klucz JSON, włączyć Google Play Android Developer API, a następnie zaprosić adres konta usługi w Play Console (Użytkownicy i uprawnienia) z prawem publikowania na ścieżkach testowych i w produkcji. Zawartość JSON zapisać w sekrecie `PLAY_SERVICE_ACCOUNT_JSON`.

6. **Włączyć automatyczne przesłania** (Settings → Secrets and variables → Actions → Variables):
   - `PLAY_STORE_ENABLED` = `true`
   - `PLAY_RELEASE_STATUS` (opcjonalnie): domyślnie `completed`; użyć `draft`, dopóki aplikacja nie została nigdy opublikowana, w przeciwnym razie Google odrzuci przesłanie.

### Warto wiedzieć

- Na osobistym koncie dewelopera utworzonym po 13 listopada 2023 r. Google wymaga przed otwarciem produkcji testu zamkniętego z co najmniej 12 testerami zapisanymi przez 14 dni z rzędu. Testy wewnętrzne się nie liczą: do tego testu zamkniętego przenoś kompilacje na poziom `alpha` (ścieżka testu zamkniętego).
- **„Podpisany niewłaściwym kluczem” w Play Console**: porównać odciski swojego keystore, wyświetlane na Twoim komputerze przez `keytool -list -v -keystore upload-keystore.jks -alias upload` (logi uruchomień są publiczne i nigdy ich nie pokazują), z Play Console → Testowanie i publikowanie → Integralność aplikacji → Certyfikat klucza przesyłania. Przesyłać tylko artefakty `android`: `android-dry-run` pochodzą z pull requestów i są podpisane jednorazowym kluczem. Jeśli klucz zarejestrowany w Google nie jest Twój, poproś tam o zresetowanie klucza przesyłania, używając certyfikatu wyeksportowanego przez `keytool -export -rfc -keystore upload-keystore.jks -alias upload -file upload_certificate.pem`.

## Windows i Linux

Workflow `Pipeline` tworzy przy każdym pushu na `main` (lub ręcznie z karty Actions):

- **Linux**: snap (`money-converter`, baza `core24`, rozszerzenie GNOME), a także pakiety `.deb`, `.rpm` i Arch Linux (`.pkg.tar.zst`) tworzone przez [nFPM](https://nfpm.goreleaser.com/) z `linux/packaging/` i dołączane do każdego wydania GitHub (aplikacja w `/usr/lib/money-converter`, polecenie `money-converter` i pozycja w menu; `.deb` jest instalowany i sprawdzany w pipeline);
- **Windows**: pakiet MSIX dla Microsoft Store.

Oba pakiety są zawsze dostępne jako artefakty uruchomienia. Publikacja działa tak samo jak w Play Store:

| Wyzwalacz | Snap Store | Microsoft Store |
| --- | --- | --- |
| Push na `main` | Gdy zmienna `SNAP_STORE_ENABLED` ma wartość `true`: kanał `edge` | Nigdy: Microsoft Store nie ma edge (zob. „Kanały wydań”) |
| Uruchomienie ręczne (karta Actions) | Gdy dane logowania są ustawione: kanał `edge` | Nigdy |
| Workflow `Promote` | `beta`, `candidate`, `stable` | Package flight, stopniowe wdrażanie, produkcja |
| Pull request | Nigdy (tylko build) | Nigdy (tylko build) |

### Snap Store (jednorazowo)

1. Założyć konto na [snapcraft.io](https://snapcraft.io) i zarejestrować nazwę: `snapcraft register money-converter`. Jeśli nazwa jest zajęta, wybrać inną i zmienić ją w `snap/snapcraft.yaml` (pole `name`, nazwa aplikacji i nazwa pliku `.desktop` w `snap/gui/`).
2. Wygenerować dane logowania dla CI:

   ```sh
   snapcraft export-login --snaps=money-converter --acls=package_access,package_push,package_update,package_release -
   ```

3. Zapisać wynik w sekrecie `SNAPCRAFT_STORE_CREDENTIALS`.
4. Włączyć automatyczną publikację: zmienna `SNAP_STORE_ENABLED` = `true`.
5. Pipeline publikuje tylko na `edge`; `beta`, `candidate` i `stable` przechodzą przez workflow `Promote` (zob. „Kanały wydań”).
6. Strona w sklepie: pipeline umieszcza w każdym snapie teksty angielskie (podsumowanie i opis ze strony Google Play), ikonę, licencję i linki (`tool/snap_metadata.py`), a sklep stosuje je, gdy rewizja zostaje wydana w `stable`: sprawdzić, czy „Update metadata on release” jest włączone na stronie snapa. Snap Store nie ma API do zrzutów ekranu: gdy się zmienią, przesłać ręcznie te z artefaktu `snap-listing-…` (zrzuty i baner 1920 × 640 `store/snap/banner.png`).

### Microsoft Store (jednorazowo)

1. Mieć konto dewelopera w [Partner Center](https://partner.microsoft.com/dashboard) i zarezerwować tam nazwę aplikacji.
2. Na stronie aplikacji, w sekcji „Tożsamość produktu”, skopiować do **zmiennych** GitHuba:
   - `MSSTORE_IDENTITY_NAME` (Package/Identity/Name)
   - `MSSTORE_PUBLISHER` (Package/Identity/Publisher, w postaci `CN=…`)
   - `MSSTORE_PUBLISHER_DISPLAY_NAME` (Package/Properties/PublisherDisplayName)
   - `MSSTORE_PRODUCT_ID` (Store ID, 12 znaków)
3. Wykonać **pierwsze zgłoszenie ręcznie** (wymagane przez Microsoft): uruchomić workflow `Pipeline`, pobrać artefakt `windows` (`money-converter-windows-x64.msix`) i przesłać go w zgłoszeniu w Partner Center, razem ze stroną, zrzutami ekranu i klasyfikacją wiekową. Artefakt `windows-store-listing-…` z tego samego uruchomienia zawiera całą stronę dla 8 języków (teksty, zrzuty ekranu 1920 × 1080, logotypy): rozpakować go i zaimportować folder `msstore-listing` w Strony w sklepie → Importuj stronę. Tworzy go `tool/msstore_listing.py` z tekstów Google Play i z `store/windows/listing_template.csv` (szablonu wyeksportowanego z Partner Center).
4. Powiązać katalog Microsoft Entra ID (Azure AD) z kontem Partner Center, utworzyć w nim aplikację z rolą „Manager”, a następnie zapisać w **sekretach** GitHuba: `PARTNER_CENTER_TENANT_ID`, `PARTNER_CENTER_CLIENT_ID`, `PARTNER_CENTER_CLIENT_SECRET`.

Produkcja przechodzi przez workflow `Promote` (poziom `prod`): nowe zgłoszenie (wersja `2.0.<build>.0`) z całą stroną w 8 językach: teksty, nowości, funkcje, hasła wyszukiwania, zrzuty ekranu i logo tej kompilacji (`tool/msstore_submit.py`, API zgłoszeń Microsoft Store). Jeśli zgłoszenie jeszcze oczekuje (w certyfikacji, w publikacji lub jako wersja robocza otwarta w Partner Center), nic nie jest wysyłane i otwierane jest zgłoszenie (issue): sklep przyjmuje tylko jedno oczekujące zgłoszenie.

**Testy zamknięte i otwarte (package flights).** Po opublikowaniu aplikacji w Partner Center → aplikacja → Package flights można tworzyć flighty dla grup znanych użytkowników (adresy kont Microsoft testerów). Nazwę flightu testu zamkniętego, jak w Partner Center (np. `Tests fermés`), lub jego identyfikator wpisać do zmiennej `MSSTORE_ALPHA_FLIGHT_ID`. Workflow `Promote` wysyła wtedy pakiet kompilacji do flightu jej poziomu (tylko pakiet: flighty nie mają własnej strony). Testerzy z grupy dostają tę wersję ze sklepu; pozostali zachowują wersję produkcyjną. Przy tworzeniu flightu Partner Center otwiera roboczą wersję zgłoszenia, której API nie może zastąpić: wgraj do niej raz MSIX buildu (artefakt `windows` jego uruchomienia `Pipeline`) i wyślij ją; kolejne promocje przechodzą przez pipeline (do tego czasu Promote otwiera issue z linkiem do wersji roboczej). Nie usuwaj tej pierwszej wersji roboczej: flight zniknie razem z nią. Wersja robocza pozostawiona przez sam pipeline jest zastępowana.

## Kanały wydań

Każdy sklep ma cztery poziomy. `main` zasila edge przy każdym pushu; workflow `Promote` (`.github/workflows/promote.yml`) przenosi kompilację na kolejne poziomy. Niczego nie kompiluje: każdy poziom dostaje dokładnie tę kompilację, która przeszła przez poprzednie.

| Poziom | Jak | GitHub (`github`) | Google Play (`play`) | Microsoft Store (`msstore`) | Snap Store (`snap`) | Aplikacja web (`web`) |
| --- | --- | --- | --- | --- | --- | --- |
| edge | Każdy push na `main` | Pre-release `v<wersja>-<build>`, tytuł kończy się na `· edge` | Testy wewnętrzne | — | `edge` | `/edge/` |
| alpha: testy zamknięte | Tag `<store>/alpha/…` | Pre-release, tytuł kończy się na `· alpha` | Test zamknięty (ścieżka `alpha`) | Package flight `MSSTORE_ALPHA_FLIGHT_ID` | `beta` | `/alpha/` |
| preprod: testy otwarte | Tag `<store>/preprod/…` | Pre-release, tytuł kończy się na `· preprod` | Test otwarty (ścieżka `beta`) | Produkcja dla 50 % klientów, ze stroną w sklepie | `candidate` | `/preprod/` |
| prod | Tag `<store>/prod/…` | Najnowsze wydanie | Produkcja, ze stroną w sklepie | Zgłoszenie produkcyjne, ze stroną w sklepie | `stable` | Główny adres strony |

- **Brak edge w Microsoft Store**: każde zgłoszenie przechodzi certyfikację (od godzin do dni) i tylko jedno może oczekiwać, więc zgłoszenie przy każdym pushu byłoby zwykle odrzucane. Sklep nie ma też publicznej bety: preprod to tam zgłoszenie produkcyjne udostępniane części klientów (stopniowe wdrażanie, `MSSTORE_PREPROD_ROLLOUT` %, domyślnie 50), ze stroną w sklepie; prod finalizuje je dla wszystkich klientów, gdy to ta sama kompilacja, bez nowej certyfikacji.
- **Strony w sklepach**: Google Play i Microsoft Store mają jedną stronę dla wszystkich kanałów, więc teksty i zrzuty ekranu kompilacji wychodzą tylko z prod (w Microsoft Store już z preprod); kanały testowe dostają jej nowości.
- **Kanały Snap podążają w dół**: kanały Snap są niezależne, więc przeniesienie publikuje rewizję także w każdym niższym kanale (aż do `edge`), który zawiera starszą kompilację; niższy kanał z nowszą kompilacją ją zachowuje. Bez tego ktoś śledzący `beta` zostałby na starszej kompilacji niż `stable`. Testerzy Google Play i tak dostają najwyższą wersję ze ścieżek, do których mają dostęp, a aplikacja web robi to samo swoimi adresami.

Dwa sposoby przeniesienia kompilacji:

- **Tagiem** na commicie kompilacji, jednym na sklep: `git tag play/alpha/v2.1.0-95 v2.1.0-95 && git push origin play/alpha/v2.1.0-95`.
- **Ręcznie**: Actions → Promote → Run workflow, wybrać kompilację (`latest` lub tag wydania, np. `v2.1.0-95`), poziom i sklepy. Workflow tworzy wtedy tagi `<store>/<poziom>/<tag wydania>`.

Gdzie jest każda kompilacja: tagi (`git tag -l '*/prod/*'` dla produkcji, `git tag -l 'play/*'` dla jednego sklepu, najnowsze na końcu), sekcja „Channels” dodawana do każdego wydania GitHub oraz Deployments repozytorium (jedno środowisko na sklep i poziom: `play-edge`, `play-alpha`, …, `snap-prod`). Przenosić można tylko kompilacje, których pipeline opublikował wydanie GitHub, w ciągu 90 dni (tyle przechowywane są artefakty stron w sklepach). Zmienna opcjonalna: `PLAY_PRODUCTION_ROLLOUT` (np. `0.2`) do stopniowego wdrażania produkcji w Google Play. Aplikacja web: `https://juadde.github.io/money_converter/` serwuje prod, `/preprod/` i `/alpha/` testy otwarte i zamknięte, `/edge/` najnowszą kompilację `main`. Każdy adres serwuje najnowszą kompilację, która dotarła do jego poziomu lub wyższego (tagi `web/<poziom>/…`; aby się wycofać, usunąć nowsze tagi), a do pierwszego przeniesienia kompilację edge; wszystkie dostają kursy EBC z danego dnia w każdy dzień roboczy.

**GitHub App do publikacji** (tagi promocji): GitHub odmawia tokenowi workflow tagu na commicie, którego workflow różnią się od tych w `main`, więc promocja buildu starszego niż ostatnia zmiana workflow by się nie powiodła. Dlatego tagi są tworzone tokenem własnej GitHub App: Settings → Developer settings → GitHub Apps → New GitHub App (webhook wyłączony, instalowana tylko na tym koncie), Repository permissions **Contents** i **Workflows** na „Read and write”; w Credentials → Key pairs wygeneruj klucz prywatny; zainstaluj aplikację w tym repozytorium. Następnie zmienna `RELEASE_APP_CLIENT_ID` (Client ID aplikacji) i sekret `RELEASE_APP_PRIVATE_KEY` (cały plik `.pem`). Tag wypchnięty przez tę aplikację nie uruchamia ponownie promocji.

**AUR** (`aur`, tylko prod): pakiet `money-converter-bin`, przepis instalujący tar.gz dla Linuksa z wydania tak jak pakiety powyżej, jest aktualizowany w AUR przez workflow `Promote` przy każdym wydaniu produkcyjnym; pipeline już go buduje i instaluje na Arch Linux. Jednorazowa konfiguracja: konto na aur.archlinux.org z osobnym publicznym kluczem SSH, klucz prywatny w sekrecie `AUR_SSH_PRIVATE_KEY` oraz zmienne `AUR_USERNAME` i `AUR_EMAIL`, używane w commitach AUR i w linii Maintainer. Pierwsze wysłanie tworzy pakiet.

**Chocolatey** (`choco`, tylko prod): pakiet `money-converter` (`choco/`, `tool/choco_package.py`), którego skrypt instalacyjny pobiera zip Windows z wydania i sprawdza jego SHA-256, jest wysyłany do repozytorium społeczności Chocolatey przez workflow `Promote` przy każdym wydaniu produkcyjnym (wersja `<version>.<build>`, na przykład 2.2.2.153); pipeline już instaluje go i odinstalowuje w systemie Windows. Każda wersja przechodzi moderację repozytorium społeczności, zanim trafi do użytkowników (pierwszą sprawdza człowiek, co może potrwać kilka dni). Jednorazowa konfiguracja: konto na community.chocolatey.org, jego klucz API w sekrecie `CHOCOLATEY_API_KEY` oraz zmienna `CHOCOLATEY_USERNAME`, jeśli konto to nie `juadde` (właściciel pakietu).

**Potwierdzenie przed produkcją** (zalecane): w Settings → Environments, dla każdego z `github-prod`, `play-prod`, `msstore-prod`, `snap-prod`, `aur-prod` i `choco-prod` (utwórz je z tymi nazwami, jeśli pierwsze uruchomienie jeszcze tego nie zrobiło; to samo działa dla środowisk preprod):

- **Required reviewers**: dodaj siebie, zostawiając „Prevent self-review” niezaznaczone. Zadanie sklepu czeka wtedy, aż klikniesz „Review deployments” w uruchomieniu (GitHub wysyła też e-mail).
- **Deployment branches and tags**: „Selected branches and tags”, z gałęzią `main` (uruchomienie ręczne) i tagami danego sklepu i poziomu, np. `play/prod/v*` (uruchomienie tagiem). Żadnej produkcji z innej gałęzi.

## Podpisywanie kodu Windows

[Code signing policy](CODE_SIGNING.md) (zasady podpisywania). Aplikację Windows (`moneyconverter.exe`, w archiwum zip wydań GitHub i w pakiecie MSIX) będzie bezpłatnie podpisywać SignPath Foundation, program dla oprogramowania open source: **wniosek w toku**, aplikacja nie jest jeszcze podpisana. Do tego czasu, a także bez poniższych ustawień, jest publikowana bez podpisu.

1. Złóż wniosek na [signpath.org](https://signpath.org) z tym repozytorium (licencja GPL-3.0). Włącz uwierzytelnianie dwuskładnikowe w GitHub i SignPath.
2. Po akceptacji, w SignPath: projekt `money_converter`, konfiguracja artefaktu `windows` skopiowana z `store/signpath/artifact-configuration.xml` (podpisywany jest tylko `moneyconverter.exe`, ze sprawdzeniem nazwy produktu i wersji), zasady podpisywania `release-signing` z ręcznym zatwierdzaniem, powiązane z tym repozytorium GitHub jako zaufanym systemem budowania.
3. GitHub: sekret `SIGNPATH_API_TOKEN` (token użytkownika CI uprawnionego do wysyłania żądań), zmienna `SIGNPATH_ORGANIZATION_ID`. Opcjonalnie: `SIGNPATH_PROJECT_SLUG`, `SIGNPATH_SIGNING_POLICY_SLUG`, `SIGNPATH_ARTIFACT_CONFIGURATION_SLUG`, jeśli nazwy są inne.
4. Każde żądanie podpisu zatwierdza się ręcznie w SignPath (zadanie czeka do 2 godzin), więc podpisywane są tylko te buildy: ręczne uruchomienie `Pipeline` z **sign-windows** albo każdy push na `main`, gdy zmienna `SIGNPATH_SIGN_EVERY_BUILD` ma wartość `true`. Promuj podpisany build: informacje o wydaniu mówią, czy zip jest podpisany.

Once accepted: free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org).

## Licencja

Copyright (C) 2026 Julien Addé

Ten program jest wolnym oprogramowaniem: możesz go rozpowszechniać i/lub modyfikować na warunkach Powszechnej Licencji Publicznej GNU opublikowanej przez Free Software Foundation, w wersji 3 tej licencji lub (według własnego wyboru) dowolnej późniejszej wersji (`GPL-3.0-or-later`).

Ten program jest rozpowszechniany w nadziei, że będzie użyteczny, ale BEZ JAKIEJKOLWIEK GWARANCJI, nawet domyślnej gwarancji PRZYDATNOŚCI HANDLOWEJ lub PRZYDATNOŚCI DO OKREŚLONEGO CELU. Szczegóły w pliku [LICENSE](LICENSE). Wiążący prawnie jest wyłącznie angielski tekst licencji.
