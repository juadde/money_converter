[English](README.md) | **Français** | [Deutsch](README.de.md) | [Español](README.es.md) | [Italiano](README.it.md) | [Polski](README.pl.md) | [Română](README.ro.md) | [Lietuvių](README.lt.md)

# Money Converter

Convertisseur de devises basé sur les
[taux de référence de l'euro de la Banque centrale européenne](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.fr.html),
publiés en open data chaque jour ouvré vers 16 h (CET).

Application Flutter : Android, iOS, macOS, web, Windows et Linux avec une seule base de code.

## Obtenir l'appli

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [Appli web](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [Releases GitHub](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows : la version du [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) est signée ; le zip des releases GitHub ne l'est pas (Windows SmartScreen peut demander une confirmation).

## Fonctionnalités

- Conversion en direct pendant la saisie, entre l'euro et toutes les devises publiées par la Banque centrale européenne.
- Devises liées à l'euro (francs CFA et CFP, escudo cap-verdien, franc comorien, mark convertible de Bosnie-Herzégovine, dobra) et som kirghize au taux officiel de sa banque centrale.
- Recherche par code ou par nom, inversion de la paire, devises récentes en tête, un appui sur le résultat le copie.
- Liens vers une conversion (`?from=EUR&to=JPY&amount=50`) à partager ou à mettre en favori.
- Taux du jour et graphique de la dernière semaine, du dernier mois ou des trois derniers mois.
- Fonctionne hors ligne avec les derniers taux enregistrés.
- 8 langues, thème clair et sombre ; ni publicité, ni compte, ni pistage.

## D'où viennent les taux

Chaque jour ouvré vers 16 h (heure de Paris), la Banque centrale européenne publie ses taux de référence de l'euro. L'appli les télécharge auprès de la BCE, ou d'une copie sur le site du projet quand la BCE ne répond pas, et garde les derniers pour fonctionner hors ligne. Une devise que la BCE ne publie pas prend le taux officiel de la banque centrale de son pays : aujourd'hui le som kirghize, de la Banque nationale de la République kirghize. [Politique de confidentialité](https://juadde.github.io/money_converter/privacy.html).

## Développement

Les dossiers `android/`, `ios/`, `macos/`, `web/`, `windows/` et `linux/` ne sont pas versionnés : un script les génère avec `flutter create` et y applique les réglages nécessaires (permission Internet, nom de l'appli, icônes).

```sh
bash tool/bootstrap_platforms.sh
flutter pub get
flutter test
flutter run
```

Pour la version web en local, il faut un `rates.json` à côté de l'appli, ou une URL de secours :

```sh
python3 tool/ecb_to_json.py --output web/rates.json
flutter run -d chrome
```

## Sécurité

Vous avez trouvé un problème de sécurité ? N'ouvrez pas de ticket public : signalez-le en privé sur GitHub avec [Security → Report a vulnerability](https://github.com/juadde/money_converter/security/advisories/new), en indiquant la version et la plateforme concernées, les étapes pour le reproduire et l'impact que vous voyez. Vous recevez une réponse sous 7 jours et une analyse sous 30 jours, et vous êtes crédité dans l'avis de sécurité, sauf si vous préférez ne pas l'être. Merci de laisser le temps de publier un correctif avant de le rendre public. Versions prises en charge et périmètre : [SECURITY.md](SECURITY.md) (en anglais).

Chaque fichier de release a une attestation de provenance et une attestation SBOM : `gh attestation verify <fichier> -R juadde/money_converter`.

## Maintenance

Construction, publication et mise en place du projet (intégration continue, stores, canaux de publication) : [docs/MAINTAINING.md](docs/MAINTAINING.md) (en anglais).

## Licence

Copyright (C) 2026 Julien Addé

Ce programme est un logiciel libre : vous pouvez le redistribuer et/ou le modifier selon les termes de la licence publique générale GNU (GPL) telle que publiée par la Free Software Foundation, soit la version 3 de la licence, soit (à votre choix) toute version ultérieure (`GPL-3.0-or-later`).

Ce programme est distribué dans l'espoir qu'il sera utile, mais SANS AUCUNE GARANTIE, sans même la garantie implicite de COMMERCIALISATION ou d'ADÉQUATION À UN USAGE PARTICULIER. Voir le fichier [LICENSE](LICENSE) pour plus de détails. Seul le texte anglais de la licence fait foi.
