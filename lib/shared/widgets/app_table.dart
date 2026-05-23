import 'package:fluent_ui/fluent_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_radii.dart';
import '../../core/theme/app_spacing.dart';
import 'app_empty_state.dart';
import 'skeleton_loader.dart';

class AppTableColumn<T> {
  const AppTableColumn({
    required this.label,
    required this.cellBuilder,
    this.width,
    this.flex = 1,
    this.alignment = AlignmentDirectional.centerStart,
  });

  final String label;
  final Widget Function(BuildContext context, T row) cellBuilder;
  final double? width;
  final int flex;
  final AlignmentGeometry alignment;
}

class AppTable<T> extends StatefulWidget {
  const AppTable({
    required this.columns,
    required this.rows,
    this.loading = false,
    this.onRowPressed,
    this.emptyState,
    super.key,
  });

  final List<AppTableColumn<T>> columns;
  final List<T> rows;
  final bool loading;
  final ValueChanged<T>? onRowPressed;
  final Widget? emptyState;

  @override
  State<AppTable<T>> createState() => _AppTableState<T>();
}

class _AppTableState<T> extends State<AppTable<T>> {
  final _horizontalController = ScrollController();

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = FluentTheme.of(context);

    if (widget.loading) {
      return SkeletonLoader.list();
    }

    if (widget.rows.isEmpty) {
      return widget.emptyState ??
          AppEmptyState(
            title: l10n.noDataTitle,
            message: l10n.noDataMessage,
            icon: FluentIcons.table,
          );
    }

    final minWidth = widget.columns.fold<double>(
      0,
      (width, column) => width + (column.width ?? column.flex * 128),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        return Scrollbar(
          controller: _horizontalController,
          child: SingleChildScrollView(
            controller: _horizontalController,
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: constraints.maxWidth > 0
                    ? constraints.maxWidth
                    : minWidth,
              ),
              child: SizedBox(
                width: constraints.maxWidth > minWidth
                    ? constraints.maxWidth
                    : minWidth,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      border: Border.all(
                        color: theme.resources.cardStrokeColorDefault,
                      ),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Column(
                      children: [
                        _AppTableHeader<T>(columns: widget.columns),
                        for (final row in widget.rows)
                          _AppTableRow<T>(
                            columns: widget.columns,
                            row: row,
                            onPressed: widget.onRowPressed == null
                                ? null
                                : () => widget.onRowPressed?.call(row),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AppTableHeader<T> extends StatelessWidget {
  const _AppTableHeader({required this.columns});

  final List<AppTableColumn<T>> columns;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return Container(
      constraints: const BoxConstraints(minHeight: 42),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.md),
      color: theme.resources.subtleFillColorSecondary,
      child: Row(
        children: [
          for (final column in columns)
            _TableCellShell<T>(
              column: column,
              child: Text(
                column.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption?.copyWith(
                  color: theme.resources.textFillColorSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AppTableRow<T> extends StatefulWidget {
  const _AppTableRow({
    required this.columns,
    required this.row,
    this.onPressed,
  });

  final List<AppTableColumn<T>> columns;
  final T row;
  final VoidCallback? onPressed;

  @override
  State<_AppTableRow<T>> createState() => _AppTableRowState<T>();
}

class _AppTableRowState<T> extends State<_AppTableRow<T>> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: widget.onPressed == null
          ? MouseCursor.defer
          : SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: theme.fastAnimationDuration,
          curve: theme.animationCurve,
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: _hovered && widget.onPressed != null
                ? Color.alphaBlend(
                    AppColors.medicalAccent.lightest.withValues(alpha: 0.10),
                    theme.cardColor,
                  )
                : theme.cardColor,
            border: Border(
              top: BorderSide(color: theme.resources.cardStrokeColorDefault),
            ),
          ),
          child: Row(
            children: [
              for (final column in widget.columns)
                _TableCellShell<T>(
                  column: column,
                  child: column.cellBuilder(context, widget.row),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TableCellShell<T> extends StatelessWidget {
  const _TableCellShell({required this.column, required this.child});

  final AppTableColumn<T> column;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final content = Align(alignment: column.alignment, child: child);

    if (column.width != null) {
      return SizedBox(width: column.width, child: content);
    }

    return Expanded(flex: column.flex, child: content);
  }
}
