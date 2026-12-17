[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | [Español](README.es.md) | [Italiano](README.it.md) | **Polski** | [Română](README.ro.md) | [Lietuvių](README.lt.md)

# Money Converter

Przelicznik walut oparty na
[referencyjnych kursach walut euro Europejskiego Banku Centralnego](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.pl.html),
publikowanych jako otwarte dane w każdy dzień roboczy około 16:00 CET.

Aplikacja Flutter: Android, iOS, macOS, web, Windows i Linux z jednego kodu źródłowego.

## Pobierz aplikację

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [Aplikacja webowa](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [Wydania GitHub](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows: wersja z [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) jest podpisana; archiwum zip z wydań GitHub nie (Windows SmartScreen może poprosić o potwierdzenie).

## Funkcje

- Przeliczanie na bieżąco podczas pisania, między euro a wszystkimi walutami publikowanymi przez Europejski Bank Centralny.
- Waluty powiązane z euro (franki CFA i CFP, escudo Zielonego Przylądka, frank Komorów, marka zamienna Bośni i Hercegowiny, dobra) oraz som kirgiski po oficjalnym kursie jego banku centralnego.
- Wyszukiwanie po kodzie lub nazwie, zamiana pary, ostatnio używane waluty na początku, dotknięcie wyniku kopiuje go.
- Linki do przeliczenia (`?from=EUR&to=JPY&amount=50`) do udostępnienia lub zapisania.
- Kursy dnia i wykres z ostatniego tygodnia, miesiąca lub trzech miesięcy.
- Działa offline z ostatnio zapisanymi kursami.
- 8 języków, jasny i ciemny motyw; bez reklam, konta i śledzenia.

## Skąd pochodzą kursy

W każdy dzień roboczy około 16:00 CET Europejski Bank Centralny publikuje kursy referencyjne euro. Aplikacja pobiera je z EBC lub, gdy EBC nie odpowiada, z kopii na stronie projektu, i zachowuje ostatnie do pracy offline. Waluta, której EBC nie publikuje, otrzymuje oficjalny kurs banku centralnego swojego kraju: obecnie som kirgiski, z Narodowego Banku Republiki Kirgiskiej. [Polityka prywatności](https://juadde.github.io/money_converter/privacy.html).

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

## Bezpieczeństwo

Znalazłeś problem z bezpieczeństwem? Nie otwieraj publicznego zgłoszenia: zgłoś go prywatnie na GitHubie przez [Security → Report a vulnerability](https://github.com/juadde/money_converter/security/advisories/new), podając wersję i platformę, której dotyczy, kroki pozwalające go odtworzyć i jego skutki. Odpowiedź otrzymasz w ciągu 7 dni, a ocenę w ciągu 30 dni; zostaniesz wymieniony w komunikacie o bezpieczeństwie, chyba że wolisz nie być. Daj czas na wydanie poprawki, zanim to upublicznisz. Obsługiwane wersje i zakres: [SECURITY.md](SECURITY.md) (po angielsku).

Każdy plik wydania ma poświadczenie pochodzenia i poświadczenie SBOM: `gh attestation verify <plik> -R juadde/money_converter`.

## Utrzymanie

Jak projekt jest budowany, publikowany i konfigurowany (ciągła integracja, sklepy, kanały wydań): [docs/MAINTAINING.md](docs/MAINTAINING.md) (po angielsku).

## Licencja

Copyright (C) 2026 Julien Addé

Ten program jest wolnym oprogramowaniem: możesz go rozpowszechniać i/lub modyfikować na warunkach Powszechnej Licencji Publicznej GNU opublikowanej przez Free Software Foundation, w wersji 3 tej licencji lub (według własnego wyboru) dowolnej późniejszej wersji (`GPL-3.0-or-later`).

Ten program jest rozpowszechniany w nadziei, że będzie użyteczny, ale BEZ JAKIEJKOLWIEK GWARANCJI, nawet domyślnej gwarancji PRZYDATNOŚCI HANDLOWEJ lub PRZYDATNOŚCI DO OKREŚLONEGO CELU. Szczegóły w pliku [LICENSE](LICENSE). Wiążący prawnie jest wyłącznie angielski tekst licencji.
