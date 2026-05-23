import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/permission_gate.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/patient_list_query.dart';
import '../../data/models/patient_model.dart';
import '../../data/models/patient_tag_model.dart';
import '../providers/patients_providers.dart';
import '../widgets/patient_form_dialog.dart';
import '../widgets/patient_status_badge.dart';

class PatientsListPage extends ConsumerStatefulWidget {
  const PatientsListPage({super.key});

  @override
  ConsumerState<PatientsListPage> createState() => _PatientsListPageState();
}

class _PatientsListPageState extends ConsumerState<PatientsListPage> {
  final _searchController = TextEditingController();
  final _phoneController = TextEditingController();
  final _fileNumberController = TextEditingController();
  final _doctorController = TextEditingController();
  final _inactiveDaysController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    _phoneController.dispose();
    _fileNumberController.dispose();
    _doctorController.dispose();
    _inactiveDaysController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final patients = ref.watch(patientsListProvider);
    final tags = ref.watch(patientTagsProvider);
    final query = ref.watch(patientListQueryProvider);
    final viewMode = ref.watch(patientListViewModeProvider);

    if (!auth.hasPermission(PermissionKeys.patientsView)) {
      return ScaffoldPage(
        content: AppEmptyState(
          title: l10n.accessDeniedTitle,
          message: l10n.accessDeniedMessage,
          icon: FluentIcons.blocked,
        ),
      );
    }

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.patients)),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(patientsListProvider),
            ),
            const SizedBox(width: AppSpacing.sm),
            PermissionGate(
              permission: PermissionKeys.patientsCreate,
              child: AppButton.primary(
                label: l10n.addPatient,
                icon: FluentIcons.add,
                compact: true,
                onPressed: _createPatient,
              ),
            ),
          ],
        ),
      ),
      content: Column(
        children: [
          _Filters(
            searchController: _searchController,
            phoneController: _phoneController,
            fileNumberController: _fileNumberController,
            doctorController: _doctorController,
            inactiveDaysController: _inactiveDaysController,
            tags: tags.maybeWhen(
              data: (items) => items,
              orElse: () => const [],
            ),
            query: query,
            viewMode: viewMode,
            onChanged: _setQuery,
            onViewModeChanged: (mode) {
              ref.read(patientListViewModeProvider.notifier).setMode(mode);
            },
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: patients.when(
                loading: () => AppTable<PatientModel>(
                  loading: true,
                  columns: _columns(),
                  rows: const [],
                ),
                error: (error, _) => InfoBar(
                  title: Text(l10n.operationFailed),
                  content: Text(error.toString()),
                  severity: InfoBarSeverity.error,
                ),
                data: (rows) {
                  if (rows.isEmpty) {
                    return AppEmptyState(
                      title: l10n.noPatientsTitle,
                      message: l10n.noPatientsMessage,
                      icon: FluentIcons.people,
                      actionLabel:
                          auth.hasPermission(PermissionKeys.patientsCreate)
                          ? l10n.addPatient
                          : null,
                      onActionPressed:
                          auth.hasPermission(PermissionKeys.patientsCreate)
                          ? _createPatient
                          : null,
                    );
                  }

                  return viewMode == PatientListViewMode.table
                      ? SingleChildScrollView(
                          child: AppTable<PatientModel>(
                            columns: _columns(),
                            rows: rows,
                            onRowPressed: (patient) =>
                                _openProfile(patient.uuid),
                          ),
                        )
                      : _PatientCards(
                          patients: rows,
                          canEdit: auth.hasPermission(
                            PermissionKeys.patientsUpdate,
                          ),
                          canDelete: auth.hasPermission(
                            PermissionKeys.patientsDelete,
                          ),
                          onOpen: _openProfile,
                          onEdit: _editPatient,
                          onDelete: _deletePatient,
                        );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<AppTableColumn<PatientModel>> _columns() {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final canEdit = auth.hasPermission(PermissionKeys.patientsUpdate);
    final canDelete = auth.hasPermission(PermissionKeys.patientsDelete);

    return [
      AppTableColumn<PatientModel>(
        label: l10n.avatar,
        width: 58,
        cellBuilder: (context, patient) => CircleAvatar(
          child: Text(patient.fullName.isEmpty ? '?' : patient.fullName[0]),
        ),
      ),
      AppTableColumn<PatientModel>(
        label: l10n.fileNumber,
        cellBuilder: (context, patient) => Text(patient.fileNumber),
      ),
      AppTableColumn<PatientModel>(
        label: l10n.fullName,
        flex: 2,
        cellBuilder: (context, patient) => Text(patient.fullName),
      ),
      AppTableColumn<PatientModel>(
        label: l10n.phone,
        cellBuilder: (context, patient) => Text(patient.phone),
      ),
      AppTableColumn<PatientModel>(
        label: l10n.lastVisit,
        cellBuilder: (context, patient) =>
            Text(_dateOrDash(patient.lastVisitAt)),
      ),
      AppTableColumn<PatientModel>(
        label: l10n.nextAppointment,
        cellBuilder: (context, patient) =>
            Text(_dateOrDash(patient.nextAppointmentAt)),
      ),
      AppTableColumn<PatientModel>(
        label: l10n.balance,
        cellBuilder: (context, patient) =>
            Text(patient.balance?.toStringAsFixed(2) ?? '-'),
      ),
      AppTableColumn<PatientModel>(
        label: l10n.status,
        cellBuilder: (context, patient) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PatientStatusBadge(status: patient.status),
            if (patient.hasPendingSync) ...[
              const SizedBox(height: AppSpacing.xxs),
              AppStatusChip(
                label: l10n.pendingSync,
                tone: AppStatusTone.warning,
              ),
            ],
          ],
        ),
      ),
      AppTableColumn<PatientModel>(
        label: l10n.tags,
        flex: 2,
        cellBuilder: (context, patient) => Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xxs,
          children: [
            for (final tag in patient.tags)
              AppStatusChip(label: tag.name, tone: AppStatusTone.neutral),
          ],
        ),
      ),
      AppTableColumn<PatientModel>(
        label: l10n.actions,
        width: 120,
        cellBuilder: (context, patient) {
          if (!canEdit && !canDelete) {
            return const Text('-');
          }
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canEdit)
                IconButton(
                  icon: const Icon(FluentIcons.edit),
                  onPressed: () => _editPatient(patient),
                ),
              if (canDelete)
                IconButton(
                  icon: const Icon(FluentIcons.blocked),
                  onPressed: () => _deletePatient(patient),
                ),
            ],
          );
        },
      ),
    ];
  }

  void _setQuery(PatientListQuery query) {
    ref.read(patientListQueryProvider.notifier).setQuery(query);
  }

  Future<void> _createPatient() async {
    final patient = await showPatientFormDialog(context: context, ref: ref);
    if (patient != null && mounted) {
      context.go(RoutePaths.patientProfile(patient.uuid));
    }
  }

  Future<void> _editPatient(PatientModel patient) async {
    await showPatientFormDialog(context: context, ref: ref, patient: patient);
  }

  Future<void> _deletePatient(PatientModel patient) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.archive,
      message: l10n.deletePatientMessage(patient.fullName),
      confirmLabel: l10n.archive,
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final deleted = await ref
        .read(patientFormControllerProvider.notifier)
        .delete(patient);
    if (deleted && mounted) {
      await AppToast.show(
        context,
        title: l10n.archived,
        type: AppToastType.success,
      );
    }
  }

  void _openProfile(String uuid) {
    context.go(RoutePaths.patientProfile(uuid));
  }

  String _dateOrDash(DateTime? date) {
    return date == null ? '-' : date.toLocal().toString().split(' ').first;
  }
}

