import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/models/global_search_result.dart';
import '../providers/global_search_provider.dart';

class GlobalSearchBox extends ConsumerStatefulWidget {
  const GlobalSearchBox({super.key});

  @override
  ConsumerState<GlobalSearchBox> createState() => _GlobalSearchBoxState();
}

class _GlobalSearchBoxState extends ConsumerState<GlobalSearchBox> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = _query.trim();
    final results = ref.watch(globalSearchProvider(query));
    final isSearching =
        query.length >= globalSearchMinimumLength && results.isLoading;
    final currentResults = results.maybeWhen(
      data: (items) => items,
      orElse: () => const <GlobalSearchResult>[],
    );
    final theme = FluentTheme.of(context);

    return SizedBox(
      height: 38,
      child: AutoSuggestBox<GlobalSearchResult>(
        controller: _controller,
        items: _items(context, currentResults),
        sorter: (_, items) => items,
        leadingIcon: Padding(
          padding: const EdgeInsetsDirectional.only(start: 2),
          child: Icon(
            FluentIcons.search,
            size: 16,
            color: theme.resources.textFillColorSecondary,
          ),
        ),
        trailingIcon: isSearching
            ? const Padding(
                padding: EdgeInsetsDirectional.only(end: 10),
                child: SizedBox(width: 14, height: 14, child: ProgressRing()),
              )
            : null,
        placeholder: l10n.globalSearchHint,
        placeholderStyle: theme.typography.body?.copyWith(
          color: theme.resources.textFillColorSecondary,
        ),
        style: theme.typography.body,
        decoration: WidgetStatePropertyAll(
          BoxDecoration(
            color: theme.resources.controlFillColorDefault,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: theme.resources.controlStrokeColorDefault,
            ),
          ),
        ),
        highlightColor: theme.accentColor.lightest.withValues(alpha: 0.16),
        noResultsFoundBuilder: (context) => Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Text(
            query.length < globalSearchMinimumLength
                ? l10n.globalSearchMinChars
                : l10n.globalSearchNoResults,
            style: FluentTheme.of(context).typography.caption,
          ),
        ),
        onChanged: (value, reason) {
          if (reason != TextChangedReason.userInput &&
              reason != TextChangedReason.cleared) {
            return;
          }
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 320), () {
            if (mounted) {
              setState(() => _query = value);
            }
          });
        },
        onSelected: (item) {
          final result = item.value;
          if (result == null) {
            return;
          }
          _controller.clear();
          setState(() => _query = '');
          context.go(result.route);
        },
      ),
    );
  }

  List<AutoSuggestBoxItem<GlobalSearchResult>> _items(
    BuildContext context,
    List<GlobalSearchResult> results,
  ) {
    return [
      for (final result in results)
        AutoSuggestBoxItem<GlobalSearchResult>(
          value: result,
          label:
              '${_moduleLabel(context, result.module)} ${result.title} '
              '${result.subtitle}',
          child: _SearchResultTile(result: result),
        ),
    ];
  }
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({required this.result});

  final GlobalSearchResult result;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(_moduleIcon(result.module), size: 16),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  result.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.bodyStrong,
                ),
                if (result.subtitle.isNotEmpty)
                  Text(
                    result.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption,
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            _moduleLabel(context, result.module),
            style: theme.typography.caption?.copyWith(
              color: theme.accentColor.defaultBrushFor(theme.brightness),
            ),
          ),
        ],
      ),
    );
  }
}

String _moduleLabel(BuildContext context, GlobalSearchModule module) {
  final l10n = AppLocalizations.of(context);
  return switch (module) {
    GlobalSearchModule.patients => l10n.patients,
    GlobalSearchModule.appointments => l10n.appointments,
    GlobalSearchModule.visits => l10n.visits,
    GlobalSearchModule.invoices => l10n.invoices,
    GlobalSearchModule.treatmentPlans => l10n.treatmentPlans,
  };
}

IconData _moduleIcon(GlobalSearchModule module) {
  return switch (module) {
    GlobalSearchModule.patients => FluentIcons.people,
    GlobalSearchModule.appointments => FluentIcons.calendar,
    GlobalSearchModule.visits => FluentIcons.clipboard_list,
    GlobalSearchModule.invoices => FluentIcons.invoice,
    GlobalSearchModule.treatmentPlans => FluentIcons.test_plan,
  };
}
