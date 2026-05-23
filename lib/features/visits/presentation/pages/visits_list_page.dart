import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/utils/display_name.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/visit_filters.dart';
import '../../data/models/visit_model.dart';
import '../providers/visits_providers.dart';
import '../widgets/visit_form_dialog.dart';
import '../widgets/visit_status_badge.dart';

class VisitsListPage extends ConsumerStatefulWidget {
  const VisitsListPage({super.key});

  @override
  ConsumerState<VisitsListPage> createState() => _VisitsListPageState();
}

class _VisitsListPageState extends ConsumerState<VisitsListPage> {
  late final TextEditingController _patientUuidController;
  late final TextEditingController _doctorIdController;
  late final TextEditingController _doctorUuidController;
  String? _status;

  @override
  void initState() {
    super.initState();
    final filters = ref.read(visitFiltersProvider);
    _patientUuidController = TextEditingController(
      text: filters.patientUuid ?? '',
    );
    _doctorIdController = TextEditingController(
      text: filters.doctorId?.toString() ?? '',
    );
    _doctorUuidController = TextEditingController(
      text: filters.doctorUuid ?? '',
    );
    _status = filters.status;
  }

  @override
  void dispose() {
    _patientUuidController.dispose();
    _doctorIdController.dispose();
    _doctorUuidController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final visits = ref.watch(visitsListProvider);

    if (!auth.hasPermission(PermissionKeys.visitsView)) {
      return ScaffoldPage(
        content: AppEmptyState(
          title: l10n.accessDeniedTitle,
          message: l10n.accessDeniedMessage,
          icon: FluentIcons.lock,
        ),
      );
    }

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.visits)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(visitsListProvider),
            ),
            if (auth.hasPermission(PermissionKeys.visitsCreate)) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.primary(
                label: l10n.createVisit,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => _create(context),
              ),
            ],
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            _FiltersCard(
              patientUuidController: _patientUuidController,
              doctorIdController: _doctorIdController,
              doctorUuidController: _doctorUuidController,
              status: _status,
              onStatusChanged: (value) => setState(() => _status = value),
              onApply: _applyFilters,
              onClear: _clearFilters,
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: visits.when(
                loading: () => AppTable<VisitModel>(
                  loading: true,
                  rows: const [],
                  columns: _columns(context),
                ),
                error: (error, _) => AppEmptyState(
                  title: l10n.operationFailed,
                  message: error.toString(),
                  icon: FluentIcons.error,
                  actionLabel: l10n.retry,
                  onActionPressed: () => ref.invalidate(visitsListProvider),
                ),
                data: (rows) => AppTable<VisitModel>(
                  rows: rows,
                  columns: _columns(context),
                  onRowPressed: (visit) =>
                      context.go(RoutePaths.visitDetails(visit.uuid)),
                  emptyState: AppEmptyState(
                    title: l10n.noVisitsTitle,
                    message: l10n.noVisitsMessage,
                    icon: FluentIcons.clipboard_list,
                    actionLabel: auth.hasPermission(PermissionKeys.visitsCreate)
                        ? l10n.createVisit
                        : null,
                    onActionPressed:
                        auth.hasPermission(PermissionKeys.visitsCreate)
                        ? () => _create(context)
                        : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<AppTableColumn<VisitModel>> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return [
      AppTableColumn(
        label: l10n.visitDate,
        flex: 2,
        cellBuilder: (_, visit) => Text(_dateTime(visit.visitDate)),
      ),
      AppTableColumn(
        label: l10n.patient,
        flex: 2,
        cellBuilder: (_, visit) => Text(visit.patientName ?? visit.patientUuid),
      ),
      AppTableColumn(
        label: l10n.doctor,
        cellBuilder: (_, visit) => Text(
          displayNamedReference(l10n.doctor, visit.doctorId, visit.doctorName),
        ),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, visit) => VisitStatusBadge(status: visit.status),
      ),
      AppTableColumn(
        label: l10n.teethInvolved,
        flex: 2,
        cellBuilder: (_, visit) => Text(
          visit.teeth.isEmpty
              ? '-'
              : visit.teeth.map((tooth) => tooth.toothNumber).join(', '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      AppTableColumn(
        label: l10n.syncStatus,
        cellBuilder: (_, visit) => Text(
          visit.syncStatus == VisitSyncStatus.synced
              ? l10n.syncOnline
              : l10n.pendingSync,
        ),
      ),
    ];
  }

  void _applyFilters() {
    ref
        .read(visitFiltersProvider.notifier)
        .setFilters(
          VisitFilters(
            patientUuid: _patientUuidController.text.trim().isEmpty
                ? null
                : _patientUuidController.text.trim(),
            doctorId: int.tryParse(_doctorIdController.text.trim()),
            doctorUuid: _doctorUuidController.text.trim().isEmpty
                ? null
                : _doctorUuidController.text.trim(),
            status: _status,
          ),
        );
  }

  void _clearFilters() {
    _patientUuidController.clear();
    _doctorIdController.clear();
    _doctorUuidController.clear();
    setState(() => _status = null);
    ref.read(visitFiltersProvider.notifier).setFilters(VisitFilters());
  }

  Future<void> _create(BuildContext context) async {
    final saved = await showVisitFormDialog(context: context, ref: ref);
    if (saved != null && context.mounted) {
      context.go(RoutePaths.visitDetails(saved.uuid));
    }
  }
}

class _FiltersCard extends ConsumerWidget {
  const _FiltersCard({
    required this.patientUuidController,
    required this.doctorIdController,
    required this.doctorUuidController,
    required this.status,
    required this.onStatusChanged,
    required this.onApply,
    required this.onClear,
  });

  final TextEditingController patientUuidController;
  final TextEditingController doctorIdController;
  final TextEditingController doctorUuidController;
  final String? status;
  final ValueChanged<String?> onStatusChanged;
  final VoidCallback onApply;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final patients = ref
        .watch(patientSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final doctors = ref
        .watch(doctorSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final referenceSearch = ref.read(referenceSelectorSearchProvider);

    return AppCard(
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          SizedBox(
            width: 260,
            child: AppSelectorField(
              label: l10n.patient,
              value: patientUuidController.text,
              items: patients,
              search: referenceSearch.patients,
              filterLocally: false,
              itemValue: (patient) => patient.uuid,
              itemLabel: (patient) => patient.fullName,
              onChanged: (value) {
                patientUuidController.text = value ?? '';
              },
            ),
          ),
          SizedBox(
            width: 170,
            child: AppSelectorField(
              label: l10n.doctor,
              value: doctorUuidController.text,
              items: doctors,
              search: referenceSearch.doctors,
              filterLocally: false,
              itemValue: (doctor) => doctor.uuid,
              itemLabel: (doctor) => doctor.name,
              onChanged: (value) {
                doctorUuidController.text = value ?? '';
              },
              onItemSelected: (doctor) {
                doctorIdController.text = doctor?.id?.toString() ?? '';
                doctorUuidController.text = doctor?.uuid ?? '';
              },
            ),
          ),
          SizedBox(
            width: 180,
            child: AppDropdownField<String>(
              label: l10n.status,
              value: status,
              placeholder: l10n.allStatuses,
              items: const ['draft', 'completed', 'cancelled'],
              itemLabel: (item) => _statusLabel(l10n, item),
              onChanged: onStatusChanged,
            ),
          ),
          AppButton.primary(
            label: l10n.search,
            icon: FluentIcons.search,
            compact: true,
            onPressed: onApply,
          ),
          AppButton.secondary(
            label: l10n.clearFilters,
            icon: FluentIcons.clear_filter,
            compact: true,
            onPressed: onClear,
          ),
        ],
      ),
    );
  }

  String _statusLabel(AppLocalizations l10n, String status) {
    return switch (status) {
      'completed' => l10n.completed,
      'cancelled' => l10n.cancelled,
      _ => l10n.draft,
    };
  }
}

String _dateTime(DateTime date) {
  final local = date.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} '
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}