class _Filters extends ConsumerWidget {
  const _Filters({
    required this.searchController,
    required this.phoneController,
    required this.fileNumberController,
    required this.doctorController,
    required this.inactiveDaysController,
    required this.tags,
    required this.query,
    required this.viewMode,
    required this.onChanged,
    required this.onViewModeChanged,
  });

  final TextEditingController searchController;
  final TextEditingController phoneController;
  final TextEditingController fileNumberController;
  final TextEditingController doctorController;
  final TextEditingController inactiveDaysController;
  final List<PatientTagModel> tags;
  final PatientListQuery query;
  final PatientListViewMode viewMode;
  final ValueChanged<PatientListQuery> onChanged;
  final ValueChanged<PatientListViewMode> onViewModeChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final doctors = ref
        .watch(doctorSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final referenceSearch = ref.read(referenceSelectorSearchProvider);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: AppCard(
        child: Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            SizedBox(
              width: 260,
              child: InfoLabel(
                label: l10n.search,
                child: TextBox(
                  controller: searchController,
                  placeholder: l10n.searchPatientsHint,
                  onChanged: (value) =>
                      onChanged(query.copyWith(search: value)),
                ),
              ),
            ),
            SizedBox(
              width: 190,
              child: InfoLabel(
                label: l10n.phone,
                child: TextBox(
                  controller: phoneController,
                  onChanged: (value) => onChanged(query.copyWith(phone: value)),
                ),
              ),
            ),
            SizedBox(
              width: 170,
              child: InfoLabel(
                label: l10n.fileNumber,
                child: TextBox(
                  controller: fileNumberController,
                  onChanged: (value) =>
                      onChanged(query.copyWith(fileNumber: value)),
                ),
              ),
            ),
            SizedBox(
              width: 140,
              child: AppSelectorField(
                label: l10n.doctor,
                value: query.doctorUuid ?? '',
                placeholder: l10n.doctor,
                items: doctors,
                search: referenceSearch.doctors,
                filterLocally: false,
                itemValue: (doctor) => doctor.uuid,
                itemLabel: (doctor) => doctor.name,
                onChanged: (value) {
                  doctorController.text = '';
                  onChanged(
                    query.copyWith(
                      doctorUuid: value,
                      clearDoctor: value == null || value.trim().isEmpty,
                    ),
                  );
                },
                onItemSelected: (doctor) {
                  doctorController.text = doctor?.id?.toString() ?? '';
                  onChanged(
                    query.copyWith(
                      doctorId: doctor?.id,
                      doctorUuid: doctor?.uuid,
                      clearDoctor: doctor == null,
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              width: 130,
              child: InfoLabel(
                label: l10n.inactiveDays,
                child: TextBox(
                  controller: inactiveDaysController,
                  placeholder: '30',
                  onChanged: (value) => onChanged(
                    query.copyWith(
                      inactiveDays: int.tryParse(value),
                      clearInactiveDays: value.trim().isEmpty,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 150,
              child: InfoLabel(
                label: l10n.status,
                child: ComboBox<String>(
                  value: query.status,
                  isExpanded: true,
                  placeholder: Text(l10n.all),
                  items: [
                    ComboBoxItem(value: 'active', child: Text(l10n.active)),
                    ComboBoxItem(value: 'inactive', child: Text(l10n.inactive)),
                    ComboBoxItem(value: 'blocked', child: Text(l10n.blocked)),
                    ComboBoxItem(value: 'vip', child: Text(l10n.vip)),
                  ],
                  onChanged: (value) => onChanged(
                    query.copyWith(status: value, clearStatus: value == null),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 155,
              child: InfoLabel(
                label: l10n.sort,
                child: ComboBox<String>(
                  value: query.sort,
                  isExpanded: true,
                  items: [
                    ComboBoxItem(value: 'newest', child: Text(l10n.newest)),
                    ComboBoxItem(value: 'name', child: Text(l10n.name)),
                    ComboBoxItem(
                      value: 'last_visit',
                      child: Text(l10n.lastVisit),
                    ),
                    ComboBoxItem(
                      value: 'debt_amount',
                      child: Text(l10n.debtAmount),
                    ),
                  ],
                  onChanged: (value) => onChanged(query.copyWith(sort: value)),
                ),
              ),
            ),
            Checkbox(
              checked: query.hasDebt,
              content: Text(l10n.hasDebt),
              onChanged: (checked) =>
                  onChanged(query.copyWith(hasDebt: checked ?? false)),
            ),
            ToggleSwitch(
              checked: viewMode == PatientListViewMode.cards,
              content: Text(
                viewMode == PatientListViewMode.cards
                    ? l10n.cardView
                    : l10n.tableView,
              ),
              onChanged: (checked) => onViewModeChanged(
                checked ? PatientListViewMode.cards : PatientListViewMode.table,
              ),
            ),
            if (tags.isNotEmpty)
              SizedBox(
                width: 520,
                child: InfoLabel(
                  label: l10n.tags,
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final tag in tags)
                        Checkbox(
                          checked: query.tagIds.contains(tag.id),
                          content: Text(tag.name),
                          onChanged: (checked) {
                            final nextTagIds = {...query.tagIds};
                            if (checked ?? false) {
                              nextTagIds.add(tag.id);
                            } else {
                              nextTagIds.remove(tag.id);
                            }
                            onChanged(
                              query.copyWith(tagIds: nextTagIds.toList()),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            AppButton.subtle(
              label: l10n.clearFilters,
              icon: FluentIcons.clear_filter,
              compact: true,
              onPressed: () {
                searchController.clear();
                phoneController.clear();
                fileNumberController.clear();
                doctorController.clear();
                inactiveDaysController.clear();
                onChanged(const PatientListQuery());
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PatientCards extends StatelessWidget {
  const _PatientCards({
    required this.patients,
    required this.canEdit,
    required this.canDelete,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final List<PatientModel> patients;
  final bool canEdit;
  final bool canDelete;
  final ValueChanged<String> onOpen;
  final ValueChanged<PatientModel> onEdit;
  final ValueChanged<PatientModel> onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 360,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        mainAxisExtent: 230,
      ),
      itemCount: patients.length,
      itemBuilder: (context, index) {
        final patient = patients[index];
        return AppCard(
          onPressed: () => onOpen(patient.uuid),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    child: Text(
                      patient.fullName.isEmpty ? '?' : patient.fullName[0],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      patient.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FluentTheme.of(context).typography.bodyStrong,
                    ),
                  ),
                  PatientStatusBadge(status: patient.status),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text('${l10n.fileNumber}: ${patient.fileNumber}'),
              Text('${l10n.phone}: ${patient.phone}'),
              Text(
                '${l10n.balance}: ${patient.balance?.toStringAsFixed(2) ?? '-'}',
              ),
              if (patient.hasPendingSync) ...[
                const SizedBox(height: AppSpacing.sm),
                AppStatusChip(
                  label: l10n.pendingSync,
                  tone: AppStatusTone.warning,
                ),
              ],
              const Spacer(),
              if (canEdit || canDelete)
                Row(
                  children: [
                    if (canEdit)
                      AppButton.secondary(
                        label: l10n.edit,
                        compact: true,
                        icon: FluentIcons.edit,
                        onPressed: () => onEdit(patient),
                      ),
                    if (canEdit && canDelete)
                      const SizedBox(width: AppSpacing.sm),
                    if (canDelete)
                      AppButton.danger(
                        label: l10n.archive,
                        compact: true,
                        icon: FluentIcons.blocked,
                        onPressed: () => onDelete(patient),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}
