[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | [Español](README.es.md) | [Italiano](README.it.md) | [Polski](README.pl.md) | **Română** | [Lietuvių](README.lt.md)

# Money Converter

Convertor valutar bazat pe
[cursurile de schimb de referință ale euro publicate de Banca Centrală Europeană](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.ro.html),
puse la dispoziție ca date deschise în fiecare zi lucrătoare în jurul orei 16:00 CET.

Aplicație Flutter: Android, iOS, macOS, web, Windows și Linux dintr-o singură bază de cod.

## Descarcă aplicația

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [Aplicația web](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [Lansări GitHub](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows: versiunea din [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) este semnată; arhiva zip a lansărilor GitHub nu (Windows SmartScreen poate cere o confirmare).

## Funcționalități

- Conversie în timp real în timpul tastării, între euro și toate valutele publicate de Banca Centrală Europeană.
- Valute legate de euro (francii CFA și CFP, escudo capverdian, francul comorian, marca convertibilă din Bosnia și Herțegovina, dobra) și somul kârgâz la cursul oficial al băncii sale centrale.
- Căutare după cod sau nume, inversarea perechii, valutele recente primele, o atingere pe rezultat îl copiază.
- Linkuri către o conversie (`?from=EUR&to=JPY&amount=50`) de partajat sau salvat.
- Cursurile zilei și un grafic al ultimei săptămâni, al ultimei luni sau al ultimelor trei luni.
- Funcționează offline cu ultimele cursuri salvate.
- 8 limbi, temă luminoasă și întunecată; fără reclame, fără cont, fără urmărire.

## De unde provin cursurile

În fiecare zi lucrătoare, în jurul orei 16:00 CET, Banca Centrală Europeană publică cursurile de referință ale euro. Aplicația le descarcă de la BCE sau, când BCE nu răspunde, dintr-o copie de pe site-ul proiectului, și le păstrează pe ultimele pentru utilizarea offline. O valută pe care BCE nu o publică primește cursul oficial al băncii centrale a țării sale: astăzi somul kârgâz, de la Banca Națională a Republicii Kârgâze. [Politica de confidențialitate](https://juadde.github.io/money_converter/privacy.html).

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

## Securitate

Ai găsit o problemă de securitate? Nu deschide un tichet public: raporteaz-o în privat pe GitHub cu [Security → Report a vulnerability](https://github.com/juadde/money_converter/security/advisories/new), precizând versiunea și platforma afectate, pașii pentru a o reproduce și impactul pe care îl vezi. Primești un răspuns în 7 zile și o evaluare în 30 de zile și ești menționat în avizul de securitate, dacă nu preferi altfel. Te rugăm să lași timp pentru o remediere înainte de a o face publică. Versiuni acceptate și domeniu: [SECURITY.md](SECURITY.md) (în engleză).

Fiecare fișier de lansare are o atestare de proveniență și o atestare SBOM: `gh attestation verify <fișier> -R juadde/money_converter`.

## Întreținere

Cum este construit, publicat și configurat proiectul (integrare continuă, magazine, canale de lansare): [docs/MAINTAINING.md](docs/MAINTAINING.md) (în engleză).

## Licență

Copyright (C) 2026 Julien Addé

Acest program este software liber: îl puteți redistribui și/sau modifica în condițiile Licenței Publice Generale GNU publicate de Free Software Foundation, fie versiunea 3 a licenței, fie (la alegerea dumneavoastră) orice versiune ulterioară (`GPL-3.0-or-later`).

Acest program este distribuit în speranța că va fi util, dar FĂRĂ NICIO GARANȚIE, chiar și fără garanția implicită de VANDABILITATE sau de ADECVARE PENTRU UN ANUMIT SCOP. Pentru detalii, consultați fișierul [LICENSE](LICENSE). Doar textul în limba engleză al licenței are valoare juridică.
