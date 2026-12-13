import 'package:flutter_test/flutter_test.dart';
import 'package:moneyconverter/data/rates_cache.dart';
import 'package:moneyconverter/data/rates_json.dart';
import 'package:moneyconverter/data/rates_repository.dart';
import 'package:moneyconverter/l10n/app_strings.dart';
import 'package:moneyconverter/models/nbkr.dart';
import 'package:moneyconverter/models/rates.dart';
import 'package:moneyconverter/ui/formatters.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

/// The GitHub copy: the ECB days plus KGS (tool/nbkr_to_json.py).
List<DailyRates> githubDays() => [
      for (final day in sampleDays())
        DailyRates(
          date: day.date,
          rates: {...day.rates, 'KGS': 90.0 + day.date.day},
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

  test('the ECB rates get KGS from the GitHub copy', () async {
    final ecb = FakeSource('ecb', sampleDays());
    final github = FakeSource('github', githubDays());

    final snapshot = await repository([ecb, github], github).load();

    expect(snapshot.origin, 'ecb');
    expect(github.calls, 1);
    expect(snapshot.currencies, contains('KGS'));
    expect(snapshot.latest.rate('EUR', 'KGS'), 103.0);
    expect(snapshot.history('EUR', 'KGS'), hasLength(3));
    // Saved with the rates for offline use.
    expect(cache.read()!.latest.rates['KGS'], 103.0);
  });

  test('the GitHub copy is not downloaded twice', () async {
    final ecb = FakeSource('ecb', null);
    final github = FakeSource('github', githubDays());

    final snapshot = await repository([ecb, github], github).load();

    expect(snapshot.origin, 'github');
    expect(github.calls, 1);
    expect(snapshot.latest.rates['KGS'], 103.0);
  });

  test('the ECB rates still load when the copy is unreachable', () async {
    final ecb = FakeSource('ecb', sampleDays());
    final github = FakeSource('github', null);

    final snapshot = await repository([ecb], github).load();

    expect(snapshot.origin, 'ecb');
    expect(snapshot.currencies, isNot(contains('KGS')));
  });

  test('without the copy, KGS comes from the saved rates', () async {
    final ecb = FakeSource('ecb', sampleDays());
    final github = FakeSource('github', githubDays());
    final repo = repository([ecb], github);
    await repo.load();

    github.days = null;
    final snapshot = await repo.load(forceRefresh: true);

    expect(snapshot.latest.rates['KGS'], 103.0);
  });

  test('KGS is read from the JSON copy', () {
    final days = parseRatesJson(
      '{"days":[{"date":"2026-11-13","rates":{"USD":2,"KGS":96.6905}}],'
      '"nbkr":{"KGS":[{"date":"2026-11-14","perEuro":96.6905}]}}',
    );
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
