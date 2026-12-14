[English](README.md) | **Français** | [Deutsch](README.de.md) | [Español](README.es.md) | [Italiano](README.it.md) | [Polski](README.pl.md) | [Română](README.ro.md) | [Lietuvių](README.lt.md)

# Money Converter

Convertisseur de devises basé sur les
[taux de référence de l'euro de la Banque centrale européenne](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.fr.html),
publiés en open data chaque jour ouvré vers 16 h (CET).

Application Flutter : Android, iOS, macOS, web, Windows et Linux avec une seule base de code.

## Obtenir l'appli

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [Appli web](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [Releases GitHub](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows : voir la [Code signing policy](CODE_SIGNING.md) (politique de signature).

## Fonctionnalités

- Conversion en direct pendant la frappe, entre toutes les devises publiées par la BCE (plus l'euro).
- Devises à parité fixe avec l'euro, que la BCE ne publie pas : escudo cap-verdien (CVE), francs CFA (XOF, XAF), franc comorien (KMF), franc pacifique (XPF), mark convertible bosnien (BAM) et dobra (STN). Leurs taux viennent de la parité officielle et des taux BCE du jour (`lib/models/euro_pegs.dart`).
- Som kirghize (KGS), que la BCE ne publie pas non plus et qui n'est pas lié à l'euro : taux officiel de la Banque nationale de la République kirghize (`lib/models/nbkr.dart`).
- Inversion de la paire, recherche de devise par code ou par nom.
- Devises récentes en tête de liste, montant aussi converti dans chacune, et copie du résultat d'un appui.
- Montants saisis avec séparateurs de milliers (1 000 ou 1.000) compris ; devises sans centimes (JPY, KRW, francs CFA…) affichées sans décimales.
- Liens vers une conversion (`?from=EUR&to=JPY&amount=50`) : l'app en copie un pour le partager ; l'app web s'ouvre dessus et tient son adresse à jour.
- Taux du jour et graphique des valeurs passées (1 semaine, 1 mois, 3 mois) ; toucher le graphique affiche la valeur d'un jour.
- Fonctionne hors ligne avec les derniers taux enregistrés.
- Drapeaux en SVG (paquet `country_flags`), visibles sur toutes les plateformes, y compris Windows et Linux.
- Anglais, français, allemand, espagnol, italien, polonais, roumain et lituanien : langue de l'appareil par défaut (anglais si elle n'est pas traduite), modifiable dans l'appli et mémorisée ; thème clair et sombre.

Règles de confidentialité (exigées par les boutiques) : `site/privacy.html`, publiées sur https://juadde.github.io/money_converter/privacy.html.

## D'où viennent les taux

1. **BCE en direct** : `eurofxref-hist-90d.xml` (90 jours, donc le taux du jour et l'historique en une requête).
2. **Secours** : `rates.json`, une copie JSON du même fichier, régénérée par le workflow `Scheduled` et servie par GitHub Pages à côté de l'appli web.
3. **Cache local** : la dernière réponse, réutilisée pendant une heure puis en dernier recours si le réseau est indisponible.

Le serveur de la BCE n'envoie pas d'en-tête CORS : un navigateur ne peut pas lire son XML. La version web utilise donc directement `rates.json` (même origine).

**Som kirghize** : le workflow `Scheduled` déploie aussi `nbkr.json` (même format que `rates.json`), la valeur de l'euro en soms jour par jour selon la NBKR : son historique `dailyeng.xls` (100 derniers jours) et son tableau du jour `daily.xml` (le taux le plus récent). Chaque taux est daté du jour où il s'applique. Chaque build, web compris, ajoute le KGS de `nbkr.json` à chaque jour des taux qu'il charge, avec le taux en vigueur ce jour-là (`tool/nbkr_to_json.py`, `withCurrenciesFrom`). Si `nbkr.json` ne se télécharge pas, le KGS vient du cache, et les taux de la BCE se chargent quand même. L'appli elle-même ne contacte jamais la NBKR.

L'URL de secours se change à la compilation :

```sh
flutter run --dart-define=RATES_FALLBACK_URL=https://exemple.org/rates.json
```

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

## Icône

L'icône (billet vert) est dessinée en SVG dans `assets/icon/`. Après modification, régénérer les PNG puis les icônes des plateformes :

```sh
rsvg-convert -w 1024 -h 1024 assets/icon/bill.svg -o assets/icon/icon.png
rsvg-convert -w 1024 -h 1024 assets/icon/bill_foreground.svg -o assets/icon/icon_foreground.png
dart run flutter_launcher_icons
```

## Organisation du code

| Dossier | Contenu |
| --- | --- |
| `lib/models` | Taux d'un jour, instantané, historique d'une paire, parités avec l'euro |
| `lib/data` | Lecture du XML BCE et du JSON, sources HTTP, cache, dépôt avec repli, liens vers une conversion |
| `lib/state` | Providers Riverpod (taux, paire, montant, langue et devises récentes mémorisés) |
| `lib/ui` | Écran principal, sélecteur de devise, graphique, drapeaux |
| `lib/l10n` | Textes dans les 8 langues |
| `screenshots` | Génération des captures pour les boutiques |
| `fastlane/metadata/android` | Fiche Google Play dans les 8 langues |
| `site` | Page des règles de confidentialité |
| `tool` | Génération des plateformes, conversion XML BCE vers JSON, images et contrôles des boutiques |
| `assets/icon` | Icône de l'appli (sources SVG et PNG 1024 px) |

## Intégration et déploiement continus

- **Pipeline** (`.github/workflows/ci.yml`), à chaque PR, à chaque push sur `main`, et à la main depuis l'onglet Actions (en choisissant quoi publier). En parallèle : vérifications (analyse, tests avec leur couverture dans le résumé du run, tests unitaires des scripts de `tool/`, fiche du store, paquets Dart et GitHub Actions à jour), analyse des vulnérabilités, et chaque build une seule fois : APK et App Bundle Android, zip et MSIX Windows, tar.gz, snap et paquets .deb, .rpm et Arch Linux, zip macOS, `.ipa` iOS non signé, appli web, captures des stores. Ensuite, hors pull requests et seulement si tout est passé : la pré-release GitHub `v<version>-<build>`, l'appli web sous `/edge/` sur GitHub Pages, et le niveau edge de chaque store une fois activé (tests internes Google Play, `edge` du Snap Store). Un seul numéro de build pour toutes les plateformes : le numéro de run de ce workflow.
- **Promote** (`.github/workflows/promote.yml`) : fait passer un de ces builds en tests fermés, en tests ouverts ou en production, store par store, et le marque d'un tag (voir « Canaux de publication »).
- **Scheduled** (`.github/workflows/scheduled.yml`) : chaque jour ouvré après la publication de la BCE, le site est redéployé avec un `rates.json` à jour, sans rien construire : les applis web viennent des releases GitHub.
- **Security** (`.github/workflows/security.yml`) : analyse des vulnérabilités, chaque lundi et à la main ; le pipeline la lance aussi à chaque PR et push.
- Éléments partagés : `.github/actions/` (installation de Flutter, clé d'importation Android, tickets des stores) et le workflow réutilisable `reusable-pages.yml` (le site GitHub Pages).
- Un envoi à un store qui demande une intervention (soumission Microsoft Store encore en attente, changements Google Play à envoyer en examen) ne fait pas échouer le run : il ouvre un ticket GitHub avec l'étiquette `store:<store>`, ce qui envoie un e-mail au propriétaire du dépôt, et la publication suivante sur ce store le ferme.

### Réglages à faire une fois sur GitHub

- **Pages** : Settings → Pages → Source : « GitHub Actions ». Sur un dépôt privé, Pages demande une offre payante ; sinon il faut rendre le dépôt public. Pour faire monter l'appli web avec un tag, autoriser aussi les tags `web/*/v*` dans Settings → Environments → `github-pages` → Deployment branches and tags.
- **Android** : l'APK des releases GitHub est signé avec la clé d'importation ; il ne peut donc pas mettre à jour une version installée depuis Google Play (la désinstaller d'abord). Les builds du Play Store sont signés avec la clé d'importation (voir ci-dessous).
- **macOS et iOS** : les releases GitHub contiennent une appli macOS (signée ad hoc mais non notariée : macOS demande une confirmation la première fois) et un `.ipa` iOS non signé, installable seulement avec un outil de sideloading qui le signe avec son propre compte Apple. L'App Store, TestFlight ou une appli macOS notariée demanderaient un compte Apple Developer et ses certificats en secrets.

## Sécurité et SBOM

Pour signaler une vulnérabilité, voir [SECURITY.md](SECURITY.md) (rapport privé sur GitHub, pas de ticket public).

- **SBOM** : chaque build a sa nomenclature logicielle au format SPDX, produite par [Syft](https://github.com/anchore/syft) (paquets Dart et Flutter de `pubspec.lock`, et composants trouvés dans le build). Les releases GitHub en ont une par fichier (`<fichier>.spdx.json`) ; l'application web publie la sienne sur [sbom.spdx.json](https://juadde.github.io/money_converter/sbom.spdx.json) ; les builds des stores la gardent en artefact du run.
- **Attestations** : les fichiers des releases ont une attestation de provenance du build et une attestation de SBOM, signées avec Sigstore. Pour vérifier un fichier : `gh attestation verify money-converter-android.apk -R juadde/money_converter`.
- **Analyse des vulnérabilités** : le job `Security` du pipeline analyse le SBOM avec [Grype](https://github.com/anchore/grype). Une pull request échoue en cas de vulnérabilité haute ou critique qui a un correctif. Sur `main` et chaque lundi, tous les résultats vont dans l'onglet Security (Code scanning), et les dépendances dans le graphe de dépendances.
- **Dependabot** (`.github/dependabot.yml`) : chaque lundi, une pull request pour les paquets Dart et une pour les GitHub Actions ; les mises à jour de sécurité tout de suite.

Réglage à faire une fois : Settings → Code security → activer « Private vulnerability reporting », « Dependabot alerts » et « Dependabot security updates ».

## Play Store

Le pipeline construit un Android App Bundle (`.aab`) signé avec la clé d'importation et l'envoie avec ses nouveautés en tests internes Google Play avec [fastlane](https://docs.fastlane.tools/actions/upload_to_play_store/). Le workflow `Promote` fait ensuite passer ce même build en test fermé, en test ouvert puis en production, cette dernière avec la fiche complète : textes, icône, image de présentation et captures (voir « Canaux de publication »). Le `versionCode` est le numéro de run du workflow, il augmente donc à chaque envoi. L'identifiant de l'app est `com.juadde.moneyconverter` ; il ne peut plus changer une fois l'app créée sur Google Play.

| Déclencheur | Ce qui se passe |
| --- | --- |
| Push sur `main` | Rien tant que la variable `PLAY_STORE_ENABLED` ne vaut pas `true` ; ensuite, envoi en tests internes (edge), sans la fiche |
| Lancement manuel (onglet Actions) | Build et envoi en tests internes ; sans compte de service, le bundle est seulement disponible en artefact du run |
| Workflow `Promote` | Test fermé, test ouvert, production (voir « Canaux de publication ») |
| Pull request | Build signé avec une clé jetable, rien n'est envoyé |

Si Google Play refuse d'envoyer automatiquement les changements en examen (app soumise à examen, publication gérée, changements en attente dans la Play Console), la version est envoyée sans être soumise à l'examen et un ticket demande de cliquer sur « Envoyer pour examen » dans la Play Console (`tool/play_publish.sh`, `tool/play_release.py`).

### Fiche du Play Store

Toute la fiche est dans le dépôt et publiée avec chaque mise en production, pour les 8 langues (`fastlane/metadata/android/<langue>/`) :

| Fichier | Contenu | Limite |
| --- | --- | --- |
| `title.txt` | Nom de l'appli | 30 caractères |
| `short_description.txt` | Description courte | 80 caractères |
| `full_description.txt` | Description complète | 4 000 caractères |
| `changelogs/default.txt` | Nouveautés de la version (« What's new ») | 500 caractères |
| `images/icon.png`, `images/featureGraphic.png` | Icône 512 px et image de présentation 1024 × 500 (`tool/store_graphics.py`) | |
| `images/phoneScreenshots/` | 4 captures 1080 × 1920, **générées** à chaque publication par `screenshots/screenshots_test.dart` avec les taux BCE du jour | |

`tool/check_store_metadata.py` vérifie les limites (lancé par la CI). Pour voir les captures en local :

```sh
python3 tool/ecb_to_json.py --output screenshots/rates.json
flutter test --update-goldens screenshots/
```

### Mise en place (une seule fois)

1. **Clé d'importation.** Sur votre ordinateur (Java installé) :

   ```sh
   keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
     -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 upload-keystore.jks   # macOS : base64 -i upload-keystore.jks
   ```

   Gardez le fichier `.jks` et ses mots de passe en lieu sûr, hors du dépôt. Évitez les antislashs dans les mots de passe.

2. **Secrets GitHub** (Settings → Secrets and variables → Actions → Secrets) :
   `ANDROID_KEYSTORE_BASE64` (sortie de `base64`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` (facultatif s'il est identique au mot de passe du keystore). Variable (pas un secret) : `ANDROID_KEY_ALIAS` (`upload`) ; elle n'est pas sensible, et en secret GitHub masquerait ce mot partout dans les logs.

3. **Appli dans la Play Console** : créer l'appli, remplir la fiche et les questionnaires (contenu, confidentialité…), puis activer la signature des applis par Google Play.

4. **Premier envoi à la main** (exigé par Google) : lancer le workflow `Pipeline` depuis l'onglet Actions, télécharger l'artefact `android` (`money-converter-android.aab`), puis l'importer dans la Play Console sur la piste « Tests internes ».

5. **Compte de service** pour les envois automatiques : dans Google Cloud, créer un compte de service et une clé JSON, activer l'API Google Play Android Developer, puis inviter l'adresse du compte de service dans la Play Console (Utilisateurs et autorisations) avec le droit de publier sur les pistes de test et en production. Ajouter le contenu du JSON dans le secret `PLAY_SERVICE_ACCOUNT_JSON`.

6. **Activer les envois automatiques** (Settings → Secrets and variables → Actions → Variables) :
   - `PLAY_STORE_ENABLED` = `true`
   - `PLAY_RELEASE_STATUS` (facultatif) : `completed` par défaut ; mettre `draft` tant que l'appli n'a jamais été publiée, sinon Google refuse l'envoi.

### Bon à savoir

- Sur un compte développeur personnel créé après le 13 novembre 2023, Google exige un test fermé avec au moins 12 testeurs inscrits pendant 14 jours d'affilée avant d'ouvrir la production. Les tests internes ne comptent pas : faites passer les builds au niveau `alpha` (piste de test fermé) pour ce test fermé.
- **« Signé avec la mauvaise clé » dans la Play Console** : comparer les empreintes de votre keystore, affichées sur votre ordinateur par `keytool -list -v -keystore upload-keystore.jks -alias upload` (les journaux des runs sont publics et ne les montrent jamais), avec Play Console → Tester et publier → Intégrité de l'appli → Certificat de clé d'importation. N'importer que les artefacts `android` : les `android-dry-run` viennent des pull requests et sont signés avec une clé jetable. Si la clé enregistrée chez Google n'est pas la vôtre, y demander une réinitialisation de la clé d'importation avec le certificat exporté par `keytool -export -rfc -keystore upload-keystore.jks -alias upload -file upload_certificate.pem`.

## Windows et Linux

Le workflow `Pipeline` construit, à chaque push sur `main` (ou à la main depuis l'onglet Actions) :

- **Linux** : un snap (`money-converter`, base `core24`, extension GNOME), plus des paquets `.deb`, `.rpm` et Arch Linux (`.pkg.tar.zst`) faits avec [nFPM](https://nfpm.goreleaser.com/) depuis `linux/packaging/` et joints à chaque release GitHub (l'appli dans `/usr/lib/money-converter`, une commande `money-converter` et une entrée de menu ; le `.deb` est installé et vérifié dans le pipeline) ;
- **Windows** : un paquet MSIX pour le Microsoft Store.

Les deux paquets sont toujours disponibles en artefacts du run. La publication suit la même logique que pour le Play Store :

| Déclencheur | Snap Store | Microsoft Store |
| --- | --- | --- |
| Push sur `main` | Si la variable `SNAP_STORE_ENABLED` vaut `true` : canal `edge` | Jamais : pas d'edge sur le Microsoft Store (voir « Canaux de publication ») |
| Lancement manuel (onglet Actions) | Si les identifiants sont configurés : canal `edge` | Jamais |
| Workflow `Promote` | `beta`, `candidate`, `stable` | Version d'évaluation, déploiement progressif, production |
| Pull request | Jamais (build seulement) | Jamais (build seulement) |

### Snap Store (une seule fois)

1. Créer un compte sur [snapcraft.io](https://snapcraft.io) et réserver le nom : `snapcraft register money-converter`. Si le nom est pris, en choisir un autre et le changer dans `snap/snapcraft.yaml` (champ `name`, nom de l'appli et nom du fichier `.desktop` dans `snap/gui/`).
2. Générer des identifiants pour la CI :

   ```sh
   snapcraft export-login --snaps=money-converter --acls=package_access,package_push,package_update,package_release -
   ```

3. Mettre la sortie dans le secret `SNAPCRAFT_STORE_CREDENTIALS`.
4. Activer les publications automatiques : variable `SNAP_STORE_ENABLED` = `true`.
5. Le pipeline ne publie que sur `edge` ; `beta`, `candidate` et `stable` passent par le workflow `Promote` (voir « Canaux de publication »).
6. Fiche : le pipeline met dans chaque snap les textes anglais (résumé et description de la fiche Google Play), l'icône, la licence et les liens (`tool/snap_metadata.py`), et le store les applique quand une révision est publiée sur `stable` : vérifier que « Update metadata on release » est activé sur la page de fiche du snap. Le Snap Store n'a pas d'API pour les captures : quand elles changent, importer à la main celles de l'artefact `snap-listing-…` (captures et bannière 1920 × 640 `store/snap/banner.png`).

### Microsoft Store (une seule fois)

1. Avoir un compte développeur dans [Partner Center](https://partner.microsoft.com/dashboard) et y réserver le nom de l'appli.
2. Dans la page de l'appli, « Identité du produit », recopier dans les **variables** GitHub :
   - `MSSTORE_IDENTITY_NAME` (Package/Identity/Name)
   - `MSSTORE_PUBLISHER` (Package/Identity/Publisher, de la forme `CN=…`)
   - `MSSTORE_PUBLISHER_DISPLAY_NAME` (Package/Properties/PublisherDisplayName)
   - `MSSTORE_PRODUCT_ID` (Store ID, 12 caractères)
3. Faire la **première soumission à la main** (exigé par Microsoft) : lancer le workflow `Pipeline`, télécharger l'artefact `windows` (`money-converter-windows-x64.msix`) et l'importer dans une soumission Partner Center, avec la fiche, les captures et la classification d'âge. L'artefact `windows-store-listing-…` du même run contient toute la fiche pour les 8 langues (textes, captures 1920 × 1080, logos) : le dézipper et importer le dossier `msstore-listing` dans Fiches du Store → Importer la fiche. Il est produit par `tool/msstore_listing.py` à partir des textes de Google Play et de `store/windows/listing_template.csv` (le modèle exporté depuis Partner Center).
4. Associer un annuaire Microsoft Entra ID (Azure AD) au compte Partner Center, y créer une application avec le rôle « Manager », puis mettre dans les **secrets** GitHub : `PARTNER_CENTER_TENANT_ID`, `PARTNER_CENTER_CLIENT_ID`, `PARTNER_CENTER_CLIENT_SECRET`.

La production passe par le workflow `Promote` (niveau `prod`) : une nouvelle soumission (version `2.0.<build>.0`) avec toute la fiche des 8 langues : textes, nouveautés, fonctionnalités, termes de recherche, captures et logos de ce build (`tool/msstore_submit.py`, API de soumission du Microsoft Store). Si une soumission est encore en attente (en certification, en cours de publication, ou brouillon ouvert dans Partner Center), rien n'est envoyé et un ticket est ouvert : le Store n'accepte qu'une soumission en attente.

**Tests fermés et ouverts (versions d'évaluation de package).** Une fois l'app publiée, Partner Center → l'app → Versions d'évaluation de package (« Package flights ») permet d'en créer pour des groupes d'utilisateurs connus (adresses de compte Microsoft des testeurs). Mettre le nom de celle du test fermé tel qu'affiché dans Partner Center (par exemple `Tests fermés`), ou son identifiant, dans la variable `MSSTORE_ALPHA_FLIGHT_ID`. Le workflow `Promote` envoie alors le paquet d'un build à la version d'évaluation de son niveau (le paquet seulement : elles n'ont pas de fiche). Les testeurs d'un groupe reçoivent cette version par le Store ; les autres gardent celle de production. À la création d'un flight, Partner Center ouvre une soumission en brouillon que l'API ne peut pas remplacer : chargez-y une fois le MSIX d'un build (artefact `windows` de son run `Pipeline`) et soumettez-la ; les promotions suivantes passent par le pipeline (d'ici là, Promote ouvre une issue avec le lien vers ce brouillon). Ne supprimez pas ce premier brouillon : le flight part avec lui. Un brouillon laissé par le pipeline lui-même est remplacé.

## Canaux de publication

Chaque store a quatre niveaux. `main` alimente edge à chaque push ; le workflow `Promote` (`.github/workflows/promote.yml`) fait monter un build dans les niveaux suivants. Il ne construit rien : chaque niveau reçoit le build même qui est passé par les précédents.

| Niveau | Comment | GitHub (`github`) | Google Play (`play`) | Microsoft Store (`msstore`) | Snap Store (`snap`) | Appli web (`web`) |
| --- | --- | --- | --- | --- | --- | --- |
| edge | Chaque push sur `main` | Pré-release `v<version>-<build>`, titre finissant par `· edge` | Tests internes | — | `edge` | `/edge/` |
| alpha : tests fermés | Tag `<store>/alpha/…` | Pré-release, titre finissant par `· alpha` | Test fermé (piste `alpha`) | Version d'évaluation `MSSTORE_ALPHA_FLIGHT_ID` | `beta` | `/alpha/` |
| preprod : tests ouverts | Tag `<store>/preprod/…` | Pré-release, titre finissant par `· preprod` | Test ouvert (piste `beta`) | Production pour 50 % des clients, avec la fiche | `candidate` | `/preprod/` |
| prod | Tag `<store>/prod/…` | Dernière release | Production, avec la fiche | Soumission de production, avec la fiche | `stable` | Racine du site |

- **Pas d'edge sur le Microsoft Store** : chaque soumission passe en certification (de quelques heures à quelques jours) et une seule peut être en attente, donc une soumission à chaque push serait le plus souvent refusée. Le Store n'a pas non plus de bêta publique : preprod y est une soumission de production proposée à une partie des clients (déploiement progressif, `MSSTORE_PREPROD_ROLLOUT` %, 50 par défaut), avec la fiche ; prod la finalise pour tous les clients quand c'est le même build, sans nouvelle certification.
- **Fiches** : Google Play et le Microsoft Store ont une seule fiche pour tous les canaux, donc les textes et captures d'un build ne partent qu'avec prod (dès preprod sur le Microsoft Store) ; les canaux de test reçoivent ses nouveautés.
- **Les canaux Snap suivent vers le bas** : les canaux Snap sont indépendants, donc une promotion publie aussi la révision dans chaque canal inférieur (jusqu'à `edge`) qui contient un build plus ancien ; un canal inférieur qui a un build plus récent le garde. Sans ça, quelqu'un abonné à `beta` resterait sur un build plus vieux que `stable`. Les testeurs Google Play reçoivent déjà la version la plus élevée des pistes auxquelles ils ont accès, et l'appli web fait de même avec ses adresses.

Deux façons de faire monter un build :

- **Avec un tag** sur le commit du build, un par store : `git tag play/alpha/v2.1.0-95 v2.1.0-95 && git push origin play/alpha/v2.1.0-95`.
- **À la main** : Actions → Promote → Run workflow, choisir le build (`latest`, ou un tag de release comme `v2.1.0-95`), le niveau et les stores. Le workflow crée alors les tags `<store>/<niveau>/<tag de release>`.

Où est chaque build : les tags (`git tag -l '*/prod/*'` pour la production, `git tag -l 'play/*'` pour un store, les plus récents en dernier), la section « Channels » ajoutée à chaque release GitHub, et les Deployments du dépôt (un environnement par store et par niveau : `play-edge`, `play-alpha`, …, `snap-prod`). Seuls les builds dont le pipeline a publié une release GitHub peuvent monter, dans les 90 jours (durée de conservation des artefacts de fiche). Variable facultative : `PLAY_PRODUCTION_ROLLOUT` (par exemple `0.2`) pour un déploiement progressif en production sur Google Play. Appli web : `https://juadde.github.io/money_converter/` sert la prod, `/preprod/` et `/alpha/` les tests ouverts et fermés, `/edge/` le dernier build de `main`. Chaque adresse sert le build le plus récent promu à son niveau ou à un niveau supérieur (tags `web/<niveau>/…` ; pour revenir en arrière, supprimer les tags plus récents), et le build edge jusqu'à une première promotion ; toutes reçoivent les taux BCE du jour chaque jour ouvré.

**GitHub App de publication** (tags des promotions) : GitHub refuse au jeton du workflow un tag sur un commit dont les workflows diffèrent de ceux de `main` ; promouvoir un build plus ancien que la dernière modification d'un workflow échouerait donc. Les tags sont créés avec le jeton d'une GitHub App à vous : Settings → Developer settings → GitHub Apps → New GitHub App (webhook désactivé, installable sur ce compte seulement), Repository permissions **Contents** et **Workflows** en « Read and write » ; dans Credentials → Key pairs, générez une clé privée ; installez l'app sur ce dépôt. Ensuite la variable `RELEASE_APP_CLIENT_ID` (le Client ID de l'app) et le secret `RELEASE_APP_PRIVATE_KEY` (le fichier `.pem` entier). Un tag poussé par cette app ne relance pas de promotion.

**AUR** (`aur`, prod seulement) : le paquet `money-converter-bin`, une recette qui installe le tar.gz Linux de la release comme les paquets ci-dessus, est mis à jour sur l'AUR par le workflow `Promote` à chaque mise en production ; le pipeline le construit et l'installe déjà sur Arch Linux. Configuration, une fois : un compte sur aur.archlinux.org avec une clé SSH publique dédiée, la clé privée dans le secret `AUR_SSH_PRIVATE_KEY`, et les variables `AUR_USERNAME` et `AUR_EMAIL`, utilisées pour les commits AUR et la ligne Maintainer. Le premier envoi crée le paquet.

**Chocolatey** (`choco`, prod uniquement) : le paquet `money-converter` (`choco/`, `tool/choco_package.py`), dont le script d'installation télécharge le zip Windows de la release et vérifie son SHA-256, est envoyé au dépôt communautaire Chocolatey par le workflow `Promote` à chaque mise en production (version `<version>.<build>`, par exemple 2.2.2.153) ; le pipeline l'installe et le désinstalle déjà sous Windows. Chaque version passe par la modération du dépôt communautaire avant d'arriver chez les utilisateurs (la première est relue par une personne, ce qui peut prendre des jours). Mise en place, une fois : un compte sur community.chocolatey.org, sa clé d'API dans le secret `CHOCOLATEY_API_KEY`, et la variable `CHOCOLATEY_USERNAME` si le compte n'est pas `juadde` (propriétaire du paquet).

**Confirmation avant la production** (conseillé) : dans Settings → Environments, pour chacun de `github-prod`, `play-prod`, `msstore-prod`, `snap-prod`, `aur-prod` et `choco-prod` (créez-les avec ces noms si le premier run ne l'a pas encore fait ; cela marche aussi pour ceux de preprod) :

- **Required reviewers** : ajoutez-vous, en laissant « Prevent self-review » décoché. Le job du store attend alors que vous cliquiez sur « Review deployments » dans le run (GitHub vous envoie aussi un e-mail).
- **Deployment branches and tags** : « Selected branches and tags », avec la branche `main` (lancement à la main) et les tags de ce store et de ce niveau, par exemple `play/prod/v*` (lancement par tag). Pas de production depuis une autre branche.

## Signature du code Windows

[Code signing policy](CODE_SIGNING.md) (politique de signature). L'appli Windows (`moneyconverter.exe`, dans le zip des releases GitHub et dans le MSIX) sera signée gratuitement par la SignPath Foundation, un programme pour les logiciels open source : **candidature en cours**, l'appli n'est pas encore signée. D'ici là, et sans les réglages ci-dessous, elle est publiée sans signature.

1. Candidater sur [signpath.org](https://signpath.org) avec ce dépôt (licence GPL-3.0). Activer la double authentification sur GitHub et sur SignPath.
2. Une fois accepté, dans SignPath : projet `money_converter`, configuration d'artefact `windows` copiée depuis `store/signpath/artifact-configuration.xml` (seul `moneyconverter.exe` est signé, avec vérification de son nom de produit et de sa version), politique de signature `release-signing` avec approbation manuelle, liée à ce dépôt GitHub comme système de build de confiance.
3. GitHub : secret `SIGNPATH_API_TOKEN` (jeton d'un utilisateur CI autorisé à soumettre), variable `SIGNPATH_ORGANIZATION_ID`. Facultatif : `SIGNPATH_PROJECT_SLUG`, `SIGNPATH_SIGNING_POLICY_SLUG`, `SIGNPATH_ARTIFACT_CONFIGURATION_SLUG` si les noms diffèrent.
4. Chaque demande de signature s'approuve à la main dans SignPath (le job attend jusqu'à 2 heures) ; seuls ces builds sont donc signés : un lancement manuel de `Pipeline` avec **sign-windows**, ou chaque push sur `main` si la variable `SIGNPATH_SIGN_EVERY_BUILD` vaut `true`. Promouvoir le build signé : les notes de release indiquent si le zip est signé.

Once accepted: free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org).

## Licence

Copyright (C) 2026 Julien Addé

Ce programme est un logiciel libre : vous pouvez le redistribuer et/ou le modifier selon les termes de la licence publique générale GNU (GPL) telle que publiée par la Free Software Foundation, soit la version 3 de la licence, soit (à votre choix) toute version ultérieure (`GPL-3.0-or-later`).

Ce programme est distribué dans l'espoir qu'il sera utile, mais SANS AUCUNE GARANTIE, sans même la garantie implicite de COMMERCIALISATION ou d'ADÉQUATION À UN USAGE PARTICULIER. Voir le fichier [LICENSE](LICENSE) pour plus de détails. Seul le texte anglais de la licence fait foi.
