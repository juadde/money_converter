import 'dart:async' show FutureOr, unawaited;
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/config.dart';
import '../data/conversion_link.dart';
import '../data/rates_cache.dart';
import '../data/rates_repository.dart';
import '../l10n/app_strings.dart';
import '../models/rates.dart';
import '../ui/formatters.dart';

/// For [ProviderScope.retry]: no automatic retry when a provider fails.
/// Loading the rates already tries every source in turn and falls back to the
/// saved rates, and the error screen has its own retry button.
Duration? noAutomaticRetry(int retryCount, Object error) => null;

/// Overridden in `main()` with the real instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider not set'),
);

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final ratesRepositoryProvider = Provider<RatesRepository>((ref) {
  final client = ref.watch(httpClientProvider);
  return RatesRepository(
    sources: defaultSources(client),
    // On the web, one cache per level of the site (its path).
    cache: RatesCache(
      ref.watch(sharedPreferencesProvider),
      scope: kIsWeb ? Uri.base.path : '',
    ),
    supplement: defaultSupplement(client),
    supplementCurrencies: supplementCurrencies,
  );
});

final ratesProvider =
    AsyncNotifierProvider<RatesController, RatesSnapshot>(RatesController.new);

class RatesController extends AsyncNotifier<RatesSnapshot> {
  Future<void>? _running;

  /// Saved rates are shown at once, whatever their age; when they are not
  /// fresh, newer ones are downloaded meanwhile.
  @override
  FutureOr<RatesSnapshot> build() {
    final repository = ref.watch(ratesRepositoryProvider);
    final saved = repository.saved();
    if (saved == null) return repository.load();
    if (repository.isFresh(saved)) return saved;
    // After this build, which has to give the state first.
    unawaited(Future.microtask(() => _download(background: true)));
    return saved.copyWith(updating: true);
  }

  /// Forces a download, keeping what is on screen if it fails.
  Future<void> refresh() => _download();

  /// Downloads the rates when those on screen are old: called when the app
  /// comes back to the foreground, as it can stay open for days. On a computer
  /// that is every click on its window, so an unreachable supplement does not
  /// count here.
  Future<void> refreshIfOld() async {
    final shown = state.value;
    if (shown == null) {
      // Failed before: try again. Otherwise the first loading is under way.
      return state.hasError ? _download() : null;
    }
    if (ref.read(ratesRepositoryProvider).isRecent(shown)) return;
    return _download(background: true);
  }

  /// One download at a time. In the [background], nobody asked for it: the
  /// page shows that it is under way.
  Future<void> _download({bool background = false}) => _running ??=
      _load(background: background).whenComplete(() => _running = null);

  Future<void> _load({required bool background}) async {
    if (!ref.mounted) return;
    final previous = state.value;
    if (previous == null) {
      state = const AsyncLoading();
    } else if (background) {
      state = AsyncData(previous.copyWith(updating: true));
    }
    try {
      final snapshot =
          await ref.read(ratesRepositoryProvider).load(forceRefresh: true);
      if (ref.mounted) state = AsyncData(snapshot);
    } catch (e, stack) {
      if (!ref.mounted) return;
      state = previous == null
          ? AsyncError(e, stack)
          : AsyncData(previous.copyWith(updating: false));
    }
  }
}

class ConverterState {
  const ConverterState({
    required this.from,
    required this.to,
    required this.amountText,
  });

  final String from;
  final String to;
  final String amountText;

  ConverterState copyWith({String? from, String? to, String? amountText}) =>
      ConverterState(
        from: from ?? this.from,
        to: to ?? this.to,
        amountText: amountText ?? this.amountText,
      );
}

/// Conversion asked by the address of the web app (`?from=EUR&to=JPY&amount=50`),
/// null elsewhere or without one.
final conversionLinkProvider = Provider<ConversionLink?>((ref) {
  if (!kIsWeb) return null;
  final link = ConversionLink.parse(Uri.base);
  return link.isEmpty ? null : link;
});

final converterProvider =
    NotifierProvider<ConverterController, ConverterState>(
  ConverterController.new,
);

