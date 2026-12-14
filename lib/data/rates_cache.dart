import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/rates.dart';
import 'rates_json.dart';

/// Keeps the last downloaded rates on the device for offline use.
///
/// [scope] separates apps that share the same storage: on the web, the
/// levels of the site (root, /preprod/, /alpha/, /edge/) share the browser
/// storage of their origin, and one level must not show the rates another
/// version saved.
class RatesCache {
  RatesCache(this._prefs, {String scope = ''})
      : _key = scope.isEmpty ? _baseKey : '$_baseKey@$scope';

  static const _baseKey = 'rates_cache_v1';

  final SharedPreferences _prefs;
  final String _key;

  RatesSnapshot? read() {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return RatesSnapshot(
        days: daysFromJson(map['days']),
        origin: map['origin'] as String,
        fetchedAt: DateTime.parse(map['fetchedAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(RatesSnapshot snapshot) => _prefs.setString(
        _key,
        jsonEncode({
          'origin': snapshot.origin,
          'fetchedAt': snapshot.fetchedAt.toIso8601String(),
          'days': daysToJson(snapshot.days),
        }),
      );
}
