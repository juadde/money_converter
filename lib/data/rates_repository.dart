import '../models/rates.dart';
import 'rates_cache.dart';
import 'rates_source.dart';

class RatesUnavailableException implements Exception {
  RatesUnavailableException(this.cause);

  final Object? cause;

  @override
  String toString() => 'RatesUnavailableException($cause)';
}

/// Loads the rates: fresh cache, then each source in order, then stale cache.
/// A cache without the [supplementCurrencies] is not fresh.
///
/// The [supplementCurrencies], which the sources lack (the ECB has no NBKR
/// currency), are taken from [supplement], or from the cache if that fails.
/// The supplement never stops the rates from loading.
class RatesRepository {
  RatesRepository({
    required this.sources,
    required this.cache,
    this.supplement,
    this.supplementCurrencies = const {},
    this.cacheTtl = const Duration(hours: 1),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final List<RatesSource> sources;
  final RatesCache cache;
  final RatesSource? supplement;
  final Set<String> supplementCurrencies;
  final Duration cacheTtl;
  final DateTime Function() _now;

  Future<RatesSnapshot> load({bool forceRefresh = false}) async {
    final cached = cache.read();
    if (!forceRefresh &&
        cached != null &&
        _now().difference(cached.fetchedAt).abs() < cacheTtl &&
        _complete(cached)) {
      return cached;
    }

    Object? lastError;
    for (final source in sources) {
      try {
        final days = await source.fetch();
        if (days.isEmpty) throw const FormatException('Empty rates');
        final snapshot = RatesSnapshot(
          days: await _supplemented(days, source, cached),
          origin: source.id,
          fetchedAt: _now(),
        );
        await cache.write(snapshot);
        return snapshot;
      } catch (e) {
        lastError = e;
      }
    }

    if (cached != null) return cached.copyWith(stale: true);
    throw RatesUnavailableException(lastError);
  }

  /// False for rates saved without the [supplementCurrencies] (by a version
  /// before them, or when the supplement could not be read): they are
  /// downloaded again instead of waiting for the end of [cacheTtl].
  bool _complete(RatesSnapshot snapshot) =>
      supplement == null ||
      snapshot.latest.rates.keys.toSet().containsAll(supplementCurrencies);

  Future<List<DailyRates>> _supplemented(
    List<DailyRates> days,
    RatesSource source,
    RatesSnapshot? cached,
  ) async {
    final extraSource = supplement;
    if (extraSource == null || extraSource.id == source.id) return days;
    if (days.first.rates.keys.toSet().containsAll(supplementCurrencies)) {
      return days;
    }
    List<DailyRates>? extra;
    try {
      extra = await extraSource.fetch();
    } catch (_) {
      extra = cached?.days;
    }
    if (extra == null || extra.isEmpty) return days;
    return withCurrenciesFrom(days, extra, supplementCurrencies);
  }
}
