import 'package:intl/intl.dart' show DateFormat, NumberFormat;

String _fixed(double value, int digits, String locale) {
  final format = NumberFormat.decimalPattern(locale)
    ..minimumFractionDigits = digits
    ..maximumFractionDigits = digits;
  return format.format(value);
}

/// Currencies without minor units (ISO 4217): amounts have no decimals.
const _zeroDecimalCurrencies = {'ISK', 'JPY', 'KMF', 'KRW', 'XAF', 'XOF', 'XPF'};

/// Number of decimals of an amount in [currency]: 0 for the currencies
/// without minor units (JPY, KRW...), 2 otherwise.
int currencyDecimals(String currency) =>
    _zeroDecimalCurrencies.contains(currency) ? 0 : 2;

/// A converted amount, with the decimals of its currency (two by default).
String formatAmount(double value, String locale, {String? currency}) =>
    _fixed(value, currency == null ? 2 : currencyDecimals(currency), locale);

/// An exchange rate: more decimals for small values.
String formatRate(double value, String locale) {
  final digits = value >= 100
      ? 2
      : value >= 1
          ? 4
          : value >= 0.01
              ? 5
              : 6;
  return _fixed(value, digits, locale);
}

/// A fixed parity, with all its significant decimals (110.265, 655.957).
String formatParity(double value, String locale) {
  final format = NumberFormat.decimalPattern(locale)
    ..minimumFractionDigits = 0
    ..maximumFractionDigits = 5;
  return format.format(value);
}

/// A signed percentage such as `+1.25 %`.
String formatPercent(double value, String locale) {
  final sign = value > 0 ? '+' : '';
  return '$sign${_fixed(value, 2, locale)} %';
}

String formatDate(DateTime date, String locale) =>
    DateFormat.yMMMd(locale).format(date);

String formatShortDate(DateTime date, String locale) =>
    DateFormat.MMMd(locale).format(date);

/// Decimal mark of [locale]: "." in English, "," in French...
String decimalSeparatorOf(String locale) =>
    NumberFormat.decimalPattern(locale).symbols.DECIMAL_SEP;

/// Reads what the user typed, accepting both `,` and `.` as decimal mark and
/// spaces, `,` or `.` as thousands separators:
/// - with both marks, the last one is the decimal mark (`1,234.56`,
///   `1.234,56`);
/// - a mark repeated between groups of three digits groups thousands
///   (`1,000,000`);
/// - a single mark followed by exactly three digits (`1,000`, `1.000`) groups
///   thousands, unless it is the [decimalSeparator] of the user's language;
/// - otherwise it is the decimal mark (`12,5`, `0,001`).
double? parseAmount(String text, {String decimalSeparator = '.'}) {
  final cleaned = text.replaceAll(RegExp("[\\s\u00a0\u202f'’]"), '');
  if (cleaned.isEmpty) return null;
  final normalized = _normalizeMarks(cleaned, decimalSeparator);
  if (normalized == null) return null;
  final value = double.tryParse(normalized);
  if (value == null || value.isNaN || value.isInfinite || value < 0) {
    return null;
  }
  return value;
}

String? _normalizeMarks(String text, String decimalSeparator) {
  if (!RegExp(r'^[0-9.,]+$').hasMatch(text)) return null;
  final lastComma = text.lastIndexOf(',');
  final lastDot = text.lastIndexOf('.');
  if (lastComma >= 0 && lastDot >= 0) {
    final decimal = lastComma > lastDot ? ',' : '.';
    final group = decimal == ',' ? '.' : ',';
    final integerPart = text.substring(0, text.lastIndexOf(decimal));
    if (integerPart.contains(decimal) || !_isGrouped(integerPart, group)) {
      return null;
    }
    return '${integerPart.replaceAll(group, '')}.'
        '${text.substring(text.lastIndexOf(decimal) + 1)}';
  }
  if (lastComma < 0 && lastDot < 0) return text;
  final mark = lastComma >= 0 ? ',' : '.';
  final grouped = _isGrouped(text, mark) && text.contains(mark);
  if (mark.allMatches(text).length > 1) {
    return grouped ? text.replaceAll(mark, '') : null;
  }
  if (grouped && mark != decimalSeparator) return text.replaceAll(mark, '');
  return text.replaceAll(mark, '.');
}

/// True when [text] is digits, possibly grouped by three with [mark]
/// (`1,234,567`); the first group does not start with 0.
bool _isGrouped(String text, String mark) {
  if (!text.contains(mark)) return RegExp(r'^[0-9]+$').hasMatch(text);
  final escaped = RegExp.escape(mark);
  return RegExp('^[1-9][0-9]{0,2}($escaped[0-9]{3})+\$').hasMatch(text);
}

const _accents = {
  'a': 'àáâãäåāăą',
  'c': 'çćč',
  'd': 'ďđ',
  'e': 'èéêëēėęě',
  'g': 'ğģ',
  'i': 'ìíîïīį',
  'k': 'ķ',
  'l': 'łļľ',
  'n': 'ñńņň',
  'o': 'òóôõöøő',
  'r': 'ŕř',
  's': 'śşšș',
  't': 'ţťț',
  'u': 'ùúûüūůűų',
  'y': 'ýÿ',
  'z': 'źżž',
  'ss': 'ß',
};

final _plainLetters = {
  for (final MapEntry(key: plain, value: accented) in _accents.entries)
    for (final letter in accented.split('')) letter: plain,
};

/// [text] in lower case without accents, to search in the languages of the
/// app from any keyboard: `Złoty` and `zloty` give the same.
String searchable(String text) => text
    .toLowerCase()
    .split('')
    .map((letter) => _plainLetters[letter] ?? letter)
    .join();

/// Country whose flag stands for a currency: the first two letters of an
/// ISO 4217 code are the country code, EUR gives the EU flag. Null for the
/// currencies shared by several countries (CFA and CFP francs).
String? flagCountryOf(String currency) {
  if (currency == 'EUR') return 'EU';
  if (const {'XOF', 'XAF', 'XPF'}.contains(currency)) return null;
  if (!RegExp(r'^[A-Z]{2}').hasMatch(currency)) return null;
  return currency.substring(0, 2);
}
