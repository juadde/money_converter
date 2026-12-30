import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_strings.dart';
import 'state/providers.dart';
import 'ui/home_page.dart';

class MoneyConverterApp extends ConsumerWidget {
  const MoneyConverterApp({super.key});

  static const _seed = Color(0xFF003399);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      onGenerateTitle: (context) => AppStrings.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: _seed, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: _seed,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      themeMode: ref.watch(themeModeProvider),
      // Null follows the device language.
      locale: ref.watch(languageProvider),
      localeListResolutionCallback: (locales, _) => AppStrings.resolve(locales),
      localizationsDelegates: [
        AppStrings.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppStrings.supportedLocales,
      home: const HomePage(),
    );
  }
}
