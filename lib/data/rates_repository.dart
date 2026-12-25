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

  /// The rates saved by the last download, whatever their age.
  RatesSnapshot? saved() => cache.read();

  /// True when [snapshot] was downloaded less than [cacheTtl] ago.
  bool isRecent(RatesSnapshot snapshot) =>
      _now().difference(snapshot.fetchedAt).abs() < cacheTtl;

  /// True when [snapshot] needs no download yet.
  bool isFresh(RatesSnapshot snapshot) =>
      isRecent(snapshot) && _complete(snapshot);

  Future<RatesSnapshot> load({bool forceRefresh = false}) async {
    final cached = saved();
    if (!forceRefresh && cached != null && isFresh(cached)) return cached;

    // Downloaded at the same time as the rates, not after them.
    final extra = _fetchSupplement();
    Object? lastError;
    for (final source in sources) {
      try {
        final days = await source.fetch();
        if (days.isEmpty) throw const FormatException('Empty rates');
        final snapshot = RatesSnapshot(
          days: await _supplemented(days, source, extra, cached),
          origin: source.id,
          fetchedAt: _now(),
        );
        await _save(snapshot);
        return snapshot;
      } catch (e) {
        lastError = e;
      }
    }

    if (cached != null) return cached.copyWith(stale: true);
    throw RatesUnavailableException(lastError);
  }

  /// Rates that cannot be saved (storage full or refused) are still good.
  Future<void> _save(RatesSnapshot snapshot) async {
    try {
      await cache.write(snapshot);
    } catch (_) {}
  }

  /// Days of the [supplement], null without one or when it fails.
  Future<List<DailyRates>?> _fetchSupplement() async {
    try {
      return await supplement?.fetch();
    } catch (_) {
      return null;
    }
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
    Future<List<DailyRates>?> fetched,
    RatesSnapshot? cached,
  ) async {
    if (supplement == null || supplement!.id == source.id) return days;
    if (days.first.rates.keys.toSet().containsAll(supplementCurrencies)) {
      return days;
    }
    final extra = await fetched ?? cached?.days;
    if (extra == null || extra.isEmpty) return days;
    return withCurrenciesFrom(days, extra, supplementCurrencies);
  }
}
