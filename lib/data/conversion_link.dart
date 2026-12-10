/// Links that open the web app on a conversion, such as
/// `https://juadde.github.io/money_converter/?from=EUR&to=JPY&amount=50`.
library;

/// Address of the web app (GitHub Pages), where the links of the other
/// platforms lead.
final webAppUri = Uri.parse('https://juadde.github.io/money_converter/');

final _currencyCode = RegExp(r'^[A-Za-z]{3}$');

/// A conversion carried by the query of a link. Each part is optional.
class ConversionLink {
  const ConversionLink({this.from, this.to, this.amount});

  /// Reads the `from`, `to` and `amount` parameters of [uri]; a missing or
  /// invalid one is null. The amount uses a dot as decimal mark.
  factory ConversionLink.parse(Uri uri) {
    final query = uri.queryParameters;
    String? code(String key) {
      final value = query[key]?.trim() ?? '';
      return _currencyCode.hasMatch(value) ? value.toUpperCase() : null;
    }

    final amount = double.tryParse(query['amount']?.trim() ?? '');
    return ConversionLink(
      from: code('from'),
      to: code('to'),
      amount: amount != null && amount.isFinite && amount >= 0 ? amount : null,
    );
  }

  final String? from;
  final String? to;
  final double? amount;

  bool get isEmpty => from == null && to == null && amount == null;

  /// [page] with this conversion as its query (other parameters are
  /// dropped). Its fragment is kept only when [keepFragment] is true.
  Uri applyTo(Uri page, {bool keepFragment = false}) {
    final query = {
      if (from case final from?) 'from': from,
      if (to case final to?) 'to': to,
      if (amount case final amount?) 'amount': plainAmount(amount),
    };
    return Uri(
      scheme: page.scheme,
      userInfo: page.userInfo,
      host: page.host,
      port: page.hasPort ? page.port : null,
      path: page.path,
      queryParameters: query.isEmpty ? null : query,
      fragment: keepFragment && page.hasFragment ? page.fragment : null,
    );
  }
}

/// [value] with a dot as decimal mark, no grouping and no trailing zeros
/// (at most 6 decimals): `50`, `1250.5`.
String plainAmount(double value) {
  final text = value.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
  return text.isEmpty || text == '-0' ? '0' : text;
}
