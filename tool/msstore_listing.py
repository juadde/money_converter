#!/usr/bin/env python3
"""Builds a Microsoft Store listing folder, ready for Partner Center's
"Import listing" (folder mode), for the 8 languages of the app.

The texts come from the Google Play listing (fastlane/metadata/android) plus
the Store-only fields below; the images from store/windows (logos) and the
screenshots rendered by screenshots/screenshots_test.dart.

The same data feeds the submission API (tool/msstore_submit.py), which
sends it with every new version; the folder stays useful for a manual import.

Usage:
    python3 tool/msstore_listing.py --out build/msstore
Writes build/msstore/msstore-listing/listingData.csv and its images: import
the msstore-listing folder in Partner Center > Store listings.

The CSV keeps the exact layout of store/windows/listing_template.csv, the
file exported from Partner Center (Partner Center rejects any other layout).
"""

import argparse
import csv
import io
import pathlib
import shutil
import sys

ROOT_NAME = "msstore-listing"

# Partner Center language column -> Google Play listing folder.
LOCALES = {
    "en-us": "en-US",
    "fr-fr": "fr-FR",
    "de-de": "de-DE",
    "es-es": "es-ES",
    "it-it": "it-IT",
    "pl-pl": "pl-PL",
    "ro-ro": "ro",
    "lt-lt": "lt",
}

SCREENSHOTS = ["1_converter", "2_fixed_parity", "3_dark"]

DEV = "Julien Addé"
COPYRIGHT = "© 2026 Julien Addé"
LICENSE = "GNU GPL v3 or later: https://github.com/juadde/money_converter/blob/main/LICENSE"

CAPTIONS = {
    "en-us": ["Live conversion, recent currencies at a glance and 3-month history", "Currencies pegged to the euro, such as the Cape Verdean escudo", "Dark theme"],
    "fr-fr": ["Conversion en direct, devises récentes d'un coup d'œil et évolution sur 3 mois", "Devises à parité fixe avec l'euro, comme l'escudo cap-verdien", "Thème sombre"],
    "de-de": ["Live-Umrechnung, zuletzt verwendete Währungen auf einen Blick und Verlauf über 3 Monate", "Währungen mit festem Euro-Kurs, etwa der Kap-Verde-Escudo", "Dunkles Design"],
    "es-es": ["Conversión al instante, divisas recientes de un vistazo y evolución en 3 meses", "Divisas con paridad fija con el euro, como el escudo caboverdiano", "Tema oscuro"],
    "it-it": ["Conversione istantanea, valute recenti a colpo d'occhio e andamento su 3 mesi", "Valute a parità fissa con l'euro, come l'escudo capoverdiano", "Tema scuro"],
    "pl-pl": ["Przeliczanie na bieżąco, ostatnio używane waluty pod ręką i zmiany z 3 miesięcy", "Waluty o stałym kursie do euro, np. escudo Zielonego Przylądka", "Ciemny motyw"],
    "ro-ro": ["Conversie în timp real, valutele recente dintr-o privire și evoluția pe 3 luni", "Valute cu paritate fixă față de euro, precum escudo capverdian", "Temă întunecată"],
    "lt-lt": ["Konvertavimas realiuoju laiku, naujausios valiutos vienu žvilgsniu ir 3 mėnesių kitimas", "Valiutos su fiksuotu kursu euro atžvilgiu, pvz., Žaliojo Kyšulio eskudas", "Tamsi tema"],
}

