import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/euro_pegs.dart';
import '../models/nbkr.dart';
import 'flag_icon.dart';
import 'formatters.dart';

/// Opens a searchable list of currencies and returns the chosen code. The
/// [recent] currencies come first while nothing is searched.
Future<String?> showCurrencyPicker(
  BuildContext context, {
  required List<String> currencies,
  required String selected,
  List<String> recent = const [],
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (context) => _CurrencyPicker(
      currencies: currencies,
      selected: selected,
      recent: recent,
    ),
  );
}

/// Whether the search field takes the focus when the picker opens: yes with
/// a keyboard at hand (computer, web on a computer), not on a phone or a
/// tablet, where the on-screen keyboard would hide half of the list (the
/// recent currencies are usually picked without typing). On the web,
/// [defaultTargetPlatform] is the system of the browser.
bool searchHasFocusOnOpen(TargetPlatform platform) =>
    platform != TargetPlatform.android && platform != TargetPlatform.iOS;

class _CurrencyPicker extends StatefulWidget {
  const _CurrencyPicker({
    required this.currencies,
    required this.selected,
    required this.recent,
  });

  final List<String> currencies;
  final String selected;
  final List<String> recent;

  @override
  State<_CurrencyPicker> createState() => _CurrencyPickerState();
}

class _CurrencyPickerState extends State<_CurrencyPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final query = searchable(_query.trim());
    final matches = [
      for (final code in widget.currencies)
        if (query.isEmpty ||
            code.toLowerCase().contains(query) ||
            searchable(strings.currencyName(code)).contains(query))
          code,
    ];
    final recent = query.isEmpty
        ? [
            for (final code in widget.recent)
              if (widget.currencies.contains(code)) code,
          ]
        : const <String>[];

    // Section titles and currency codes, in display order.
    final entries = <({String? title, String? code})>[
      if (recent.isNotEmpty) ...[
        (title: strings.recentCurrencies, code: null),
        for (final code in recent) (title: null, code: code),
        (title: strings.allCurrencies, code: null),
      ],
      for (final code in matches) (title: null, code: code),
    ];

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                key: const Key('currency-search'),
                autofocus: searchHasFocusOnOpen(defaultTargetPlatform),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: strings.chooseCurrency,
                  hintText: strings.search,
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Expanded(
              child: matches.isEmpty
                  ? Center(child: Text(strings.noCurrencyFound))
                  : ListView.builder(
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final title = entry.title;
                        if (title != null) {
                          return _SectionTitle(title);
                        }
                        return _tile(context, strings, entry.code!);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, AppStrings strings, String code) {
    return ListTile(
      leading: CurrencyFlag(code, width: 32),
      title: Text(code),
      subtitle: Text(
        isEuroPegged(code)
            ? '${strings.currencyName(code)} · ${strings.fixedParity}'
            : isFromNbkr(code)
                ? '${strings.currencyName(code)} · ${strings.nbkrRate}'
                : strings.currencyName(code),
      ),
      trailing: code == widget.selected ? const Icon(Icons.check) : null,
      selected: code == widget.selected,
      onTap: () => Navigator.of(context).pop(code),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
