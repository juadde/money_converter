import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/conversion_link.dart';
import '../l10n/app_strings.dart';
import '../models/euro_pegs.dart';
import '../models/nbkr.dart';
import '../models/rates.dart';
import '../state/providers.dart';
import 'address_bar.dart';
import 'currency_picker.dart';
import 'flag_icon.dart';
import 'formatters.dart';
import 'rate_chart.dart';

/// From this window width, the converter and the history are side by side.
const wideLayoutWidth = 900.0;

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _refreshKey = GlobalKey<RefreshIndicatorState>();
  // They keep their state (focus, period) when a resized window goes from one
  // layout to the other.
  final _converterKey = GlobalKey();
  final _historyKey = GlobalKey();
  late final TextEditingController _amountController;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _amountController =
        TextEditingController(text: ref.read(converterProvider).amountText);
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(ratesProvider.notifier).refreshIfOld(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _showInAddressBar());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _refresh() => ref.read(ratesProvider.notifier).refresh();

  /// Puts the converted amount (without the currency code) in the clipboard.
  Future<void> _copy(BuildContext context, String value) async {
    final messenger = ScaffoldMessenger.of(context);
    final strings = AppStrings.of(context);
    await Clipboard.setData(ClipboardData(text: value));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(strings.copied(value))));
  }

  /// Puts a link to the current conversion in the clipboard.
  Future<void> _copyLink(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final strings = AppStrings.of(context);
    final link = ref
        .read(converterProvider.notifier)
        .link(kIsWeb ? Uri.base : webAppUri);
    await Clipboard.setData(ClipboardData(text: link.toString()));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(strings.linkCopied)));
  }

  /// Keeps the conversion in the address of the web app, ready to share or
  /// bookmark.
  void _showInAddressBar() {
    if (!kIsWeb || !mounted) return;
    final controller = ref.read(converterProvider.notifier);
    replaceAddressBarUrl((page) => controller.link(page, keepFragment: true));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final rates = ref.watch(ratesProvider);
    ref.listen(converterProvider, (_, __) => _showInAddressBar());
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= wideLayoutWidth;
    final padding = EdgeInsets.symmetric(
      horizontal: math.max(16.0, (width - (wide ? 1120 : 560)) / 2),
      vertical: 16,
    );

    return Scaffold(
      appBar: AppBar(
        // Smaller rather than cut on a phone (long in some languages).
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(strings.appTitle),
        ),
        actions: [
          IconButton(
            key: const Key('copy-link'),
            icon: const Icon(Icons.link),
            tooltip: strings.copyLink,
            onPressed: () => _copyLink(context),
          ),
          const _LanguageMenu(),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: strings.refresh,
            onPressed: () => _refreshKey.currentState?.show(),
          ),
        ],
        // Saved rates on screen, newer ones on their way. The space is always
        // there, so that nothing moves.
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: rates.value?.updating ?? false
              ? const LinearProgressIndicator(
                  key: Key('updating'),
                  minHeight: 2,
                )
              : const SizedBox(height: 2),
        ),
      ),
      body: RefreshIndicator(
        key: _refreshKey,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          children: rates.when(
            data: (snapshot) => _content(context, snapshot, wide: wide),
            loading: () => const [
              SizedBox(
                height: 320,
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (error, _) => [_ErrorView(onRetry: _refresh)],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    RatesSnapshot snapshot, {
    required bool wide,
  }) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final locale = strings.localeName;
    final converter = ref.watch(converterProvider);
    final controller = ref.read(converterProvider.notifier);
    final currencies = snapshot.currencies;

    // A remembered currency may have been dropped by the ECB since.
    final from = currencies.contains(converter.from) ? converter.from : 'EUR';
    final to = currencies.contains(converter.to) ? converter.to : 'EUR';

    final rate = snapshot.latest.rate(from, to);
    final amount = parseAmount(
      converter.amountText,
      decimalSeparator: decimalSeparatorOf(locale),
    );
    final converted = (rate == null || amount == null)
        ? null
        : formatAmount(amount * rate, locale, currency: to);
    final resultText = converted == null ? '—' : '$converted $to';

    // Quick conversions into the recently picked currencies.
    final recent = ref.watch(recentCurrenciesProvider);
    final others = [
      for (final code in recent)
        if (code != from &&
            code != to &&
            snapshot.latest.rate(from, code) != null)
          code,
    ].take(4).toList();

    void remember(String code) =>
        ref.read(recentCurrenciesProvider.notifier).add(code);

    Future<void> pick(String current, void Function(String) onPicked) async {
      final code = await showCurrencyPicker(
        context,
        currencies: currencies,
        selected: current,
        recent: recent,
      );
      if (code != null) {
        onPicked(code);
        remember(code);
      }
    }

    final converterCards = <Widget>[
      Card(
        key: _converterKey,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _CurrencyButton(
                    key: const Key('from-currency'),
                    code: from,
                    onPressed: () => pick(from, controller.setFrom),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      key: const Key('amount'),
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[0-9.,\s]'),
                        ),
                      ],
                      textAlign: TextAlign.end,
                      style: theme.textTheme.headlineSmall,
                      decoration: InputDecoration(
                        labelText: strings.amount,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: controller.setAmount,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: IconButton.filledTonal(
                  key: const Key('swap'),
                  icon: const Icon(Icons.swap_vert),
                  tooltip: strings.swap,
                  onPressed: controller.swap,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _CurrencyButton(
                    key: const Key('to-currency'),
                    code: to,
                    onPressed: () => pick(to, controller.setTo),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    // A tap copies the converted amount.
                    child: Tooltip(
                      message: strings.copyResult,
                      child: InkWell(
                        key: const Key('copy-result'),
                        borderRadius: BorderRadius.circular(4),
                        onTap: converted == null
                            ? null
                            : () => _copy(context, converted),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: strings.result,
                            border: const OutlineInputBorder(),
                            suffixIcon: const Icon(Icons.copy_outlined, size: 18),
                            suffixIconConstraints:
                                const BoxConstraints(minWidth: 36),
                          ),
                          // Read again by screen readers whenever it changes.
                          child: Semantics(
                            liveRegion: true,
                            // A long amount gets smaller: cut, it would
                            // read as another one.
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text(
                                resultText,
                                key: const Key('result'),
                                maxLines: 1,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (rate != null) ...[
                const SizedBox(height: 12),
                Text(
                  '1 $from = ${formatRate(rate, locale)} $to',
                  key: const Key('unit-rate'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              for (final code in {from, to})
                if (isEuroPegged(code)) ...[
                  const SizedBox(height: 4),
                  Text(
                    strings.parityNote(
                      code,
                      formatParity(euroPegs[code]!, locale),
                    ),
                    key: Key('parity-$code'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ] else if (isFromNbkr(code)) ...[
                  const SizedBox(height: 4),
                  Text(
                    strings.nbkrNote(code),
                    key: Key('nbkr-$code'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
            ],
          ),
        ),
      ),
      if (amount != null && others.isNotEmpty) ...[
        const SizedBox(height: 12),
        _OtherCurrenciesCard(
          rates: snapshot.latest,
          amount: amount,
          from: from,
          codes: others,
          onSelect: (code) {
            controller.setTo(code);
            remember(code);
          },
        ),
      ],
    ];
    final history = _HistoryCard(
      key: _historyKey,
      snapshot: snapshot,
      from: from,
      to: to,
      chartHeight: wide ? 260 : 180,
    );

    return [
      if (snapshot.stale) ...[
        _OfflineBanner(text: strings.offline),
        const SizedBox(height: 12),
      ],
      if (wide)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Column(children: converterCards)),
            const SizedBox(width: 12),
            Expanded(child: history),
          ],
        )
      else ...[
        ...converterCards,
        const SizedBox(height: 12),
        history,
      ],
      const SizedBox(height: 16),
      Text(
        '${strings.ratesOf(formatDate(snapshot.latest.date, locale))} · '
        '${strings.sourceLabel(snapshot.origin)}',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 4),
      Text(
        strings.disclaimer,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    ];
  }
}

class _CurrencyButton extends StatelessWidget {
  const _CurrencyButton({super.key, required this.code, this.onPressed});

  final String code;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Tooltip(
      message: strings.currencyName(code),
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(116, 60),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CurrencyFlag(code),
            const SizedBox(width: 6),
            Text(code, style: Theme.of(context).textTheme.titleMedium),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }
}

/// The amount converted into a few other currencies; a tap makes one the
/// target currency.
class _OtherCurrenciesCard extends StatelessWidget {
  const _OtherCurrenciesCard({
    required this.rates,
    required this.amount,
    required this.from,
    required this.codes,
    required this.onSelect,
  });

  final DailyRates rates;
  final double amount;
  final String from;
  final List<String> codes;
  final ValueChanged<String> onSelect;

  String _converted(String code, String locale) {
    final value = amount * rates.rate(from, code)!;
    return '${formatAmount(value, locale, currency: code)} $code';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final locale = strings.localeName;
    return Card(
      key: const Key('other-currencies'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.otherCurrencies, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            for (final code in codes)
              ListTile(
                key: Key('other-$code'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: CurrencyFlag(code, width: 28),
                title: Text(
                  strings.currencyName(code),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  _converted(code, locale),
                  style: theme.textTheme.titleMedium,
                ),
                onTap: () => onSelect(code),
              ),
          ],
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.cloud_off, color: scheme.onTertiaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: scheme.onTertiaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(Icons.cloud_off, size: 48, color: theme.colorScheme.error),
          const SizedBox(height: 16),
          Text(
            strings.loadError,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(strings.loadErrorHint, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(strings.retry),
          ),
        ],
      ),
    );
  }
}

/// Past values of the selected pair, with a period selector.
class _HistoryCard extends StatefulWidget {
  const _HistoryCard({
    super.key,
    required this.snapshot,
    required this.from,
    required this.to,
    required this.chartHeight,
  });

  final RatesSnapshot snapshot;
  final String from;
  final String to;
  final double chartHeight;

  @override
  State<_HistoryCard> createState() => _HistoryCardState();
}

class _HistoryCardState extends State<_HistoryCard> {
  int _periodDays = 30;
  int? _selected;

  // Computed only when the pair, the period or the rates change: this card is
  // also rebuilt at every key typed in the amount.
  late List<RatePoint> _points;
  late List<double> _values;

  void _readHistory() {
    _points = widget.snapshot
        .history(widget.from, widget.to, maxDays: _periodDays);
    _values = [for (final point in _points) point.value];
    _selected = null;
  }

  @override
  void initState() {
    super.initState();
    _readHistory();
  }

  @override
  void didUpdateWidget(_HistoryCard old) {
    super.didUpdateWidget(old);
    if (old.from != widget.from ||
        old.to != widget.to ||
        old.snapshot != widget.snapshot) {
      _readHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final locale = strings.localeName;
    final points = _points;
    final selected = _selected;

    final children = <Widget>[
      Text(
        '${strings.history} · ${widget.from}/${widget.to}',
        style: theme.textTheme.titleMedium,
      ),
      const SizedBox(height: 8),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: SegmentedButton<int>(
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: [
            ButtonSegment(value: 7, label: Text(strings.oneWeek)),
            ButtonSegment(value: 30, label: Text(strings.oneMonth)),
            ButtonSegment(value: 90, label: Text(strings.threeMonths)),
          ],
          selected: {_periodDays},
          onSelectionChanged: (value) => setState(() {
            _periodDays = value.first;
            _readHistory();
          }),
        ),
      ),
      const SizedBox(height: 12),
    ];

    if (points.length < 2) {
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(strings.notEnoughHistory, textAlign: TextAlign.center),
        ),
      );
    } else {
      final values = _values;
      final shown = points[selected ?? points.length - 1];
      final change = (points.last.value - points.first.value) /
          points.first.value *
          100;
      var low = values.first;
      var high = values.first;
      for (final v in values) {
        low = math.min(low, v);
        high = math.max(high, v);
      }
      final first = points.first;
      final last = points.last;

      children.addAll([
        Row(
          children: [
            Expanded(
              child: Text(
                '${formatDate(shown.date, locale)} · '
                '${formatRate(shown.value, locale)}',
                key: const Key('chart-value'),
                style: theme.textTheme.bodyMedium,
              ),
            ),
            Icon(
              change > 0
                  ? Icons.trending_up
                  : change < 0
                      ? Icons.trending_down
                      : Icons.trending_flat,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 6),
            Text(
              formatPercent(change, locale),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: widget.chartHeight,
          // What the drawing shows, for screen readers.
          child: Semantics(
            container: true,
            image: true,
            label: '${strings.history} ${widget.from}/${widget.to}: '
                '${formatDate(first.date, locale)}, '
                '${formatRate(first.value, locale)}; '
                '${formatDate(last.date, locale)}, '
                '${formatRate(last.value, locale)}; '
                '${formatPercent(change, locale)}',
            child: RateChart(
              values: values,
              minLabel: formatRate(low, locale),
              maxLabel: formatRate(high, locale),
              selectedIndex: selected,
              onSelect: (index) {
                if (index != _selected) setState(() => _selected = index);
              },
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              formatShortDate(points.first.date, locale),
              style: theme.textTheme.labelSmall,
            ),
            Text(
              formatShortDate(points.last.date, locale),
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ]);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

/// App bar menu to pick the language; the choice is remembered.
class _LanguageMenu extends ConsumerWidget {
  const _LanguageMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final current = ref.watch(languageProvider)?.languageCode;

    PopupMenuItem<String> item(String value, Widget leading, String label) {
      return PopupMenuItem<String>(
        key: Key('language-$value'),
        value: value,
        child: Row(
          children: [
            SizedBox(
              width: 36,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: leading,
              ),
            ),
            Expanded(child: Text(label)),
            if (value == (current ?? 'system'))
              const Padding(
                padding: EdgeInsets.only(left: 12),
                child: Icon(Icons.check, size: 20),
              ),
          ],
        ),
      );
    }

    return PopupMenuButton<String>(
      key: const Key('language-menu'),
      icon: const Icon(Icons.translate),
      tooltip: strings.language,
      onSelected: (value) => ref
          .read(languageProvider.notifier)
          .set(value == 'system' ? null : Locale(value)),
      itemBuilder: (context) => [
        item(
          'system',
          const Icon(Icons.smartphone, size: 20),
          strings.deviceLanguage,
        ),
        const PopupMenuDivider(),
        for (final locale in AppStrings.supportedLocales)
          item(
            locale.languageCode,
            LanguageFlag(locale.languageCode),
            AppStrings.languageNames[locale.languageCode] ??
                locale.languageCode,
          ),
      ],
    );
  }
}