FEATURES = {
    "en-us": ["Live conversion between 39 currencies", "Recently used currencies first, with the amount converted into them", "Links to a conversion, to share it or open it in the web app", "Official ECB reference rates, updated every working day", "History chart over 1 week, 1 month or 3 months", "Currencies pegged to the euro: CFA francs, Cape Verdean escudo and more", "Currencies the ECB does not publish (Kyrgyzstani som) at the official rate of their central bank, marked in the app", "Works offline with the last saved rates", "No ads, no account, no tracking", "8 languages, light or dark theme of your choice"],
    "fr-fr": ["Conversion en direct entre 39 devises", "Devises récentes en tête de liste, avec le montant converti dans chacune", "Liens vers une conversion, pour la partager ou l'ouvrir dans l'app web", "Taux de référence officiels de la BCE, mis à jour chaque jour ouvré", "Graphique de l'évolution sur 1 semaine, 1 mois ou 3 mois", "Devises à parité fixe avec l'euro : francs CFA, escudo cap-verdien…", "Devises absentes de la BCE (som kirghize) au taux officiel de leur banque centrale, signalées dans l'appli", "Fonctionne hors ligne avec les derniers taux enregistrés", "Sans publicité, sans compte, sans traceur", "8 langues, thème clair ou sombre au choix"],
    "de-de": ["Live-Umrechnung zwischen 39 Währungen", "Zuletzt verwendete Währungen zuerst, mit dem darin umgerechneten Betrag", "Links zu einer Umrechnung, zum Teilen oder Öffnen in der Web-App", "Offizielle EZB-Referenzkurse, an jedem Arbeitstag aktualisiert", "Verlaufsdiagramm über 1 Woche, 1 Monat oder 3 Monate", "Währungen mit festem Euro-Kurs: CFA-Franc, Kap-Verde-Escudo und mehr", "Währungen ohne EZB-Kurs (Kirgisischer Som) zum amtlichen Kurs ihrer Zentralbank, in der App gekennzeichnet", "Offline nutzbar mit den zuletzt gespeicherten Kursen", "Keine Werbung, kein Konto, kein Tracking", "8 Sprachen, helles oder dunkles Design nach Wahl"],
    "es-es": ["Conversión al instante entre 39 divisas", "Divisas recientes primero, con el importe convertido a cada una", "Enlaces a una conversión, para compartirla o abrirla en la app web", "Tipos de referencia oficiales del BCE, actualizados cada día hábil", "Gráfico de evolución en 1 semana, 1 mes o 3 meses", "Divisas con paridad fija con el euro: francos CFA, escudo caboverdiano…", "Divisas que el BCE no publica (som kirguís) al tipo oficial de su banco central, señaladas en la app", "Funciona sin conexión con los últimos tipos guardados", "Sin anuncios, sin cuenta, sin rastreadores", "8 idiomas, tema claro u oscuro a elegir"],
    "it-it": ["Conversione istantanea tra 39 valute", "Valute recenti in cima, con l'importo convertito in ciascuna", "Link a una conversione, per condividerla o aprirla nell'app web", "Tassi di riferimento ufficiali della BCE, aggiornati ogni giorno lavorativo", "Grafico dell'andamento su 1 settimana, 1 mese o 3 mesi", "Valute a parità fissa con l'euro: franchi CFA, escudo capoverdiano…", "Valute non pubblicate dalla BCE (som kirghiso) al tasso ufficiale della loro banca centrale, segnalate nell'app", "Funziona offline con gli ultimi tassi salvati", "Niente pubblicità, niente account, niente tracciamento", "8 lingue, tema chiaro o scuro a scelta"],
    "pl-pl": ["Przeliczanie na bieżąco między 39 walutami", "Ostatnio używane waluty na początku, z kwotą przeliczoną na każdą z nich", "Linki do przeliczenia, by je udostępnić lub otworzyć w aplikacji web", "Oficjalne kursy referencyjne EBC, aktualizowane w każdy dzień roboczy", "Wykres zmian z 1 tygodnia, 1 miesiąca lub 3 miesięcy", "Waluty o stałym kursie do euro: franki CFA, escudo Zielonego Przylądka…", "Waluty, których EBC nie publikuje (som kirgiski), po oficjalnym kursie ich banku centralnego, oznaczone w aplikacji", "Działa offline z ostatnio zapisanymi kursami", "Bez reklam, bez konta, bez śledzenia", "8 języków, jasny lub ciemny motyw do wyboru"],
    "ro-ro": ["Conversie în timp real între 39 de valute", "Valutele recente primele, cu suma convertită în fiecare", "Linkuri către o conversie, pentru a o partaja sau a o deschide în aplicația web", "Cursurile oficiale de referință BCE, actualizate în fiecare zi lucrătoare", "Graficul evoluției pe 1 săptămână, 1 lună sau 3 luni", "Valute cu paritate fixă față de euro: francii CFA, escudo capverdian…", "Valute pe care BCE nu le publică (somul kârgâz) la cursul oficial al băncii lor centrale, marcate în aplicație", "Funcționează offline cu ultimele cursuri salvate", "Fără reclame, fără cont, fără urmărire", "8 limbi, temă deschisă sau întunecată la alegere"],
    "lt-lt": ["Konvertavimas realiuoju laiku tarp 39 valiutų", "Naujausios valiutos pirmiausia, su į kiekvieną perskaičiuota suma", "Nuorodos į konvertavimą, kad juo pasidalytumėte ar atvertumėte žiniatinklio programoje", "Oficialūs ECB orientaciniai kursai, atnaujinami kiekvieną darbo dieną", "Kitimo grafikas per 1 savaitę, 1 mėnesį ar 3 mėnesius", "Valiutos su fiksuotu kursu euro atžvilgiu: CFA frankai, Žaliojo Kyšulio eskudas…", "ECB neskelbiamos valiutos (Kirgizijos somas) pagal oficialų jų centrinio banko kursą, pažymėtos programoje", "Veikia be ryšio su paskutiniais išsaugotais kursais", "Jokios reklamos, paskyros ar sekimo", "8 kalbos, pasirenkama šviesi arba tamsi tema"],
}

