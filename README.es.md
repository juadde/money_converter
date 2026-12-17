[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | **Español** | [Italiano](README.it.md) | [Polski](README.pl.md) | [Română](README.ro.md) | [Lietuvių](README.lt.md)

# Money Converter

Conversor de divisas basado en los
[tipos de cambio de referencia del euro del Banco Central Europeo](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.es.html),
publicados como datos abiertos cada día hábil hacia las 16:00 (CET).

Aplicación Flutter: Android, iOS, macOS, web, Windows y Linux con una única base de código.

## Descargar la app

[Google Play](https://play.google.com/store/apps/details?id=com.juadde.moneyconverter) · [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) · [App web](https://juadde.github.io/money_converter/) · [AUR](https://aur.archlinux.org/packages/money-converter-bin) · [Releases de GitHub](https://github.com/juadde/money_converter/releases/latest) (Android, Windows, Linux, macOS)

Windows: la versión de [Microsoft Store](https://apps.microsoft.com/detail/9PMNLM6P3S9Z) está firmada; el zip de las releases de GitHub no (Windows SmartScreen puede pedir confirmación).

## Funciones

- Conversión en directo mientras escribe, entre el euro y todas las divisas que publica el Banco Central Europeo.
- Divisas vinculadas al euro (francos CFA y CFP, escudo caboverdiano, franco comorense, marco convertible de Bosnia y Herzegovina, dobra) y el som kirguís al tipo oficial de su banco central.
- Búsqueda por código o por nombre, intercambio del par, divisas recientes primero, un toque en el resultado lo copia.
- Enlaces a una conversión (`?from=EUR&to=JPY&amount=50`) para compartir o guardar.
- Tipos del día y gráfico de la última semana, del último mes o de los tres últimos meses.
- Funciona sin conexión con los últimos tipos guardados.
- 8 idiomas, tema claro y oscuro; sin anuncios, sin cuenta, sin rastreo.

## De dónde vienen los tipos

Cada día hábil hacia las 16:00 CET, el Banco Central Europeo publica sus tipos de referencia del euro. La app los descarga del BCE, o de una copia en el sitio del proyecto cuando el BCE no responde, y conserva los últimos para funcionar sin conexión. Una divisa que el BCE no publica toma el tipo oficial del banco central de su país: hoy el som kirguís, del Banco Nacional de la República Kirguisa. [Política de privacidad](https://juadde.github.io/money_converter/privacy.html).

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

## Seguridad

¿Ha encontrado un problema de seguridad? No abra una incidencia pública: infórmelo en privado en GitHub con [Security → Report a vulnerability](https://github.com/juadde/money_converter/security/advisories/new), indicando la versión y la plataforma afectadas, los pasos para reproducirlo y el impacto que ve. Recibirá una respuesta en 7 días y una evaluación en 30 días, y se le mencionará en el aviso de seguridad salvo que prefiera no aparecer. Deje tiempo para publicar una corrección antes de hacerlo público. Versiones compatibles y alcance: [SECURITY.md](SECURITY.md) (en inglés).

Cada archivo de release tiene una atestación de procedencia y una atestación SBOM: `gh attestation verify <archivo> -R juadde/money_converter`.

## Mantenimiento

Cómo se construye, publica y configura el proyecto (integración continua, tiendas, canales de publicación): [docs/MAINTAINING.md](docs/MAINTAINING.md) (en inglés).

## Licencia

Copyright (C) 2026 Julien Addé

Este programa es software libre: puede redistribuirlo y/o modificarlo según los términos de la Licencia Pública General de GNU publicada por la Free Software Foundation, ya sea la versión 3 de la licencia o (a su elección) cualquier versión posterior (`GPL-3.0-or-later`).

Este programa se distribuye con la esperanza de que sea útil, pero SIN NINGUNA GARANTÍA, ni siquiera la garantía implícita de COMERCIABILIDAD o IDONEIDAD PARA UN FIN DETERMINADO. Consulte el archivo [LICENSE](LICENSE) para más detalles. Solo el texto en inglés de la licencia tiene validez legal.
