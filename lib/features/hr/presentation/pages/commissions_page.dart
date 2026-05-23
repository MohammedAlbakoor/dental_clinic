import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../inventory/presentation/widgets/inventory_widgets.dart';
import '../../data/models/hr_models.dart';
import '../providers/hr_providers.dart';

class CommissionsPage extends ConsumerWidget {
  const CommissionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final commissions = ref.watch(commissionsProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () => context.go(RoutePaths.doctors),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.doctorCommissions)),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: commissions.when(
          loading: () => AppTable<CommissionModel>(
            loading: true,
            rows: const [],
            columns: _columns(context),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<CommissionModel>(
            rows: rows,
            columns: _columns(context),
            emptyState: AppEmptyState(
              title: l10n.commissions,
              message: l10n.noDataMessage,
              icon: FluentIcons.payment_card,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<CommissionModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: l10n.name,
        flex: 2,
        cellBuilder: (_, row) => Text(row.doctorName),
      ),
      AppTableColumn(
        label: l10n.revenue,
        cellBuilder: (_, row) => Text(inventoryMoney(row.revenueAmount)),
      ),
      AppTableColumn(
        label: l10n.commissionDue,
        cellBuilder: (_, row) => Text(inventoryMoney(row.commissionAmount)),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, row) => AppStatusChip(
          label: localizedCodeLabel(context, row.status),
          tone: row.status == 'paid'
              ? AppStatusTone.success
              : AppStatusTone.warning,
        ),
      ),
    ];
  }
}
