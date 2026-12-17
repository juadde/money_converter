[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | [Español](README.es.md) | **Italiano** | [Polski](README.pl.md) | [Română](README.ro.md) | [Lietuvių](README.lt.md)

# Money Converter

Convertitore di valute basato sui
[tassi di cambio di riferimento dell'euro della Banca centrale europea](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.it.html),
pubblicati come open data ogni giorno lavorativo verso le 16:00 (CET).

App Flutter: Android, iOS, macOS, web, Windows e Linux con un unico codice sorgente.

## Scaricare l'app

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [App web](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [Release GitHub](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows: la versione del [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) è firmata; lo zip delle release GitHub no (Windows SmartScreen può chiedere una conferma).

## Funzionalità

- Conversione in tempo reale durante la digitazione, tra l'euro e tutte le valute pubblicate dalla Banca centrale europea.
- Valute ancorate all'euro (franchi CFA e CFP, escudo capoverdiano, franco delle Comore, marco convertibile della Bosnia-Erzegovina, dobra) e il som kirghiso al tasso ufficiale della sua banca centrale.
- Ricerca per codice o per nome, scambio della coppia, valute recenti in cima, un tocco sul risultato lo copia.
- Link a una conversione (`?from=EUR&to=JPY&amount=50`) da condividere o salvare.
- Tassi del giorno e grafico dell'ultima settimana, dell'ultimo mese o degli ultimi tre mesi.
- Funziona offline con gli ultimi tassi salvati.
- 8 lingue, tema chiaro e scuro; niente pubblicità, account o tracciamento.

## Da dove vengono i tassi

Ogni giorno lavorativo verso le 16:00 CET, la Banca centrale europea pubblica i suoi tassi di riferimento dell'euro. L'app li scarica dalla BCE, o da una copia sul sito del progetto quando la BCE non risponde, e conserva gli ultimi per funzionare offline. Una valuta che la BCE non pubblica prende il tasso ufficiale della banca centrale del suo paese: oggi il som kirghiso, dalla Banca nazionale della Repubblica del Kirghizistan. [Informativa sulla privacy](https://juadde.github.io/money_converter/privacy.html).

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

## Sicurezza

Hai trovato un problema di sicurezza? Non aprire una issue pubblica: segnalalo in privato su GitHub con [Security → Report a vulnerability](https://github.com/juadde/money_converter/security/advisories/new), indicando la versione e la piattaforma interessate, i passaggi per riprodurlo e l'impatto che vedi. Riceverai una risposta entro 7 giorni e una valutazione entro 30 giorni, e sarai citato nell'avviso di sicurezza, a meno che tu non preferisca di no. Lascia il tempo di pubblicare una correzione prima di renderlo pubblico. Versioni supportate e ambito: [SECURITY.md](SECURITY.md) (in inglese).

Ogni file di release ha un'attestazione di provenienza e un'attestazione SBOM: `gh attestation verify <file> -R juadde/money_converter`.

## Manutenzione

Come il progetto viene compilato, pubblicato e configurato (integrazione continua, store, canali di rilascio): [docs/MAINTAINING.md](docs/MAINTAINING.md) (in inglese).

## Licenza

Copyright (C) 2026 Julien Addé

Questo programma è software libero: è possibile ridistribuirlo e/o modificarlo secondo i termini della GNU General Public License pubblicata dalla Free Software Foundation, nella versione 3 della licenza o (a propria scelta) in qualsiasi versione successiva (`GPL-3.0-or-later`).

Questo programma è distribuito nella speranza che sia utile, ma SENZA ALCUNA GARANZIA, nemmeno la garanzia implicita di COMMERCIABILITÀ o IDONEITÀ PER UN PARTICOLARE SCOPO. Vedere il file [LICENSE](LICENSE) per maggiori dettagli. Fa fede solo il testo inglese della licenza.
