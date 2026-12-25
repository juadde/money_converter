import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moneyconverter/data/conversion_link.dart';
import 'package:moneyconverter/data/ecb_parser.dart';
import 'package:moneyconverter/data/rates_json.dart';
import 'package:moneyconverter/models/rates.dart';
import 'package:moneyconverter/ui/formatters.dart';

void main() {
  test('search ignores accents and case', () {
    expect(searchable('Złoty POLSKI'), 'zloty polski');
    expect(searchable('Coroană suedeză'), 'coroana suedeza');
    expect(searchable('Žaliojo Kyšulio'), 'zaliojo kysulio');
  });

  final xml = File('test/fixtures/eurofxref-hist-sample.xml').readAsStringSync();

  group('parseEcbXml', () {
    test('reads every day, newest first, and adds EUR', () {
      final days = parseEcbXml(xml);
      expect(days, hasLength(3));
      expect(dateKey(days.first.date), '2026-11-13');
      expect(dateKey(days.last.date), '2026-11-11');
      expect(days.first.rates['USD'], 1.2);
      expect(days.first.rates['EUR'], 1.0);
      expect(days.first.rates.keys, containsAll(['EUR', 'USD', 'JPY', 'ZAR']));
    });

    test('rejects documents without rates', () {
      expect(() => parseEcbXml('<a/>'), throwsFormatException);
      expect(() => parseEcbXml('not xml'), throwsFormatException);
    });
  });

  group('JSON', () {
    test('round-trips the parsed days', () {
      final days = parseEcbXml(xml);
      final body = jsonEncode({'days': daysToJson(days)});
      final back = parseRatesJson(body);
      expect(back, hasLength(3));
      expect(dateKey(back.first.date), '2026-11-13');
      expect(back.first.rates, days.first.rates);
    });

    test('rejects an empty file', () {
      expect(() => parseRatesJson('{"days": []}'), throwsFormatException);
      expect(() => parseRatesJson('[]'), throwsFormatException);
    });
  });

  group('rates', () {
    final snapshot = RatesSnapshot(
      days: parseEcbXml(xml),
      origin: 'test',
      fetchedAt: DateTime(2026, 11, 14),
    );

    test('converts through the euro', () {
      final day = snapshot.latest;
      expect(day.rate('EUR', 'USD'), closeTo(1.2, 1e-12));
      expect(day.rate('USD', 'EUR'), closeTo(1 / 1.2, 1e-12));
      expect(day.rate('ZAR', 'USD'), closeTo(0.06, 1e-12));
      expect(day.rate('USD', 'USD'), 1.0);
      expect(day.rate('USD', 'XXX'), isNull);
    });

    test('lists currencies sorted, with the euro-pegged ones', () {
      expect(snapshot.currencies, [
        'BAM', 'CVE', 'EUR', 'JPY', 'KMF', 'STN', //
        'USD', 'XAF', 'XOF', 'XPF', 'ZAR',
      ]);
    });

    test('builds the history oldest first', () {
      final all = snapshot.history('EUR', 'USD');
      expect([for (final p in all) p.value], [1.0, 1.1, 1.2]);
      final lastDay = snapshot.history('EUR', 'USD', maxDays: 1);
      expect([for (final p in lastDay) p.value], [1.1, 1.2]);
    });
  });

  group('formatters', () {
    test('parseAmount accepts comma and dot', () {
      expect(parseAmount('12,5'), 12.5);
      expect(parseAmount('12.5'), 12.5);
      expect(parseAmount('1 000'), 1000);
      expect(parseAmount(''), isNull);
      expect(parseAmount('1,2,3'), isNull);
    });

    test('parseAmount reads thousands separators', () {
      // A single mark followed by three digits groups thousands, unless it
      // is the decimal mark of the language.
      expect(parseAmount('1,000'), 1000);
      expect(parseAmount('1,000', decimalSeparator: ','), 1.0);
      expect(parseAmount('1.000', decimalSeparator: ','), 1000);
      expect(parseAmount('1.000'), 1.0);
      // With both marks, the last one is the decimal mark.
      expect(parseAmount('1,234.56'), 1234.56);
      expect(parseAmount('1.234,56', decimalSeparator: ','), 1234.56);
      expect(parseAmount('1.234.567,8'), 1234567.8);
      expect(parseAmount('1,000,000'), 1000000);
      expect(parseAmount("1'000"), 1000);
      expect(parseAmount('1\u202f000,5', decimalSeparator: ','), 1000.5);
      // A leading zero is never a thousands group.
      expect(parseAmount('0,001'), 0.001);
      expect(parseAmount('1,23,456.7'), isNull);
      expect(parseAmount('12,345.6.7'), isNull);
    });

    test('decimal mark of each language', () {
      expect(decimalSeparatorOf('en'), '.');
      expect(decimalSeparatorOf('fr'), ',');
      expect(decimalSeparatorOf('de'), ',');
    });

    test('formats amounts and rates per locale', () {
      expect(formatAmount(1234.5, 'en'), '1,234.50');
      expect(formatAmount(0.5, 'fr'), '0,50');
      expect(formatAmount(7712.5, 'en', currency: 'JPY'), '7,713');
      expect(formatAmount(7712.5, 'en', currency: 'USD'), '7,712.50');
      expect(currencyDecimals('KRW'), 0);
      expect(currencyDecimals('EUR'), 2);
      expect(formatRate(0.051234, 'en'), '0.05123');
      expect(formatRate(1.23456, 'en'), '1.2346');
      expect(formatPercent(1.5, 'en'), '+1.50 %');
    });

    test('flagCountryOf maps currencies to flag countries', () {
      expect(flagCountryOf('EUR'), 'EU');
      expect(flagCountryOf('USD'), 'US');
      expect(flagCountryOf('1'), isNull);
    });
  });

  group('conversion links', () {
    test('reads from, to and amount', () {
      final link = ConversionLink.parse(
        Uri.parse('https://x.example/app/?from=eur&to=JPY&amount=50.5&utm=1'),
      );
      expect((link.from, link.to, link.amount), ('EUR', 'JPY', 50.5));
      expect(link.isEmpty, isFalse);
    });

    test('ignores invalid parts', () {
      final link = ConversionLink.parse(
        Uri.parse('https://x.example/?from=EURO&to=J1Y&amount=-3'),
      );
      expect(link.isEmpty, isTrue);
      expect(ConversionLink.parse(Uri.parse('https://x.example/')).isEmpty,
          isTrue);
      expect(ConversionLink.parse(Uri.parse('/?amount=abc')).amount, isNull);
      expect(ConversionLink.parse(Uri.parse('/?amount=1e400')).amount, isNull);
    });

    test('writes the query, drops other parameters', () {
      const link = ConversionLink(from: 'EUR', to: 'JPY', amount: 50);
      expect(
        link.applyTo(Uri.parse('https://x.example/app/?utm=1#/')).toString(),
        'https://x.example/app/?from=EUR&to=JPY&amount=50',
      );
      expect(
        link
            .applyTo(Uri.parse('https://x.example/app/#/'), keepFragment: true)
            .toString(),
        'https://x.example/app/?from=EUR&to=JPY&amount=50#/',
      );
      expect(
        const ConversionLink().applyTo(webAppUri).toString(),
        'https://juadde.github.io/money_converter/',
      );
    });

    test('plain amounts', () {
      expect(plainAmount(50), '50');
      expect(plainAmount(1250.5), '1250.5');
      expect(plainAmount(0.1 + 0.2), '0.3');
      expect(plainAmount(100), '100');
      expect(plainAmount(0), '0');
    });
  });
}
