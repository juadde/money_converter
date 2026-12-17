[English](README.md) | [Français](README.fr.md) | **Deutsch** | [Español](README.es.md) | [Italiano](README.it.md) | [Polski](README.pl.md) | [Română](README.ro.md) | [Lietuvių](README.lt.md)

# Money Converter

Währungsrechner auf Grundlage der
[Euro-Referenzkurse der Europäischen Zentralbank](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.de.html),
die an jedem Arbeitstag gegen 16:00 Uhr MEZ als Open Data veröffentlicht werden.

Flutter-App: Android, iOS, macOS, Web, Windows und Linux aus einer einzigen Codebasis.

## App herunterladen

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [Web-App](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [GitHub-Releases](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows: Die Version aus dem [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) ist signiert, das Zip der GitHub-Releases nicht (Windows SmartScreen kann eine Bestätigung verlangen).

## Funktionen

- Umrechnung schon beim Tippen, zwischen dem Euro und allen Währungen, die die Europäische Zentralbank veröffentlicht.
- An den Euro gebundene Währungen (CFA- und CFP-Franc, Kap-Verde-Escudo, Komoren-Franc, konvertible Mark von Bosnien und Herzegowina, Dobra) und der Kirgisische Som zum amtlichen Kurs seiner Zentralbank.
- Suche nach Code oder Name, Paar tauschen, zuletzt genutzte Währungen zuerst, Tippen auf das Ergebnis kopiert es.
- Links zu einer Umrechnung (`?from=EUR&to=JPY&amount=50`) zum Teilen oder Speichern.
- Kurse des Tages und Diagramm der letzten Woche, des letzten Monats oder der letzten drei Monate.
- Funktioniert offline mit den zuletzt gespeicherten Kursen.
- 8 Sprachen, helles und dunkles Design; keine Werbung, kein Konto, kein Tracking.

## Woher die Kurse kommen

An jedem Arbeitstag gegen 16:00 MEZ veröffentlicht die Europäische Zentralbank ihre Euro-Referenzkurse. Die App lädt sie von der EZB oder, wenn die EZB nicht erreichbar ist, von einer Kopie auf der Website des Projekts und behält die letzten für die Offline-Nutzung. Eine Währung, die die EZB nicht veröffentlicht, erhält den amtlichen Kurs der Zentralbank ihres Landes: derzeit der Kirgisische Som, von der Nationalbank der Kirgisischen Republik. [Datenschutzerklärung](https://juadde.github.io/money_converter/privacy.html).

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

## Sicherheit

Sie haben ein Sicherheitsproblem gefunden? Bitte eröffnen Sie kein öffentliches Issue, sondern melden Sie es vertraulich auf GitHub über [Security → Report a vulnerability](https://github.com/juadde/money_converter/security/advisories/new), mit der betroffenen Version und Plattform, den Schritten zur Reproduktion und den Auswirkungen, die Sie sehen. Sie erhalten innerhalb von 7 Tagen eine Antwort und innerhalb von 30 Tagen eine Bewertung und werden im Sicherheitshinweis genannt, sofern Sie das nicht ablehnen. Bitte lassen Sie Zeit für eine Korrektur, bevor Sie es veröffentlichen. Unterstützte Versionen und Geltungsbereich: [SECURITY.md](SECURITY.md) (auf Englisch).

Jede Release-Datei hat eine Build-Provenienz- und eine SBOM-Attestierung: `gh attestation verify <Datei> -R juadde/money_converter`.

## Wartung

Wie das Projekt gebaut, veröffentlicht und eingerichtet wird (kontinuierliche Integration, Stores, Veröffentlichungskanäle): [docs/MAINTAINING.md](docs/MAINTAINING.md) (auf Englisch).

## Lizenz

Copyright (C) 2026 Julien Addé

Dieses Programm ist freie Software: Sie können es unter den Bedingungen der GNU General Public License, wie von der Free Software Foundation veröffentlicht, weitergeben und/oder verändern, entweder gemäß Version 3 der Lizenz oder (nach Ihrer Wahl) jeder späteren Version (`GPL-3.0-or-later`).

Dieses Programm wird in der Hoffnung verbreitet, dass es nützlich ist, aber OHNE JEDE GEWÄHRLEISTUNG, sogar ohne die implizite Gewährleistung der MARKTREIFE oder der EIGNUNG FÜR EINEN BESTIMMTEN ZWECK. Weitere Einzelheiten in der Datei [LICENSE](LICENSE). Rechtlich verbindlich ist allein der englische Lizenztext.
