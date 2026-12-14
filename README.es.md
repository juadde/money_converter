[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | **Español** | [Italiano](README.it.md) | [Polski](README.pl.md) | [Română](README.ro.md) | [Lietuvių](README.lt.md)

# Money Converter

Conversor de divisas basado en los
[tipos de cambio de referencia del euro del Banco Central Europeo](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.es.html),
publicados como datos abiertos cada día hábil hacia las 16:00 (CET).

Aplicación Flutter: Android, iOS, macOS, web, Windows y Linux con una única base de código.

## Descargar la app

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [App web](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [Releases de GitHub](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows: ver la [Code signing policy](CODE_SIGNING.md) (política de firma).

## Funciones

- Conversión al instante mientras se escribe, entre todas las divisas publicadas por el BCE (más el euro).
- Divisas con paridad fija con el euro, que el BCE no publica: escudo caboverdiano (CVE), francos CFA (XOF, XAF), franco comorense (KMF), franco CFP (XPF), marco convertible de Bosnia y Herzegovina (BAM) y dobra (STN). Sus tipos se obtienen de la paridad oficial y de los tipos del BCE del día (`lib/models/euro_pegs.dart`).
- Som kirguís (KGS), que el BCE tampoco publica y que no está vinculado al euro: tipo oficial del Banco Nacional de la República Kirguisa (`lib/models/nbkr.dart`).
- Intercambio del par, búsqueda de divisas por código o por nombre.
- Divisas recientes primero en la lista, importe también convertido a cada una, y copia del resultado con un toque.
- Se entienden los importes con separadores de miles (1.000 o 1 000); las divisas sin céntimos (JPY, KRW, francos CFA…) se muestran sin decimales.
- Enlaces a una conversión (`?from=EUR&to=JPY&amount=50`): la app copia uno para compartirlo; la app web se abre con él y mantiene su dirección al día.
- Tipos del día y gráfico de los valores pasados (1 semana, 1 mes, 3 meses); al tocar el gráfico se muestra el valor de un día.
- Funciona sin conexión con los últimos tipos guardados.
- Banderas en SVG (paquete `country_flags`), visibles en todas las plataformas, incluidas Windows y Linux.
- Inglés, francés, alemán, español, italiano, polaco, rumano y lituano: idioma del dispositivo por defecto (inglés si no está traducido), modificable en la app y guardado; tema claro y oscuro.

Política de privacidad (exigida por las tiendas): `site/privacy.html`, publicada en https://juadde.github.io/money_converter/privacy.html.

## De dónde vienen los tipos

1. **BCE, directamente**: `eurofxref-hist-90d.xml` (90 días, es decir, los tipos del día y el historial en una sola petición).
2. **Respaldo**: `rates.json`, una copia JSON del mismo archivo, regenerada por el workflow `Scheduled` y servida por GitHub Pages junto a la app web.
3. **Caché local**: la última respuesta, reutilizada durante una hora y después como último recurso si no hay red.

El servidor del BCE no envía cabecera CORS, así que un navegador no puede leer su XML. Por eso la versión web lee directamente `rates.json` (mismo origen).

**Som kirguís**: el workflow `Scheduled` también publica `nbkr.json` (mismo formato que `rates.json`), el valor del euro en soms día a día según el NBKR: su historial `dailyeng.xls` (últimos 100 días) y su tabla del día `daily.xml` (el tipo más reciente). Cada tipo está fechado el día en que se aplica. Cada build, web incluida, añade el KGS de `nbkr.json` a cada día de los tipos que carga, con el tipo vigente ese día (`tool/nbkr_to_json.py`, `withCurrenciesFrom`). Si `nbkr.json` no se puede descargar, el KGS viene de la caché y los tipos del BCE se cargan igualmente. La app nunca contacta con el NBKR.

La URL de respaldo se puede cambiar al compilar:

```sh
flutter run --dart-define=RATES_FALLBACK_URL=https://example.org/rates.json
```

## Desarrollo

Las carpetas `android/`, `ios/`, `macos/`, `web/`, `windows/` y `linux/` no están versionadas: un script las genera con `flutter create` y aplica los ajustes que necesita la app (permiso de Internet, nombre de la app, iconos).

```sh
bash tool/bootstrap_platforms.sh
flutter pub get
flutter test
flutter run
```

Para ejecutar la versión web en local hace falta un `rates.json` junto a la app, o una URL de respaldo:

```sh
python3 tool/ecb_to_json.py --output web/rates.json
flutter run -d chrome
```

## Icono

El icono (un billete verde) está dibujado en SVG en `assets/icon/`. Tras un cambio, volver a generar los PNG y después los iconos de las plataformas:

```sh
rsvg-convert -w 1024 -h 1024 assets/icon/bill.svg -o assets/icon/icon.png
rsvg-convert -w 1024 -h 1024 assets/icon/bill_foreground.svg -o assets/icon/icon_foreground.png
dart run flutter_launcher_icons
```

## Organización del código

| Carpeta | Contenido |
| --- | --- |
| `lib/models` | Tipos de un día, instantánea, historial de un par, paridades con el euro |
| `lib/data` | Lectura del XML del BCE y del JSON, fuentes HTTP, caché, repositorio con respaldo, enlaces a una conversión |
| `lib/state` | Providers de Riverpod (tipos, par, importe, idioma y divisas recientes guardados) |
| `lib/ui` | Pantalla principal, selector de divisas, gráfico, banderas |
| `lib/l10n` | Textos en los 8 idiomas |
| `screenshots` | Generación de las capturas para las tiendas |
| `fastlane/metadata/android` | Ficha de Google Play en los 8 idiomas |
| `site` | Página de la política de privacidad |
| `tool` | Generación de las plataformas, XML del BCE a JSON, gráficos y comprobaciones de las tiendas |
| `assets/icon` | Icono de la app (fuentes SVG y PNG de 1024 px) |

## Integración y despliegue continuos

- **Pipeline** (`.github/workflows/ci.yml`), en cada PR, cada push a `main` y a mano desde la pestaña Actions (eligiendo qué publicar). En paralelo: comprobaciones (análisis, pruebas con su cobertura en el resumen de la ejecución, pruebas unitarias de los scripts de `tool/`, ficha de la tienda, paquetes Dart y GitHub Actions al día), análisis de vulnerabilidades y cada build una sola vez: APK y App Bundle de Android, zip y MSIX de Windows, tar.gz, snap y paquetes .deb, .rpm y Arch Linux, zip de macOS, `.ipa` de iOS sin firmar, app web, capturas de las tiendas. Después, salvo en pull requests y solo si todo ha pasado: la pre-release de GitHub `v<versión>-<build>`, la app web en `/edge/` de GitHub Pages y el nivel edge de cada tienda una vez activado (pruebas internas de Google Play, `edge` de la Snap Store). Un único número de build para todas las plataformas: el número de ejecución de este workflow.
- **Promote** (`.github/workflows/promote.yml`): pasa uno de esos builds a pruebas cerradas, pruebas abiertas o producción, tienda por tienda, y lo marca con una etiqueta (ver «Canales de publicación»).
- **Scheduled** (`.github/workflows/scheduled.yml`): cada día laborable tras la publicación del BCE, el sitio se vuelve a desplegar con un `rates.json` actualizado, sin compilar nada: las apps web vienen de las releases de GitHub.
- **Security** (`.github/workflows/security.yml`): análisis de vulnerabilidades cada lunes y a mano; el pipeline también lo ejecuta en cada PR y push.
- Piezas compartidas: `.github/actions/` (instalación de Flutter, clave de subida de Android, issues de las tiendas) y el workflow reutilizable `reusable-pages.yml` (el sitio de GitHub Pages).
- Una subida a una tienda que requiere intervención (envío a Microsoft Store aún pendiente, cambios de Google Play por enviar a revisión) no hace fallar la ejecución: abre un issue de GitHub con la etiqueta `store:<tienda>`, que envía un correo al propietario del repositorio, y la siguiente publicación en esa tienda lo cierra.

### Ajustes únicos en GitHub

- **Pages**: Settings → Pages → Source: «GitHub Actions». En un repositorio privado, Pages requiere un plan de pago; si no, el repositorio debe ser público. Para subir la app web de nivel con una etiqueta, permitir también las etiquetas `web/*/v*` en Settings → Environments → `github-pages` → Deployment branches and tags.
- **Android**: el APK de las releases de GitHub está firmado con la clave de subida, así que no puede actualizar una versión instalada desde Google Play (desinstalarla antes). Los builds del Play Store se firman con la clave de subida (ver más abajo).
- **macOS e iOS**: las releases de GitHub incluyen una app de macOS (firmada ad hoc pero no notarizada: macOS pide confirmación la primera vez) y un `.ipa` de iOS sin firmar, que solo se instala con una herramienta de sideloading que lo firme con la propia cuenta de Apple. El App Store, TestFlight o una app de macOS notarizada requerirían una cuenta de Apple Developer y sus certificados como secretos.

## Seguridad y SBOM

Para informar de una vulnerabilidad, ver [SECURITY.md](SECURITY.md) (informe privado en GitHub, sin issue público).

- **SBOM**: cada build tiene su lista de materiales de software en formato SPDX, generada con [Syft](https://github.com/anchore/syft) (paquetes Dart y Flutter de `pubspec.lock` y los componentes encontrados en el build). Las releases de GitHub tienen una por archivo (`<archivo>.spdx.json`); la aplicación web publica la suya en [sbom.spdx.json](https://juadde.github.io/money_converter/sbom.spdx.json); los builds de las tiendas la guardan como artefacto de la ejecución.
- **Atestaciones**: los archivos de las releases tienen una atestación de procedencia del build y una de SBOM, firmadas con Sigstore. Para comprobar un archivo: `gh attestation verify money-converter-android.apk -R juadde/money_converter`.
- **Análisis de vulnerabilidades**: el job `Security` del pipeline analiza el SBOM con [Grype](https://github.com/anchore/grype). Una pull request falla si hay una vulnerabilidad alta o crítica con corrección disponible. En `main` y cada lunes, todos los resultados van a la pestaña Security (Code scanning) y las dependencias al gráfico de dependencias.
- **Dependabot** (`.github/dependabot.yml`): cada lunes, una pull request para los paquetes Dart y otra para las GitHub Actions; las actualizaciones de seguridad, de inmediato.

Ajuste único: Settings → Code security → activar «Private vulnerability reporting», «Dependabot alerts» y «Dependabot security updates».

## Play Store

El pipeline genera un Android App Bundle (`.aab`) firmado con la clave de subida y lo sube con sus novedades a las pruebas internas de Google Play con [fastlane](https://docs.fastlane.tools/actions/upload_to_play_store/). El workflow `Promote` pasa después ese mismo build a prueba cerrada, prueba abierta y producción, esta última con toda la ficha: textos, icono, gráfico de funciones y capturas (ver «Canales de publicación»). El `versionCode` es el número de ejecución del workflow, así que aumenta con cada subida. El ID de la app es `com.juadde.moneyconverter`; ya no puede cambiar una vez que la app existe en Google Play.

| Disparador | Qué ocurre |
| --- | --- |
| Push a `main` | Nada mientras la variable `PLAY_STORE_ENABLED` no sea `true`; después, subida a pruebas internas (edge), sin la ficha |
| Ejecución manual (pestaña Actions) | Build y subida a pruebas internas; sin cuenta de servicio, el bundle solo está disponible como artefacto de la ejecución |
| Workflow `Promote` | Prueba cerrada, prueba abierta, producción (ver «Canales de publicación») |
| Pull request | Build firmado con una clave desechable, no se sube nada |

Si Google Play no acepta enviar los cambios a revisión automáticamente (app sujeta a revisión, publicación gestionada, cambios pendientes en Play Console), la versión se sube sin enviarse a revisión y un issue pide seleccionar «Enviar a revisión» en Play Console (`tool/play_publish.sh`, `tool/play_release.py`).

### Ficha del Play Store

Toda la ficha está en el repositorio y se publica con cada paso a producción, para los 8 idiomas (`fastlane/metadata/android/<idioma>/`):

| Archivo | Contenido | Límite |
| --- | --- | --- |
| `title.txt` | Nombre de la app | 30 caracteres |
| `short_description.txt` | Descripción breve | 80 caracteres |
| `full_description.txt` | Descripción completa | 4000 caracteres |
| `changelogs/default.txt` | Novedades de la versión («What's new») | 500 caracteres |
| `images/icon.png`, `images/featureGraphic.png` | Icono de 512 px y gráfico de funciones de 1024 × 500 (`tool/store_graphics.py`) | |
| `images/phoneScreenshots/` | 4 capturas de 1080 × 1920, **generadas** en cada publicación por `screenshots/screenshots_test.dart` con los tipos del BCE del día | |

`tool/check_store_metadata.py` comprueba los límites (lo ejecuta la CI). Para ver las capturas en local:

```sh
python3 tool/ecb_to_json.py --output screenshots/rates.json
flutter test --update-goldens screenshots/
```

### Configuración (una sola vez)

1. **Clave de subida.** En tu ordenador (con Java instalado):

   ```sh
   keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
     -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 upload-keystore.jks   # macOS: base64 -i upload-keystore.jks
   ```

   Guarda el archivo `.jks` y sus contraseñas en un lugar seguro, fuera del repositorio. Evita las barras invertidas en las contraseñas.

2. **Secretos de GitHub** (Settings → Secrets and variables → Actions → Secrets):
   `ANDROID_KEYSTORE_BASE64` (salida de `base64`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` (opcional si coincide con la contraseña del keystore). Variable (no secreto): `ANDROID_KEY_ALIAS` (`upload`); no es sensible y, como secreto, GitHub ocultaría esa palabra en todos los registros.

3. **App en Play Console**: crear la app, rellenar la ficha y los cuestionarios (contenido, privacidad…) y activar la firma de aplicaciones de Google Play.

4. **Primera subida a mano** (exigida por Google): ejecutar el workflow `Pipeline` desde la pestaña Actions, descargar el artefacto `android` (`money-converter-android.aab`) y subirlo en Play Console al canal «Prueba interna».

5. **Cuenta de servicio** para las subidas automáticas: en Google Cloud, crear una cuenta de servicio y una clave JSON, activar la API Google Play Android Developer e invitar la dirección de la cuenta de servicio en Play Console (Usuarios y permisos) con permiso para publicar en los canales de prueba y en producción. Guardar el contenido del JSON en el secreto `PLAY_SERVICE_ACCOUNT_JSON`.

6. **Activar las subidas automáticas** (Settings → Secrets and variables → Actions → Variables):
   - `PLAY_STORE_ENABLED` = `true`
   - `PLAY_RELEASE_STATUS` (opcional): `completed` por defecto; usar `draft` mientras la app no se haya publicado nunca, si no Google rechaza la subida.

### Conviene saber

- En una cuenta de desarrollador personal creada después del 13 de noviembre de 2023, Google exige una prueba cerrada con al menos 12 testers inscritos durante 14 días seguidos antes de abrir la producción. Las pruebas internas no cuentan: pasa los builds al nivel `alpha` (canal de prueba cerrada) para esta prueba cerrada.
- **«Firmado con una clave incorrecta» en Play Console**: comparar las huellas de tu keystore, que muestra en tu ordenador `keytool -list -v -keystore upload-keystore.jks -alias upload` (los registros de las ejecuciones son públicos y nunca las muestran), con Play Console → Probar y publicar → Integridad de la aplicación → Certificado de la clave de subida. Subir solo los artefactos `android`: los `android-dry-run` vienen de pull requests y están firmados con una clave desechable. Si la clave registrada en Google no es la tuya, solicita allí el restablecimiento de la clave de subida con el certificado exportado por `keytool -export -rfc -keystore upload-keystore.jks -alias upload -file upload_certificate.pem`.

## Windows y Linux

El workflow `Pipeline` genera, en cada push a `main` (o a mano desde la pestaña Actions):

- **Linux**: un snap (`money-converter`, base `core24`, extensión GNOME), además de paquetes `.deb`, `.rpm` y Arch Linux (`.pkg.tar.zst`) hechos con [nFPM](https://nfpm.goreleaser.com/) desde `linux/packaging/` y adjuntos a cada release de GitHub (la app en `/usr/lib/money-converter`, un comando `money-converter` y una entrada de menú; el `.deb` se instala y se comprueba en el pipeline);
- **Windows**: un paquete MSIX para Microsoft Store.

Ambos paquetes están siempre disponibles como artefactos de la ejecución. La publicación sigue la misma lógica que en el Play Store:

| Disparador | Snap Store | Microsoft Store |
| --- | --- | --- |
| Push a `main` | Si la variable `SNAP_STORE_ENABLED` es `true`: canal `edge` | Nunca: no hay edge en Microsoft Store (ver «Canales de publicación») |
| Ejecución manual (pestaña Actions) | Si las credenciales están configuradas: canal `edge` | Nunca |
| Workflow `Promote` | `beta`, `candidate`, `stable` | Paquete piloto, despliegue progresivo, producción |
| Pull request | Nunca (solo build) | Nunca (solo build) |

### Snap Store (una sola vez)

1. Crear una cuenta en [snapcraft.io](https://snapcraft.io) y registrar el nombre: `snapcraft register money-converter`. Si el nombre está ocupado, elegir otro y cambiarlo en `snap/snapcraft.yaml` (campo `name`, nombre de la app y nombre del archivo `.desktop` en `snap/gui/`).
2. Generar credenciales para la CI:

   ```sh
   snapcraft export-login --snaps=money-converter --acls=package_access,package_push,package_update,package_release -
   ```

3. Guardar la salida en el secreto `SNAPCRAFT_STORE_CREDENTIALS`.
4. Activar la publicación automática: variable `SNAP_STORE_ENABLED` = `true`.
5. El pipeline solo publica en `edge`; `beta`, `candidate` y `stable` pasan por el workflow `Promote` (ver «Canales de publicación»).
6. Ficha: el pipeline incluye en cada snap los textos en inglés (resumen y descripción de la ficha de Google Play), el icono, la licencia y los enlaces (`tool/snap_metadata.py`), y la tienda los aplica cuando una revisión se publica en `stable`: comprobar que «Update metadata on release» está activado en la página de la ficha del snap. La Snap Store no tiene API para capturas: cuando cambien, subir a mano las del artefacto `snap-listing-…` (capturas y el banner de 1920 × 640 `store/snap/banner.png`).

### Microsoft Store (una sola vez)

1. Tener una cuenta de desarrollador en [Partner Center](https://partner.microsoft.com/dashboard) y reservar allí el nombre de la app.
2. En la página de la app, «Identidad del producto», copiar en **variables** de GitHub:
   - `MSSTORE_IDENTITY_NAME` (Package/Identity/Name)
   - `MSSTORE_PUBLISHER` (Package/Identity/Publisher, con la forma `CN=…`)
   - `MSSTORE_PUBLISHER_DISPLAY_NAME` (Package/Properties/PublisherDisplayName)
   - `MSSTORE_PRODUCT_ID` (Store ID, 12 caracteres)
3. Hacer el **primer envío a mano** (exigido por Microsoft): ejecutar el workflow `Pipeline`, descargar el artefacto `windows` (`money-converter-windows-x64.msix`) y subirlo en un envío de Partner Center, con la ficha, las capturas y la clasificación por edades. El artefacto `windows-store-listing-…` de la misma ejecución contiene toda la ficha para los 8 idiomas (textos, capturas de escritorio 1920 × 1080, logotipos): descomprimirlo e importar la carpeta `msstore-listing` en Fichas de Store → Importar ficha. Lo genera `tool/msstore_listing.py` a partir de los textos de Google Play y de `store/windows/listing_template.csv` (la plantilla exportada de Partner Center).
4. Asociar un directorio de Microsoft Entra ID (Azure AD) a la cuenta de Partner Center, crear en él una aplicación con el rol «Manager» y guardar en **secretos** de GitHub: `PARTNER_CENTER_TENANT_ID`, `PARTNER_CENTER_CLIENT_ID`, `PARTNER_CENTER_CLIENT_SECRET`.

La producción pasa por el workflow `Promote` (nivel `prod`): un nuevo envío (versión `2.0.<build>.0`) con toda la ficha de los 8 idiomas: textos, novedades, funciones, términos de búsqueda, capturas y logotipos de ese build (`tool/msstore_submit.py`, API de envío de Microsoft Store). Si un envío sigue pendiente (en certificación, publicándose o como borrador abierto en Partner Center), no se envía nada y se abre un issue: la tienda solo acepta un envío pendiente.

**Pruebas cerradas y abiertas (paquetes piloto).** Una vez publicada la app, Partner Center → la app → Paquetes piloto («Package flights») permite crearlos para grupos de usuarios conocidos (direcciones de cuenta Microsoft de los testers). Poner el nombre del piloto de la prueba cerrada tal como aparece en Partner Center (por ejemplo `Tests fermés`), o su ID, en la variable `MSSTORE_ALPHA_FLIGHT_ID`. El workflow `Promote` envía entonces el paquete de un build al piloto de su nivel (solo el paquete: los pilotos no tienen ficha). Los testers de un grupo reciben esa versión desde la tienda; los demás conservan la de producción. Al crear un flight, Partner Center abre un borrador de envío que la API no puede sustituir: suba una vez el MSIX de un build (artefacto `windows` de su ejecución `Pipeline`) y envíelo; las siguientes promociones pasan por el pipeline (hasta entonces, Promote abre una issue con el enlace al borrador). No elimine ese primer borrador: el flight se va con él. Un borrador dejado por el propio pipeline se sustituye.

## Canales de publicación

Cada tienda tiene cuatro niveles. `main` alimenta edge con cada push; el workflow `Promote` (`.github/workflows/promote.yml`) sube un build a los niveles siguientes. No compila nada: cada nivel recibe el mismo build que pasó por los anteriores.

| Nivel | Cómo | GitHub (`github`) | Google Play (`play`) | Microsoft Store (`msstore`) | Snap Store (`snap`) | App web (`web`) |
| --- | --- | --- | --- | --- | --- | --- |
| edge | Cada push a `main` | Pre-release `v<versión>-<build>`, título acabado en `· edge` | Pruebas internas | — | `edge` | `/edge/` |
| alpha: pruebas cerradas | Etiqueta `<store>/alpha/…` | Pre-release, título acabado en `· alpha` | Prueba cerrada (canal `alpha`) | Paquete piloto `MSSTORE_ALPHA_FLIGHT_ID` | `beta` | `/alpha/` |
| preprod: pruebas abiertas | Etiqueta `<store>/preprod/…` | Pre-release, título acabado en `· preprod` | Prueba abierta (canal `beta`) | Producción para el 50 % de los clientes, con la ficha | `candidate` | `/preprod/` |
| prod | Etiqueta `<store>/prod/…` | Última release | Producción, con la ficha | Envío de producción, con la ficha | `stable` | Raíz del sitio |

- **Sin edge en Microsoft Store**: cada envío pasa por la certificación (de horas a días) y solo puede haber uno pendiente, así que un envío en cada push se rechazaría casi siempre. La tienda tampoco tiene beta pública: preprod es allí un envío de producción ofrecido a una parte de los clientes (despliegue progresivo, `MSSTORE_PREPROD_ROLLOUT` %, 50 por defecto), con la ficha; prod lo finaliza para todos los clientes cuando es el mismo build, sin nueva certificación.
- **Fichas**: Google Play y Microsoft Store tienen una sola ficha para todos los canales, así que los textos y capturas de un build solo salen con prod (ya con preprod en Microsoft Store); los canales de prueba reciben sus novedades.
- **Los canales Snap siguen hacia abajo**: los canales Snap son independientes, así que una promoción también publica la revisión en cada canal inferior (hasta `edge`) que tenga un build más antiguo; un canal inferior con un build más reciente lo conserva. Sin esto, quien siga `beta` se quedaría en un build más viejo que `stable`. Los testers de Google Play ya reciben la versión más alta de los canales a los que tienen acceso, y la app web hace lo mismo con sus direcciones.

Dos formas de subir un build:

- **Con una etiqueta** en el commit del build, una por tienda: `git tag play/alpha/v2.1.0-95 v2.1.0-95 && git push origin play/alpha/v2.1.0-95`.
- **A mano**: Actions → Promote → Run workflow, elegir el build (`latest` o una etiqueta de release como `v2.1.0-95`), el nivel y las tiendas. El workflow crea entonces las etiquetas `<store>/<nivel>/<etiqueta de release>`.

Dónde está cada build: las etiquetas (`git tag -l '*/prod/*'` para producción, `git tag -l 'play/*'` para una tienda, las más recientes al final), la sección «Channels» añadida a cada release de GitHub y los Deployments del repositorio (un entorno por tienda y nivel: `play-edge`, `play-alpha`, …, `snap-prod`). Solo pueden subir los builds cuyo pipeline publicó una release de GitHub, en un plazo de 90 días (lo que se conservan los artefactos de las fichas). Variable opcional: `PLAY_PRODUCTION_ROLLOUT` (por ejemplo `0.2`) para un despliegue progresivo en producción en Google Play. App web: `https://juadde.github.io/money_converter/` sirve prod, `/preprod/` y `/alpha/` las pruebas abiertas y cerradas, `/edge/` el build más reciente de `main`. Cada dirección sirve el build más reciente que llegó a su nivel o a uno superior (etiquetas `web/<nivel>/…`; para volver atrás, borrar las etiquetas más recientes), y el build edge hasta una primera promoción; todas reciben los tipos del BCE del día cada día laborable.

**GitHub App de publicación** (etiquetas de las promociones): GitHub niega al token del workflow una etiqueta en un commit cuyos workflows difieren de los de `main`, así que promover un build anterior al último cambio de un workflow fallaría. Por eso las etiquetas se crean con el token de una GitHub App propia: Settings → Developer settings → GitHub Apps → New GitHub App (webhook desactivado, instalable solo en esta cuenta), Repository permissions **Contents** y **Workflows** en «Read and write»; en Credentials → Key pairs, genere una clave privada; instale la app en este repositorio. Después la variable `RELEASE_APP_CLIENT_ID` (el Client ID de la app) y el secreto `RELEASE_APP_PRIVATE_KEY` (el archivo `.pem` completo). Una etiqueta enviada por esa app no vuelve a lanzar una promoción.

**AUR** (`aur`, solo prod): el paquete `money-converter-bin`, una receta que instala el tar.gz de Linux de la release como los paquetes anteriores, se actualiza en el AUR mediante el workflow `Promote` con cada paso a producción; el pipeline ya lo construye y lo instala en Arch Linux. Configuración, una vez: una cuenta en aur.archlinux.org con una clave SSH pública dedicada, la clave privada en el secreto `AUR_SSH_PRIVATE_KEY` y las variables `AUR_USERNAME` y `AUR_EMAIL`, usadas en los commits del AUR y en la línea Maintainer. El primer envío crea el paquete.

**Chocolatey** (`choco`, solo prod): el paquete `money-converter` (`choco/`, `tool/choco_package.py`), cuyo script de instalación descarga el zip de Windows de la release y comprueba su SHA-256, lo envía el workflow `Promote` al repositorio comunitario de Chocolatey con cada release de producción (versión `<version>.<build>`, por ejemplo 2.2.2.153); el pipeline ya lo instala y lo desinstala en Windows. Cada versión pasa por la moderación del repositorio comunitario antes de llegar a los usuarios (la primera la revisa una persona, lo que puede tardar días). Configuración, una vez: una cuenta en community.chocolatey.org, su clave de API en el secreto `CHOCOLATEY_API_KEY`, y la variable `CHOCOLATEY_USERNAME` si la cuenta no es `juadde` (propietario del paquete).

**Confirmación antes de producción** (recomendado): en Settings → Environments, para cada uno de `github-prod`, `play-prod`, `msstore-prod`, `snap-prod`, `aur-prod` y `choco-prod` (créelos con estos nombres si la primera ejecución aún no lo ha hecho; también sirve para los de preprod):

- **Required reviewers**: añádase usted, dejando «Prevent self-review» sin marcar. El job de la tienda espera entonces a que pulse «Review deployments» en la ejecución (GitHub también le envía un correo).
- **Deployment branches and tags**: «Selected branches and tags», con la rama `main` (ejecución a mano) y las etiquetas de esa tienda y ese nivel, por ejemplo `play/prod/v*` (ejecución por etiqueta). Nada de producción desde otra rama.

## Firma de código de Windows

[Code signing policy](CODE_SIGNING.md) (política de firma). La app de Windows (`moneyconverter.exe`, en el zip de las releases de GitHub y en el MSIX) la firmará gratis la SignPath Foundation, un programa para software de código abierto: **solicitud en curso**, la app aún no está firmada. Hasta entonces, y sin los ajustes siguientes, se publica sin firmar.

1. Solicitarlo en [signpath.org](https://signpath.org) con este repositorio (licencia GPL-3.0). Activar la autenticación en dos pasos en GitHub y en SignPath.
2. Una vez aceptado, en SignPath: proyecto `money_converter`, configuración de artefacto `windows` copiada de `store/signpath/artifact-configuration.xml` (solo se firma `moneyconverter.exe`, comprobando su nombre de producto y su versión), política de firma `release-signing` con aprobación manual, vinculada a este repositorio de GitHub como sistema de build de confianza.
3. GitHub: secreto `SIGNPATH_API_TOKEN` (token de un usuario de CI autorizado a enviar), variable `SIGNPATH_ORGANIZATION_ID`. Opcional: `SIGNPATH_PROJECT_SLUG`, `SIGNPATH_SIGNING_POLICY_SLUG`, `SIGNPATH_ARTIFACT_CONFIGURATION_SLUG` si los nombres difieren.
4. Cada solicitud de firma se aprueba a mano en SignPath (el job espera hasta 2 horas), así que solo se firman estos builds: una ejecución manual de `Pipeline` con **sign-windows**, o cada push en `main` si la variable `SIGNPATH_SIGN_EVERY_BUILD` vale `true`. Promover el build firmado: las notas de la release indican si el zip está firmado.

Once accepted: free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org).

## Licencia

Copyright (C) 2026 Julien Addé

Este programa es software libre: puede redistribuirlo y/o modificarlo según los términos de la Licencia Pública General de GNU publicada por la Free Software Foundation, ya sea la versión 3 de la licencia o (a su elección) cualquier versión posterior (`GPL-3.0-or-later`).

Este programa se distribuye con la esperanza de que sea útil, pero SIN NINGUNA GARANTÍA, ni siquiera la garantía implícita de COMERCIABILIDAD o IDONEIDAD PARA UN FIN DETERMINADO. Consulte el archivo [LICENSE](LICENSE) para más detalles. Solo el texto en inglés de la licencia tiene validez legal.
