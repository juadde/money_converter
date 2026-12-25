import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneyconverter/data/rates_cache.dart';
import 'package:moneyconverter/data/rates_json.dart';
import 'package:moneyconverter/data/rates_repository.dart';
import 'package:moneyconverter/l10n/app_strings.dart';
import 'package:moneyconverter/models/nbkr.dart';
import 'package:moneyconverter/models/rates.dart';
import 'package:moneyconverter/state/providers.dart';
import 'package:moneyconverter/ui/formatters.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

/// nbkr.json (tool/nbkr_to_json.py): KGS only, with the NBKR dates, here
/// one more day than the ECB (a rate dated the next working day).
List<DailyRates> nbkrDays() => [
      for (final day in [14, 13, 12, 11])
        DailyRates(
          date: DateTime(2026, 11, day),
          rates: {'EUR': 1.0, 'KGS': 90.0 + day},
        ),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RatesCache cache;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    cache = RatesCache(await SharedPreferences.getInstance());
  });

  RatesRepository repository(List<FakeSource> sources, FakeSource supplement) =>
      RatesRepository(
        sources: sources,
        cache: cache,
        supplement: supplement,
        supplementCurrencies: nbkrCurrencies,
        now: () => DateTime(2026, 11, 14, 12),
      );

  test('each day takes the latest extra value on or before it', () {
    final extra = [
      DailyRates(date: DateTime(2026, 11, 12), rates: const {'KGS': 97.0}),
      DailyRates(date: DateTime(2026, 11, 10), rates: const {'KGS': 98.0}),
    ];
    final days = withCurrenciesFrom(sampleDays(), extra, {'KGS'});
    expect([for (final d in days) d.rates['KGS']], [97.0, 97.0, 98.0]);
    expect(days.first.rates['USD'], 2.0);
    expect(days.first.rate('EUR', 'KGS'), 97.0);
    expect(days.first.rate('USD', 'KGS'), closeTo(97.0 / 2.0, 1e-12));
  });

  test('a day older than every extra value stays without it', () {
    final extra = [
      DailyRates(date: DateTime(2026, 11, 13), rates: const {'KGS': 96.0}),
    ];
    final days = withCurrenciesFrom(sampleDays(), extra, {'KGS'});
    expect([for (final d in days) d.rates['KGS']], [96.0, null, null]);
  });

  test('a fresh cache without KGS (older version) is downloaded again',
      () async {
    await cache.write(RatesSnapshot(
      days: sampleDays(),
      origin: 'ecb',
      fetchedAt: DateTime(2026, 11, 14, 11, 50),
    ));
    final ecb = FakeSource('ecb', sampleDays());
    final nbkr = FakeSource('nbkr', nbkrDays());

    final snapshot = await repository([ecb], nbkr).load();

    expect(ecb.calls, 1);
    expect(snapshot.currencies, contains('KGS'));
  });

  test('a fresh cache with KGS is used as is', () async {
    final ecb = FakeSource('ecb', sampleDays());
    final nbkr = FakeSource('nbkr', nbkrDays());
    await repository([ecb], nbkr).load();

    final snapshot = await repository([ecb], nbkr).load();

    expect(ecb.calls, 1);
    expect(snapshot.currencies, contains('KGS'));
  });

  test('each web level has its own cache', () async {
    final prefs = await SharedPreferences.getInstance();
    final prod = RatesCache(prefs, scope: '/money_converter/');
    final edge = RatesCache(prefs, scope: '/money_converter/edge/');
    await prod.write(RatesSnapshot(
      days: sampleDays(),
      origin: 'github',
      fetchedAt: DateTime(2026, 11, 14),
    ));
    expect(prod.read(), isNotNull);
    expect(edge.read(), isNull);
    expect(cache.read(), isNull);
  });

  test('the ECB rates get KGS from nbkr.json', () async {
    final ecb = FakeSource('ecb', sampleDays());
    final github = FakeSource('github', sampleDays());
    final nbkr = FakeSource('nbkr', nbkrDays());

    final snapshot = await repository([ecb, github], nbkr).load();

    expect(snapshot.origin, 'ecb');
    expect(github.calls, 0);
    expect(nbkr.calls, 1);
    expect(snapshot.currencies, contains('KGS'));
    // The rate in force on the latest ECB day, not the one dated after it.
    expect(snapshot.latest.rate('EUR', 'KGS'), 103.0);
    expect(snapshot.history('EUR', 'KGS'), hasLength(3));
    // Saved with the rates for offline use.
    expect(cache.read()!.latest.rates['KGS'], 103.0);
  });

  test('the GitHub copy of the ECB rates gets KGS too (web)', () async {
    final github = FakeSource('github', sampleDays());
    final nbkr = FakeSource('nbkr', nbkrDays());

    final snapshot = await repository([github], nbkr).load();

    expect(snapshot.origin, 'github');
    expect(snapshot.latest.rates['KGS'], 103.0);
  });

  test('the ECB rates still load when nbkr.json is unreachable', () async {
    final ecb = FakeSource('ecb', sampleDays());
    final nbkr = FakeSource('nbkr', null);

    final snapshot = await repository([ecb], nbkr).load();

    expect(snapshot.origin, 'ecb');
    expect(snapshot.currencies, isNot(contains('KGS')));
  });

  test('without KGS, coming back to the app within the hour downloads nothing',
      () async {
    final ecb = FakeSource('ecb', sampleDays());
    final container = ProviderContainer(overrides: [
      ratesRepositoryProvider
          .overrideWithValue(repository([ecb], FakeSource('nbkr', null))),
    ]);
    addTearDown(container.dispose);
    await container.read(ratesProvider.future);

    await container.read(ratesProvider.notifier).refreshIfOld();

    expect(ecb.calls, 1);
  });

  test('without nbkr.json, KGS comes from the saved rates', () async {
    final ecb = FakeSource('ecb', sampleDays());
    final nbkr = FakeSource('nbkr', nbkrDays());
    final repo = repository([ecb], nbkr);
    await repo.load();

    nbkr.days = null;
    final snapshot = await repo.load(forceRefresh: true);

    expect(snapshot.latest.rates['KGS'], 103.0);
  });

  test('nbkr.json is read like rates.json', () {
    final days = parseRatesJson(
      '{"source":"NBKR","days":[{"date":"2026-11-14","rates":{"KGS":96.6905}}]}',
    );
    expect(days.single.date, DateTime(2026, 11, 14));
    expect(days.single.rate('EUR', 'KGS'), 96.6905);
  });

  test('KGS has a name, a flag and a source note in every language', () {
    expect(isFromNbkr('KGS'), isTrue);
    expect(isFromNbkr('USD'), isFalse);
    expect(flagCountryOf('KGS'), 'KG');
    for (final locale in AppStrings.supportedLocales) {
      final code = locale.languageCode;
      final strings = AppStrings(code);
      expect(strings.currencyName('KGS'), isNot('KGS'), reason: code);
      expect(strings.nbkrNote('KGS'), startsWith('KGS'), reason: code);
      expect(strings.nbkrRate, contains('NBKR'), reason: code);
    }
  });
}
