import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneyconverter/data/rates_cache.dart';
import 'package:moneyconverter/models/rates.dart';
import 'package:moneyconverter/state/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

void main() {
  Future<(ProviderContainer, SharedPreferences)> container(
    Map<String, Object> saved,
  ) async {
    SharedPreferences.setMockInitialValues(saved);
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    return (container, prefs);
  }

  group('converter', () {
    test('starts with EUR to AUD, 100, when nothing is saved', () async {
      final (c, _) = await container({});
      final state = c.read(converterProvider);
      expect((state.from, state.to, state.amountText), ('EUR', 'AUD', '100'));
    });

    test('remembers the pair and the amount', () async {
      final (c, prefs) = await container({});
      final converter = c.read(converterProvider.notifier);
      converter.setFrom('USD');
      converter.setTo('JPY');
      converter.setAmount('42');
      expect(prefs.getString('from'), 'USD');
      expect(prefs.getString('to'), 'JPY');
      expect(prefs.getString('amount'), '42');
    });

    test('picking the other currency of the pair swaps it', () async {
      final (c, _) = await container({'from': 'EUR', 'to': 'USD'});
      c.read(converterProvider.notifier).setFrom('USD');
      final state = c.read(converterProvider);
      expect((state.from, state.to), ('USD', 'EUR'));
    });
  });

  group('recent currencies', () {
    test('most recent first, without duplicates, at most 6', () async {
      final (c, prefs) = await container({});
      final recent = c.read(recentCurrenciesProvider.notifier);
      for (final code in ['USD', 'JPY', 'GBP', 'USD']) {
        recent.add(code);
      }
      expect(c.read(recentCurrenciesProvider), ['USD', 'GBP', 'JPY']);
      for (final code in ['A', 'B', 'C', 'D', 'E']) {
        recent.add(code);
      }
      expect(c.read(recentCurrenciesProvider), ['E', 'D', 'C', 'B', 'A', 'USD']);
      expect(prefs.getStringList('recent_currencies'), hasLength(6));
    });

    test('remembered between launches', () async {
      final (c, _) = await container({
        'recent_currencies': ['CHF', 'GBP'],
      });
      expect(c.read(recentCurrenciesProvider), ['CHF', 'GBP']);
    });
  });

  group('rates cache', () {
    test('round-trips a snapshot', () async {
      SharedPreferences.setMockInitialValues({});
      final cache = RatesCache(await SharedPreferences.getInstance());
      final fetchedAt = DateTime.utc(2026, 11, 13, 16);
      await cache.write(
        RatesSnapshot(days: sampleDays(), origin: 'ecb', fetchedAt: fetchedAt),
      );
      final read = cache.read()!;
      expect(read.origin, 'ecb');
      expect(read.fetchedAt, fetchedAt);
      expect(read.days.length, 3);
      expect(read.latest.rate('EUR', 'USD'), 2.0);
    });

    test('ignores a damaged copy instead of failing', () async {
      SharedPreferences.setMockInitialValues({'rates_cache_v1': '{not json'});
      final cache = RatesCache(await SharedPreferences.getInstance());
      expect(cache.read(), isNull);
    });
  });
}