/// Selected pair and typed amount, remembered between launches.
class ConverterController extends Notifier<ConverterState> {
  static const _fromKey = 'from';
  static const _toKey = 'to';
  static const _amountKey = 'amount';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  ConverterState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    var from = prefs.getString(_fromKey) ?? 'EUR';
    var to = prefs.getString(_toKey) ?? 'AUD';
    var amountText = prefs.getString(_amountKey) ?? '100';

    // A link to a conversion wins over the remembered one, and is remembered.
    final link = ref.read(conversionLinkProvider);
    if (link != null) {
      // A link naming only one currency keeps the other, swapping the pair
      // when it names the other one.
      final linkFrom = link.from ?? (link.to == from ? to : from);
      final linkTo = link.to ?? (link.from == to ? from : to);
      if (linkFrom != linkTo) {
        from = linkFrom;
        to = linkTo;
      }
      if (link.amount case final amount?) {
        // Typed as in the app language, so that it is read back the same way.
        amountText = plainAmount(amount)
            .replaceFirst('.', decimalSeparatorOf(_languageCode()));
      }
      prefs
        ..setString(_fromKey, from)
        ..setString(_toKey, to)
        ..setString(_amountKey, amountText);
    }
    return ConverterState(from: from, to: to, amountText: amountText);
  }

  String _languageCode() =>
      ref.read(languageProvider)?.languageCode ??
      AppStrings.resolve(PlatformDispatcher.instance.locales).languageCode;

  /// [page] with the current conversion as its query.
  Uri link(Uri page, {bool keepFragment = false}) {
    final amount = parseAmount(
      state.amountText,
      decimalSeparator: decimalSeparatorOf(_languageCode()),
    );
    return ConversionLink(from: state.from, to: state.to, amount: amount)
        .applyTo(page, keepFragment: keepFragment);
  }

  void setAmount(String text) {
    state = state.copyWith(amountText: text);
    _prefs.setString(_amountKey, text);
  }

  void setFrom(String code) {
    if (code == state.to) return swap();
    _setPair(code, state.to);
  }

  void setTo(String code) {
    if (code == state.from) return swap();
    _setPair(state.from, code);
  }

  void swap() => _setPair(state.to, state.from);

  void _setPair(String from, String to) {
    state = state.copyWith(from: from, to: to);
    _prefs.setString(_fromKey, from);
    _prefs.setString(_toKey, to);
  }
}

/// Currencies picked lately, most recent first, remembered between launches:
/// shown first in the currency list, and as quick conversions.
final recentCurrenciesProvider =
    NotifierProvider<RecentCurrenciesController, List<String>>(
  RecentCurrenciesController.new,
);

class RecentCurrenciesController extends Notifier<List<String>> {
  static const _key = 'recent_currencies';
  static const maxLength = 6;

  @override
  List<String> build() =>
      ref.watch(sharedPreferencesProvider).getStringList(_key) ?? const [];

  void add(String code) {
    state = [code, ...state.where((c) => c != code)].take(maxLength).toList();
    ref.read(sharedPreferencesProvider).setStringList(_key, state);
  }
}

/// Language chosen in the app: null follows the device (English when the
/// device language has no translation).
final languageProvider =
    NotifierProvider<LanguageController, Locale?>(LanguageController.new);

class LanguageController extends Notifier<Locale?> {
  static const _key = 'language';

  @override
  Locale? build() {
    final code = ref.watch(sharedPreferencesProvider).getString(_key);
    return code != null && AppStrings.isSupported(code) ? Locale(code) : null;
  }

  /// [locale] null means "device language".
  Future<void> set(Locale? locale) async {
    state = locale;
    final prefs = ref.read(sharedPreferencesProvider);
    if (locale == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, locale.languageCode);
    }
  }
}

/// Light or dark theme chosen in the app; [ThemeMode.system] follows the
/// device.
final themeModeProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class ThemeModeController extends Notifier<ThemeMode> {
  static const _key = 'theme';

  @override
  ThemeMode build() =>
      switch (ref.watch(sharedPreferencesProvider).getString(_key)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  Future<void> set(ThemeMode mode) async {
    state = mode;
    final prefs = ref.read(sharedPreferencesProvider);
    if (mode == ThemeMode.system) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, mode.name);
    }
  }
}
