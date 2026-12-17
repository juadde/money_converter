[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | [Español](README.es.md) | [Italiano](README.it.md) | [Polski](README.pl.md) | [Română](README.ro.md) | **Lietuvių**

# Money Converter

Valiutų keitiklis, pagrįstas
[Europos Centrinio Banko euro orientaciniais valiutų kursais](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.lt.html),
kurie kaip atvirieji duomenys skelbiami kiekvieną darbo dieną apie 16:00 CET.

„Flutter“ programa: „Android“, „iOS“, „macOS“, žiniatinklis, „Windows“ ir „Linux“ iš vieno kodo.

## Atsisiųsti programą

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [Žiniatinklio programa](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [GitHub leidimai](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows: [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) versija pasirašyta; GitHub leidimų zip – ne (Windows SmartScreen gali paprašyti patvirtinimo).

## Funkcijos

- Konvertavimas rašant, tarp euro ir visų Europos Centrinio Banko skelbiamų valiutų.
- Su euru susietos valiutos (CFA ir CFP frankai, Žaliojo Kyšulio eskudas, Komorų frankas, Bosnijos ir Hercegovinos konvertuojamoji markė, dobra) ir Kirgizijos somas pagal oficialų jo centrinio banko kursą.
- Paieška pagal kodą ar pavadinimą, poros sukeitimas, naujausios valiutos pirmiausia, palietus rezultatą jis nukopijuojamas.
- Nuorodos į konvertavimą (`?from=EUR&to=JPY&amount=50`), kuriomis galima dalytis ar išsaugoti.
- Dienos kursai ir paskutinės savaitės, mėnesio ar trijų mėnesių grafikas.
- Veikia be ryšio su paskutiniais išsaugotais kursais.
- 8 kalbos, šviesi ir tamsi tema; jokių reklamų, paskyrų ar sekimo.

## Iš kur gaunami kursai

Kiekvieną darbo dieną apie 16:00 CET Europos Centrinis Bankas skelbia euro orientacinius kursus. Programa juos atsisiunčia iš ECB arba, kai ECB nepasiekiamas, iš kopijos projekto svetainėje, ir išsaugo paskutinius darbui be ryšio. Valiutai, kurios ECB neskelbia, taikomas oficialus jos šalies centrinio banko kursas: šiuo metu Kirgizijos somui – Kirgizijos Respublikos nacionalinio banko. [Privatumo politika](https://juadde.github.io/money_converter/privacy.html).

## Kūrimas

Aplankai `android/`, `ios/`, `macos/`, `web/`, `windows/` ir `linux/` nėra versijuojami: scenarijus juos sukuria su `flutter create` ir pritaiko programai reikalingus nustatymus (interneto leidimą, programos pavadinimą, piktogramas).

```sh
bash tool/bootstrap_platforms.sh
flutter pub get
flutter test
flutter run
```

Norint vietoje paleisti žiniatinklio versiją, reikia `rates.json` šalia programos arba atsarginio URL:

```sh
python3 tool/ecb_to_json.py --output web/rates.json
flutter run -d chrome
```

## Saugumas

Radote saugumo problemą? Nekurkite viešo pranešimo: praneškite apie ją privačiai „GitHub“ per [Security → Report a vulnerability](https://github.com/juadde/money_converter/security/advisories/new), nurodydami paveiktą versiją ir platformą, atkūrimo veiksmus ir pastebėtą poveikį. Atsakymą gausite per 7 dienas, o įvertinimą – per 30 dienų; būsite paminėti saugumo pranešime, nebent nenorėtumėte. Prašome palikti laiko pataisymui prieš viešinant problemą. Palaikomos versijos ir apimtis: [SECURITY.md](SECURITY.md) (anglų kalba).

Kiekvienas leidimo failas turi kilmės ir SBOM patvirtinimus: `gh attestation verify <failas> -R juadde/money_converter`.

## Priežiūra

Kaip projektas kuriamas, skelbiamas ir nustatomas (nuolatinė integracija, parduotuvės, leidimo kanalai): [docs/MAINTAINING.md](docs/MAINTAINING.md) (anglų kalba).

## Licencija

Copyright (C) 2026 Julien Addé

Ši programa yra laisvoji programinė įranga: galite ją platinti ir (arba) keisti pagal „Free Software Foundation“ paskelbtos GNU bendrosios viešosios licencijos sąlygas – 3 licencijos versiją arba (savo pasirinkimu) bet kurią vėlesnę versiją (`GPL-3.0-or-later`).

Ši programa platinama tikintis, kad ji bus naudinga, tačiau BE JOKIOS GARANTIJOS, net be numanomos TINKAMUMO PREKIAUTI ar TINKAMUMO KONKREČIAM TIKSLUI garantijos. Daugiau informacijos rasite faile [LICENSE](LICENSE). Teisinę galią turi tik licencijos tekstas anglų kalba.
