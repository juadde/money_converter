import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneyconverter/data/conversion_link.dart';
import 'package:moneyconverter/data/rates_cache.dart';
import 'package:moneyconverter/models/rates.dart';
import 'package:moneyconverter/state/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

void main() {
  Future<(ProviderContainer, SharedPreferences)> container(
    Map<String, Object> saved, {
    ConversionLink? link,
  }) async {
    SharedPreferences.setMockInitialValues(saved);
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        conversionLinkProvider.overrideWithValue(link),
      ],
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

  group('link to a conversion', () {
    test('wins over the saved conversion, and is saved', () async {
      final (c, prefs) = await container(
        {'from': 'EUR', 'to': 'AUD', 'amount': '100'},
        link: const ConversionLink(from: 'USD', to: 'JPY', amount: 1250.125),
      );
      final state = c.read(converterProvider);
      expect((state.from, state.to, state.amountText), ('USD', 'JPY', '1250.125'));
      expect(prefs.getString('to'), 'JPY');
      expect(prefs.getString('amount'), '1250.125');
    });

    test('amount typed with the decimal mark of the language', () async {
      final (c, _) = await container(
        {'language': 'fr'},
        link: const ConversionLink(amount: 1250.125),
      );
      // Read back as 1250.125, not 1250125.
      expect(c.read(converterProvider).amountText, '1250,125');
    });

    test('one currency keeps the other, or swaps the pair', () async {
      Future<(String, String)> pair(ConversionLink link) async {
        final (c, _) = await container({'from': 'EUR', 'to': 'AUD'}, link: link);
        final state = c.read(converterProvider);
        return (state.from, state.to);
      }

      expect(await pair(const ConversionLink(to: 'JPY')), ('EUR', 'JPY'));
      expect(await pair(const ConversionLink(from: 'AUD')), ('AUD', 'EUR'));
      expect(await pair(const ConversionLink(to: 'EUR')), ('AUD', 'EUR'));
      expect(
        await pair(const ConversionLink(from: 'USD', to: 'USD')),
        ('EUR', 'AUD'),
      );
    });

    test('link of the current conversion', () async {
      final (c, _) = await container(
        {'from': 'EUR', 'to': 'JPY', 'amount': '1,000.5', 'language': 'en'},
      );
      final controller = c.read(converterProvider.notifier);
      expect(
        controller.link(webAppUri).toString(),
        'https://juadde.github.io/money_converter/?from=EUR&to=JPY&amount=1000.5',
      );
      expect(
        controller
            .link(Uri.parse('http://localhost:8080/?x=1#/'), keepFragment: true)
            .toString(),
        'http://localhost:8080/?from=EUR&to=JPY&amount=1000.5#/',
      );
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