SEARCH_TERMS = {
    "en-us": ["currency converter", "exchange rates", "ECB", "euro", "forex", "money", "CFA franc"],
    "fr-fr": ["convertisseur de devises", "taux de change", "BCE", "euro", "devises", "change", "franc CFA"],
    "de-de": ["Währungsrechner", "Wechselkurse", "EZB", "Euro", "Devisen", "Währung", "Umrechner"],
    "es-es": ["conversor de divisas", "tipos de cambio", "BCE", "euro", "divisas", "moneda", "franco CFA"],
    "it-it": ["convertitore di valute", "tassi di cambio", "BCE", "euro", "valute", "cambio", "franco CFA"],
    "pl-pl": ["przelicznik walut", "kursy walut", "EBC", "euro", "waluty", "kantor", "wymiana walut"],
    "ro-ro": ["convertor valutar", "curs valutar", "BCE", "euro", "valute", "schimb valutar", "monedă"],
    "lt-lt": ["valiutų keitiklis", "valiutų kursai", "ECB", "euras", "valiuta", "keitimas", "kursai"],
}

# The name reserved in Partner Center (only set on a listing that has none).
TITLE = "Money Converter (ECB)"

# Store logos: file in store/windows -> image type of the submission API.
LOGOS = {
    "logo_1080.png": "StoreLogoSquare",
    "logo_300.png": "Icon",
    "poster_art_1440x2160.png": "StoreLogo9x16",
}

LIMITS = {"Feature": 200, "SearchTerm": 30, "DesktopScreenshotCaption": 200, "ShortDescription": 1000, "Description": 10000, "ReleaseNotes": 1500}


def read(path):
    return path.read_text(encoding="utf-8").strip()


