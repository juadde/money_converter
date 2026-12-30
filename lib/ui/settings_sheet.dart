import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../state/providers.dart';
import 'flag_icon.dart';

/// Opens the settings: theme and language. A choice applies at once, behind
/// the panel, which stays open.
Future<void> showSettings(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (context) => const _SettingsSheet(),
  );
}

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final language = ref.watch(languageProvider)?.languageCode;

    Widget languageTile(String? code, Widget leading, String label) {
      final selected = code == language;
      return ListTile(
        key: Key('language-${code ?? 'system'}'),
        leading: SizedBox(width: 32, child: Center(child: leading)),
        title: Text(label),
        trailing: selected ? const Icon(Icons.check) : null,
        selected: selected,
        onTap: () => ref
            .read(languageProvider.notifier)
            .set(code == null ? null : Locale(code)),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(strings.theme),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SegmentedButton<ThemeMode>(
              key: const Key('theme'),
              // The check mark and the default padding would leave too little
              // room for the labels on a small phone.
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text(strings.themeSystem),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text(strings.themeLight),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text(strings.themeDark),
                ),
              ],
              selected: {ref.watch(themeModeProvider)},
              onSelectionChanged: (selection) =>
                  ref.read(themeModeProvider.notifier).set(selection.single),
            ),
          ),
          _SectionTitle(strings.language),
          languageTile(
            null,
            const Icon(Icons.smartphone, size: 20),
            strings.deviceLanguage,
          ),
          for (final locale in AppStrings.supportedLocales)
            languageTile(
              locale.languageCode,
              LanguageFlag(locale.languageCode),
              AppStrings.languageNames[locale.languageCode] ??
                  locale.languageCode,
            ),
        ],
      ),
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
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.titleSmall
              ?.copyWith(color: theme.colorScheme.primary),
        ),
      ),
    );
  }
}
