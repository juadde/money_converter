import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moneyconverter/app.dart';
import 'package:moneyconverter/data/rates_cache.dart';
import 'package:moneyconverter/data/rates_repository.dart';
import 'package:moneyconverter/state/providers.dart';
import 'package:moneyconverter/ui/currency_picker.dart';
import 'package:moneyconverter/ui/flag_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

void main() {
  setUpAll(() => initializeDateFormatting());

  Future<void> pumpApp(
    WidgetTester tester,
    List<FakeSource> sources, {
    Map<String, Object> savedPrefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues({
      'from': 'EUR',
      'to': 'USD',
      'amount': '100',
      ...savedPrefs,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        retry: noAutomaticRetry,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          ratesRepositoryProvider.overrideWithValue(
            RatesRepository(sources: sources, cache: RatesCache(prefs)),
          ),
        ],
        child: const MoneyConverterApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  String resultText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('result'))).data!;

  testWidgets('converts live while typing and swaps the pair', (tester) async {
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);

    expect(resultText(tester), '200.00 USD');

    await tester.enterText(find.byKey(const Key('amount')), '50');
    await tester.pump();
    expect(resultText(tester), '100.00 USD');

    await tester.enterText(find.byKey(const Key('amount')), '12,5');
    await tester.pump();
    expect(resultText(tester), '25.00 USD');

    await tester.tap(find.byKey(const Key('swap')));
    await tester.pump();
    expect(resultText(tester), '6.25 EUR');

    await tester.enterText(find.byKey(const Key('amount')), '');
    await tester.pump();
    expect(resultText(tester), '—');
  });

  testWidgets('reads thousands separators', (tester) async {
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);

    await tester.enterText(find.byKey(const Key('amount')), '1,000');
    await tester.pump();
    expect(resultText(tester), '2,000.00 USD');
  });

  testWidgets('draws the European flag for the euro', (tester) async {
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);

    // EUR is the "from" currency in these tests.
    expect(
      find.descendant(
        of: find.byKey(const Key('from-currency')),
        matching: find.byType(EuFlag),
      ),
      findsOneWidget,
    );
  });

  testWidgets('lets the user pick any currency', (tester) async {
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);

    await tester.tap(find.byKey(const Key('to-currency')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('currency-search')), 'rand');
    await tester.pumpAndSettle();
    await tester.tap(find.text('ZAR'));
    await tester.pumpAndSettle();

    expect(resultText(tester), '2,000.00 ZAR');
  });

  bool searchFocused(WidgetTester tester) => tester
      .widget<EditableText>(find.descendant(
        of: find.byKey(const Key('currency-search')),
        matching: find.byType(EditableText),
      ))
      .focusNode
      .hasFocus;

  testWidgets('the search takes the focus on a computer, not on a phone',
      (tester) async {
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);

    // flutter_test runs as Android by default.
    await tester.tap(find.byKey(const Key('to-currency')));
    await tester.pumpAndSettle();
    expect(searchFocused(tester), isFalse);
    Navigator.of(tester.element(find.byKey(const Key('currency-search')))).pop();
    await tester.pumpAndSettle();

    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await tester.tap(find.byKey(const Key('to-currency')));
    await tester.pumpAndSettle();
    expect(searchFocused(tester), isTrue);
    debugDefaultTargetPlatformOverride = null;
  });

  test('focus on open: computers only', () {
    expect(searchHasFocusOnOpen(TargetPlatform.android), isFalse);
    expect(searchHasFocusOnOpen(TargetPlatform.iOS), isFalse);
    for (final platform in [
      TargetPlatform.windows,
      TargetPlatform.macOS,
      TargetPlatform.linux,
    ]) {
      expect(searchHasFocusOnOpen(platform), isTrue);
    }
  });

  testWidgets('copies the result with a tap', (tester) async {
    String? clipboard;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);

    await tester.tap(find.byKey(const Key('copy-result')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(clipboard, '200.00');
    expect(find.text('Copied: 200.00'), findsOneWidget);
  });

  testWidgets('copies a link to the conversion', (tester) async {
    String? clipboard;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);

    await tester.tap(find.byKey(const Key('copy-link')));
    await tester.pump();

    expect(
      clipboard,
      'https://juadde.github.io/money_converter/?from=EUR&to=USD&amount=100',
    );
    expect(find.text('Link copied'), findsOneWidget);
  });

  testWidgets('puts recent currencies first and converts into them',
      (tester) async {
    // A tall window, so that the whole page stays built.
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);
    expect(find.byKey(const Key('other-currencies')), findsNothing);

    Future<void> pickTo(String query, String code) async {
      await tester.tap(find.byKey(const Key('to-currency')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('currency-search')), query);
      await tester.pumpAndSettle();
      await tester.tap(find.text(code));
      await tester.pumpAndSettle();
    }

    await pickTo('rand', 'ZAR');
    await pickTo('usd', 'USD');
    expect(resultText(tester), '200.00 USD');

    // ZAR, picked before, is converted below the result.
    final zar = find.byKey(const Key('other-ZAR'));
    expect(
      find.descendant(of: zar, matching: find.text('2,000.00 ZAR')),
      findsOneWidget,
    );
    await tester.tap(zar);
    await tester.pumpAndSettle();
    expect(resultText(tester), '2,000.00 ZAR');

    // The picker lists the recent currencies first.
    await tester.tap(find.byKey(const Key('to-currency')));
    await tester.pumpAndSettle();
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('All currencies'), findsOneWidget);
  });

  testWidgets('converts to a currency pegged to the euro', (tester) async {
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);

    await tester.tap(find.byKey(const Key('to-currency')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('currency-search')), 'cape');
    await tester.pumpAndSettle();
    expect(find.text('Cape Verdean escudo · fixed parity'), findsOneWidget);
    await tester.tap(find.text('CVE'));
    await tester.pumpAndSettle();

    expect(resultText(tester), '11,026.50 CVE');
    expect(
      find.text('CVE: fixed parity with the euro, 1 EUR = 110.265 CVE'),
      findsOneWidget,
    );
  });

  void setDeviceLocales(WidgetTester tester, List<Locale> locales) {
    tester.platformDispatcher.localesTestValue = locales;
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  }

  Future<void> pickLanguage(WidgetTester tester, String value) async {
    await tester.tap(find.byKey(const Key('language-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('language-$value')));
    await tester.pumpAndSettle();
  }

  testWidgets('follows the device language when it is translated',
      (tester) async {
    setDeviceLocales(tester, const [Locale('fr', 'FR')]);
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);

    expect(find.text('Montant'), findsOneWidget);
    expect(resultText(tester), '200,00 USD');
  });

  testWidgets('speaks German and Spanish', (tester) async {
    setDeviceLocales(tester, const [Locale('de', 'DE')]);
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);
    expect(find.text('Betrag'), findsOneWidget);
    expect(resultText(tester), '200,00 USD');

    await pickLanguage(tester, 'es');
    expect(find.text('Importe'), findsOneWidget);
  });

  testWidgets('speaks Italian, Polish, Romanian and Lithuanian',
      (tester) async {
    setDeviceLocales(tester, const [Locale('ja', 'JP')]);
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);

    for (final (code, label) in const [
      ('it', 'Importo'),
      ('pl', 'Kwota'),
      ('ro', 'Sumă'),
      ('lt', 'Suma'),
    ]) {
      await pickLanguage(tester, code);
      expect(find.text(label), findsOneWidget, reason: code);
    }
  });

  testWidgets('falls back to English for an untranslated device language',
      (tester) async {
    setDeviceLocales(tester, const [Locale('ja', 'JP')]);
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);

    expect(find.text('Amount'), findsOneWidget);
  });

  testWidgets('switches language and remembers the choice', (tester) async {
    setDeviceLocales(tester, const [Locale('ja', 'JP')]);
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);
    final prefs = await SharedPreferences.getInstance();

    await pickLanguage(tester, 'fr');
    expect(find.text('Montant'), findsOneWidget);
    expect(prefs.getString('language'), 'fr');

    await pickLanguage(tester, 'system');
    expect(find.text('Amount'), findsOneWidget);
    expect(prefs.getString('language'), isNull);
  });

  testWidgets('starts in the saved language', (tester) async {
    setDeviceLocales(tester, const [Locale('en', 'US')]);
    await pumpApp(
      tester,
      [FakeSource('ecb', sampleDays())],
      savedPrefs: {'language': 'fr'},
    );

    expect(find.text('Montant'), findsOneWidget);
  });

  testWidgets('shows an error with a retry button when nothing loads',
      (tester) async {
    final source = FakeSource('ecb', null);
    await pumpApp(tester, [source]);

    expect(find.text('Could not load the exchange rates.'), findsOneWidget);

    source.days = sampleDays();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(resultText(tester), '200.00 USD');
  });
}