def listings(repo=None):
    """The listing texts of every language, keyed by Partner Center language
    code, for the submission API (tool/msstore_submit.py)."""
    repo = repo or pathlib.Path(__file__).resolve().parent.parent
    play = repo / "fastlane/metadata/android"
    result, errors = {}, []
    for column, locale in LOCALES.items():
        base = play / locale
        texts = {
            "description": read(base / "full_description.txt"),
            "shortDescription": read(base / "short_description.txt"),
            "releaseNotes": read(base / "changelogs/default.txt"),
            "features": FEATURES[column],
            "keywords": SEARCH_TERMS[column],
            "copyrightAndTrademarkInfo": COPYRIGHT,
            "licenseTerms": LICENSE,
            "devStudio": DEV,
        }
        checks = [("Description", texts["description"]), ("ShortDescription", texts["shortDescription"]),
                  ("ReleaseNotes", texts["releaseNotes"])]
        checks += [("Feature", f) for f in texts["features"]] + [("SearchTerm", k) for k in texts["keywords"]]
        checks += [("DesktopScreenshotCaption", c) for c in CAPTIONS[column]]
        for field, value in checks:
            if len(value) > LIMITS[field]:
                errors.append(f"{field} [{column}]: {len(value)} characters, limit {LIMITS[field]}")
        result[column] = {"locale": locale, "texts": texts, "captions": CAPTIONS[column]}
    if errors:
        sys.exit("\n".join(errors))
    return result


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default="build/msstore")
    args = parser.parse_args()

    repo = pathlib.Path(__file__).resolve().parent.parent
    windows = repo / "store/windows"
    play = repo / "fastlane/metadata/android"
    dest = pathlib.Path(args.out) / ROOT_NAME
    if dest.exists():
        shutil.rmtree(dest)
    dest.mkdir(parents=True)

    # Images, under the folder name Partner Center expects in the paths.
    for logo in ("logo_1080.png", "logo_300.png", "poster_art_1440x2160.png"):
        shutil.copy(windows / logo, dest / logo)
    missing = []
    for column, locale in LOCALES.items():
        target = dest / locale
        target.mkdir()
        for name in SCREENSHOTS:
            source = windows / locale / "screenshots" / f"{name}.png"
            if source.is_file():
                shutil.copy(source, target / f"{name}.png")
            else:
                missing.append(str(source))
    if missing:
        sys.exit("Missing screenshots (run the screenshot test first):\n" + "\n".join(missing))

    def values(field, column):
        locale = LOCALES[column]
        base = play / locale
        if field == "Description":
            return read(base / "full_description.txt")
        if field == "ShortDescription":
            return read(base / "short_description.txt")
        if field == "ReleaseNotes":
            return read(base / "changelogs/default.txt")
        if field == "DevStudio":
            return DEV
        if field == "CopyrightTrademarkInformation":
            return COPYRIGHT
        if field == "AdditionalLicenseTerms":
            return LICENSE
        if field.startswith("DesktopScreenshotCaption"):
            i = int(field.removeprefix("DesktopScreenshotCaption")) - 1
            return CAPTIONS[column][i] if i < len(SCREENSHOTS) else None
        if field.startswith("DesktopScreenshot"):
            i = int(field.removeprefix("DesktopScreenshot")) - 1
            return f"{ROOT_NAME}/{locale}/{SCREENSHOTS[i]}.png" if i < len(SCREENSHOTS) else None
        if field == "StoreLogo1080x1080":
            return f"{ROOT_NAME}/logo_1080.png"
        if field == "StoreLogo300x300":
            return f"{ROOT_NAME}/logo_300.png"
        if field == "StoreLogo720x1080":
            return f"{ROOT_NAME}/poster_art_1440x2160.png"
        if field.startswith("Feature"):
            i = int(field.removeprefix("Feature")) - 1
            return FEATURES[column][i] if i < len(FEATURES[column]) else None
        if field.startswith("SearchTerm"):
            i = int(field.removeprefix("SearchTerm")) - 1
            return SEARCH_TERMS[column][i] if i < len(SEARCH_TERMS[column]) else None
        return None

    template = (windows / "listing_template.csv").read_text(encoding="utf-8-sig")
    rows = list(csv.reader(io.StringIO(template)))
    header = rows[0]
    errors = []
    for row in rows[1:]:
        if not row or not row[0]:
            continue
        field = row[0]
        for c, column in enumerate(header):
            if column not in LOCALES:
                continue
            value = values(field, column)
            if value is None:
                continue
            for prefix, limit in LIMITS.items():
                if field.startswith(prefix) and len(value) > limit:
                    errors.append(f"{field} [{column}]: {len(value)} characters, limit {limit}")
            row[c] = value
    if errors:
        sys.exit("\n".join(errors))

    out = io.StringIO()
    csv.writer(out, lineterminator="\r\n").writerows(rows)
    (dest / "listingData.csv").write_text(out.getvalue(), encoding="utf-8-sig")
    print(f"Listing for {len(LOCALES)} languages written to {dest}")


if __name__ == "__main__":
    main()
