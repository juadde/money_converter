import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moneyconverter/app.dart';
import 'package:moneyconverter/data/rates_cache.dart';
import 'package:moneyconverter/data/rates_repository.dart';
import 'package:moneyconverter/models/rates.dart';
import 'package:moneyconverter/state/providers.dart';
import 'package:moneyconverter/ui/currency_picker.dart';
import 'package:moneyconverter/ui/flag_icon.dart';
import 'package:moneyconverter/ui/rate_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

void main() {
  setUpAll(() => initializeDateFormatting());

  Future<void> pumpApp(
    WidgetTester tester,
    List<FakeSource> sources, {
    Map<String, Object> savedPrefs = const {},
    DateTime? ratesSavedAt,
    DateTime Function()? now,
    bool settle = true,
  }) async {
    SharedPreferences.setMockInitialValues({
      'from': 'EUR',
      'to': 'USD',
      'amount': '100',
      ...savedPrefs,
    });
    final prefs = await SharedPreferences.getInstance();
    if (ratesSavedAt != null) {
      await RatesCache(prefs).write(RatesSnapshot(
        days: sampleDays().sublist(1),
        origin: 'ecb',
        fetchedAt: ratesSavedAt,
      ));
    }
    await tester.pumpWidget(
      ProviderScope(
        retry: noAutomaticRetry,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          ratesRepositoryProvider.overrideWithValue(
            RatesRepository(
              sources: sources,
              cache: RatesCache(prefs),
              now: now,
            ),
          ),
        ],
        child: const MoneyConverterApp(),
      ),
    );
    if (settle) await tester.pumpAndSettle();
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

  testWidgets('puts the history next to the converter in a wide window',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.reset);
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);

    Offset chart() => tester.getTopLeft(find.byType(RateChart));
    Offset amount() => tester.getTopLeft(find.byKey(const Key('amount')));
    expect(chart().dx, greaterThan(amount().dx + 300));

    // The chosen period survives a change of layout.
    await tester.tap(find.text('1W'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(600, 1200);
    await tester.pumpAndSettle();
    expect(chart().dy, greaterThan(amount().dy + 100));
    expect(
      tester
          .widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
          .selected,
      {7},
    );
  });

  testWidgets('reads a day of the chart under the mouse', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.reset);
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);
    String shown() =>
        tester.widget<Text>(find.byKey(const Key('chart-value'))).data!;
    expect(shown(), 'Nov 13, 2026 · 2.0000');

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(
      tester.getTopLeft(find.byType(RateChart)) + const Offset(2, 50),
    );
    await tester.pump();
    expect(shown(), 'Nov 11, 2026 · 1.8000');

    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(shown(), 'Nov 13, 2026 · 2.0000');
  });

  testWidgets('describes the chart to screen readers', (tester) async {
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);
    expect(
      find.bySemanticsLabel(RegExp(r'^History EUR/USD: .*\+11\.11 %$')),
      findsOneWidget,
    );
  });

  testWidgets('never cuts a long result nor the title', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.reset);
    await pumpApp(tester, [FakeSource('ecb', sampleDays())],
        savedPrefs: {'language': 'fr', 'amount': '123456789012'});

    for (final text in [
      find.byKey(const Key('result')),
      find.text('Convertisseur de devises'),
    ]) {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: text, matching: find.byType(RichText)),
      );
      expect(paragraph.didExceedMaxLines, isFalse);
      // As wide as its text asks for: nothing is replaced by "…".
      expect(
        paragraph.size.width,
        greaterThanOrEqualTo(
          paragraph.getMaxIntrinsicWidth(double.infinity).floorToDouble(),
        ),
      );
      final box = tester.getRect(text);
      expect(box.right, lessThanOrEqualTo(360));
    }
  });

  testWidgets('finds a currency without its accents', (tester) async {
    await pumpApp(tester, [FakeSource('ecb', sampleDays())],
        savedPrefs: {'language': 'fr'});
    await tester.tap(find.byKey(const Key('to-currency')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('currency-search')), 'dollar americain');
    await tester.pumpAndSettle();
    expect(find.text('Dollar américain'), findsOneWidget);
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

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('settings')));
    await tester.pumpAndSettle();
  }

  Future<void> closeSettings(WidgetTester tester) async {
    Navigator.of(tester.element(find.byKey(const Key('theme')))).pop();
    await tester.pumpAndSettle();
  }

  Future<void> pickLanguage(WidgetTester tester, String value) async {
    await openSettings(tester);
    final tile = find.byKey(Key('language-$value'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    await closeSettings(tester);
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

  void setDeviceBrightness(WidgetTester tester, Brightness brightness) {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  }

  Brightness shownBrightness(WidgetTester tester) =>
      Theme.of(tester.element(find.byKey(const Key('result')))).brightness;

  testWidgets('follows the theme of the device', (tester) async {
    setDeviceBrightness(tester, Brightness.dark);
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);
    expect(shownBrightness(tester), Brightness.dark);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(shownBrightness(tester), Brightness.light);
  });

  testWidgets('switches theme at once and remembers the choice',
      (tester) async {
    setDeviceLocales(tester, const [Locale('en', 'US')]);
    setDeviceBrightness(tester, Brightness.dark);
    await pumpApp(tester, [FakeSource('ecb', sampleDays())]);
    final prefs = await SharedPreferences.getInstance();
    await openSettings(tester);

    // The panel stays open: the choices can be compared.
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(shownBrightness(tester), Brightness.light);
    expect(prefs.getString('theme'), 'light');

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(shownBrightness(tester), Brightness.dark);
    expect(prefs.getString('theme'), 'dark');

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(shownBrightness(tester), Brightness.dark);
    expect(prefs.getString('theme'), isNull);
  });

  testWidgets('starts in the saved theme', (tester) async {
    setDeviceBrightness(tester, Brightness.light);
    await pumpApp(
      tester,
      [FakeSource('ecb', sampleDays())],
      savedPrefs: {'theme': 'dark'},
    );
    expect(shownBrightness(tester), Brightness.dark);
  });

  testWidgets('shows old saved rates at once, then the new ones',
      (tester) async {
    final source = FakeSource('ecb', sampleDays())..gate = Completer<void>();
    await pumpApp(
      tester,
      [source],
      ratesSavedAt: DateTime.now().subtract(const Duration(days: 2)),
      settle: false,
    );
    await tester.pump();

    // 1.9 USD the day before, 2.0 on the latest day.
    expect(resultText(tester), '190.00 USD');
    expect(find.byKey(const Key('updating')), findsOneWidget);

    source.gate!.complete();
    await tester.pumpAndSettle();
    expect(resultText(tester), '200.00 USD');
    expect(find.byKey(const Key('updating')), findsNothing);
  });

  testWidgets('old saved rates stay, as offline, when nothing answers',
      (tester) async {
    await pumpApp(
      tester,
      [FakeSource('ecb', null)],
      ratesSavedAt: DateTime.now().subtract(const Duration(days: 2)),
    );

    expect(resultText(tester), '190.00 USD');
    expect(find.text('Offline: showing the last saved rates.'), findsOneWidget);
    expect(find.byKey(const Key('updating')), findsNothing);
  });

  testWidgets('updates old rates when the app comes back', (tester) async {
    var clock = DateTime(2026, 11, 13, 17);
    final source = FakeSource('ecb', sampleDays().sublist(1));
    await pumpApp(tester, [source], now: () => clock);
    expect(resultText(tester), '190.00 USD');

    Future<void> leaveAndComeBack() async {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
    }

    source.days = sampleDays();
    clock = clock.add(const Duration(minutes: 10));
    await leaveAndComeBack();
    expect(source.calls, 1, reason: 'still fresh');

    clock = clock.add(const Duration(days: 1));
    await leaveAndComeBack();
    expect(source.calls, 2);
    expect(resultText(tester), '200.00 USD');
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
