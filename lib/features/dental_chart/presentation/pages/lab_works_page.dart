import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_date_time_pickers.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../patients/data/models/patient_model.dart';
import '../../../patients/presentation/widgets/patient_lookup_panel.dart';
import '../../data/models/dental_chart_clinical_models.dart';
import '../providers/dental_chart_providers.dart';
import '../widgets/clinical_workflow_dialogs.dart';

class LabWorksPage extends ConsumerStatefulWidget {
  const LabWorksPage({super.key});

  @override
  ConsumerState<LabWorksPage> createState() => _LabWorksPageState();
}

class _LabWorksPageState extends ConsumerState<LabWorksPage> {
  final _toothController = TextEditingController();
  PatientModel? _selectedPatient;
  ClinicalLabCaseModel? _selectedCase;
  String? _status;
  String _labName = '';
  int? _doctorId;
  DateTime? _fromDate;
  DateTime? _toDate;
  String _toothNumber = '';

  @override
  void dispose() {
    _toothController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);

    if (!auth.hasPermission(PermissionKeys.patientsView) ||
        !auth.hasPermission(PermissionKeys.dentalChartView)) {
      return ScaffoldPage(
        content: AppEmptyState(
          title: l10n.accessDeniedTitle,
          message: l10n.accessDeniedMessage,
          icon: FluentIcons.blocked,
        ),
      );
    }

    return ScaffoldPage(
      header: PageHeader(title: Text(l10n.labWorks)),
      content: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final picker = PatientLookupPanel(
              title: l10n.patients,
              selectedPatient: _selectedPatient,
              onSelected: (patient) {
                setState(() {
                  _selectedPatient = patient;
                  _selectedCase = null;
                });
              },
            );
            final workspace = _LabWorksWorkspace(
              patient: _selectedPatient,
              selectedCase: _selectedCase,
              toothController: _toothController,
              toothNumber: _toothNumber,
              status: _status,
              labName: _labName,
              doctorId: _doctorId,
              fromDate: _fromDate,
              toDate: _toDate,
              onToothChanged: (value) {
                setState(() {
                  _toothNumber = value;
                  _selectedCase = null;
                });
              },
              onStatusChanged: (value) {
                setState(() {
                  _status = value;
                  _selectedCase = null;
                });
              },
              onLabNameChanged: (value) {
                setState(() {
                  _labName = value;
                  _selectedCase = null;
                });
              },
              onDoctorChanged: (value) {
                setState(() {
                  _doctorId = value;
                  _selectedCase = null;
                });
              },
              onFromDateChanged: (value) {
                setState(() {
                  _fromDate = value;
                  _selectedCase = null;
                });
              },
              onToDateChanged: (value) {
                setState(() {
                  _toDate = value;
                  _selectedCase = null;
                });
              },
              onSelectedCaseChanged: (value) {
                setState(() => _selectedCase = value);
              },
              onClearFilters: () {
                _toothController.clear();
                setState(() {
                  _toothNumber = '';
                  _status = null;
                  _labName = '';
                  _doctorId = null;
                  _fromDate = null;
                  _toDate = null;
                  _selectedCase = null;
                });
              },
            );

            if (constraints.maxWidth < 980) {
              return Column(
                children: [
                  SizedBox(height: 280, child: picker),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(child: workspace),
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 340, child: picker),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: workspace),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LabWorksWorkspace extends ConsumerWidget {
  const _LabWorksWorkspace({
    required this.patient,
    required this.selectedCase,
    required this.toothController,
    required this.toothNumber,
    required this.status,
    required this.labName,
    required this.doctorId,
    required this.fromDate,
    required this.toDate,
    required this.onToothChanged,
    required this.onStatusChanged,
    required this.onLabNameChanged,
    required this.onDoctorChanged,
    required this.onFromDateChanged,
    required this.onToDateChanged,
    required this.onSelectedCaseChanged,
    required this.onClearFilters,
  });

  final PatientModel? patient;
  final ClinicalLabCaseModel? selectedCase;
  final TextEditingController toothController;
  final String toothNumber;
  final String? status;
  final String labName;
  final int? doctorId;
  final DateTime? fromDate;
  final DateTime? toDate;
  final ValueChanged<String> onToothChanged;
  final ValueChanged<String?> onStatusChanged;
  final ValueChanged<String> onLabNameChanged;
  final ValueChanged<int?> onDoctorChanged;
  final ValueChanged<DateTime?> onFromDateChanged;
  final ValueChanged<DateTime?> onToDateChanged;
  final ValueChanged<ClinicalLabCaseModel> onSelectedCaseChanged;
  final VoidCallback onClearFilters;

  ClinicalLabCasesQuery _query() => ClinicalLabCasesQuery(
    patientUuid: patient?.uuid,
    toothNumber: toothNumber.trim(),
    status: status,
    labName: labName.trim(),
    doctorId: doctorId,
    fromDate: fromDate,
    toDate: toDate,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final query = _query();
    final cases = ref.watch(clinicalLabCasesProvider(query));
    final auth = ref.watch(authControllerProvider);
    final doctors = ref
        .watch(doctorSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final referenceSearch = ref.read(referenceSelectorSearchProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: 260,
                child: InfoLabel(
                  label: l10n.patients,
                  child: Text(
                    patient?.fullName ?? l10n.all,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FluentTheme.of(context).typography.bodyStrong,
                  ),
                ),
              ),
              SizedBox(
                width: 140,
                child: InfoLabel(
                  label: l10n.tooth,
                  child: TextBox(
                    controller: toothController,
                    placeholder: '11',
                    onChanged: onToothChanged,
                  ),
                ),
              ),
              SizedBox(
                width: 160,
                child: InfoLabel(
                  label: l10n.lab,
                  child: TextBox(
                    placeholder: l10n.lab,
                    onChanged: onLabNameChanged,
                  ),
                ),
              ),
              SizedBox(
                width: 170,
                child: AppSelectorField(
                  label: l10n.doctor,
                  value: doctorId?.toString() ?? '',
                  items: doctors,
                  search: referenceSearch.doctors,
                  filterLocally: false,
                  itemValue: (doctor) => doctor.id?.toString() ?? '',
                  itemLabel: (doctor) => doctor.name,
                  onChanged: (value) =>
                      onDoctorChanged(int.tryParse(value ?? '')),
                  onItemSelected: (doctor) => onDoctorChanged(doctor?.id),
                ),
              ),
              SizedBox(
                width: 170,
                child: InfoLabel(
                  label: l10n.status,
                  child: ComboBox<String>(
                    value: status,
                    isExpanded: true,
                    placeholder: Text(l10n.all),
                    items: [
                      ComboBoxItem(value: 'draft', child: Text(l10n.draft)),
                      ComboBoxItem(value: 'sent', child: Text(l10n.sent)),
                      ComboBoxItem(
                        value: 'received',
                        child: Text(l10n.received),
                      ),
                      ComboBoxItem(value: 'fitted', child: Text(l10n.fitted)),
                      ComboBoxItem(
                        value: 'cancelled',
                        child: Text(l10n.cancelled),
                      ),
                    ],
                    onChanged: onStatusChanged,
                  ),
                ),
              ),
              SizedBox(
                width: 150,
                child: AppDatePickerField(
                  label: l10n.from,
                  selected: fromDate,
                  onChanged: onFromDateChanged,
                ),
              ),
              SizedBox(
                width: 150,
                child: AppDatePickerField(
                  label: l10n.to,
                  selected: toDate,
                  onChanged: onToDateChanged,
                ),
              ),
              AppButton.subtle(
                label: l10n.clearFilters,
                icon: FluentIcons.clear_filter,
                compact: true,
                onPressed: onClearFilters,
              ),
              AppButton.secondary(
                label: l10n.refresh,
                icon: FluentIcons.refresh,
                compact: true,
                onPressed: () =>
                    ref.invalidate(clinicalLabCasesProvider(query)),
              ),
              if (auth.hasPermission(PermissionKeys.clinicalLabCasesManage))
                AppButton.primary(
                  label: l10n.labCase,
                  icon: FluentIcons.add,
                  compact: true,
                  onPressed: patient == null
                      ? null
                      : () =>
                            _openLabCaseDialog(context, ref, patient: patient),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: cases.when(
                  loading: () => const Center(child: ProgressRing()),
                  error: (error, _) => AppEmptyState(
                    title: l10n.operationFailed,
                    message: error.toString(),
                    icon: FluentIcons.error,
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return AppEmptyState(
                        title: l10n.labWorks,
                        message: l10n.clinicalLabCasesEmpty,
                        icon: FluentIcons.test_beaker,
                      );
                    }

                    return ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _LabCaseTile(
                          item: item,
                          selected: selectedCase?.uuid == item.uuid,
                          onPressed: () => onSelectedCaseChanged(item),
                        );
                      },
                    );
                  },
                ),
              ),
              if (selectedCase != null) ...[
                const SizedBox(width: AppSpacing.md),
                SizedBox(
                  width: 340,
                  child: _LabCaseDetails(
                    item: selectedCase!,
                    canManage: auth.hasPermission(
                      PermissionKeys.clinicalLabCasesManage,
                    ),
                    onEdit: () => _openLabCaseDialog(
                      context,
                      ref,
                      labCase: selectedCase!,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openLabCaseDialog(
    BuildContext context,
    WidgetRef ref, {
    PatientModel? patient,
    ClinicalLabCaseModel? labCase,
  }) async {
    final saved = await showClinicalLabCaseDialog(
      context: context,
      ref: ref,
      patientUuid: labCase?.patientUuid ?? patient!.uuid,
      visitUuid: labCase?.visitUuid,
      visitId: labCase?.visitId,
      doctorId: labCase?.doctorId,
      toothNumber: labCase?.toothNumber,
      surface: labCase?.surface,
      labCase: labCase,
    );
    if (saved != null) {
      ref.invalidate(clinicalLabCasesProvider(_query()));
      onSelectedCaseChanged(saved);
    }
  }
}

class _LabCaseTile extends StatelessWidget {
  const _LabCaseTile({
    required this.item,
    required this.selected,
    required this.onPressed,
  });

  final ClinicalLabCaseModel item;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final l10n = AppLocalizations.of(context);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: selected ? theme.accentColor : null,
      onPressed: onPressed,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.workType,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.bodyStrong,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  [
                    if (item.toothNumber?.isNotEmpty ?? false)
                      '${l10n.tooth} ${item.toothNumber}',
                    if (item.labName?.isNotEmpty ?? false) item.labName!,
                    if (item.dueAt != null) '${l10n.due}: ${_date(item.dueAt)}',
                  ].join(' / '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          AppStatusChip(label: localizedCodeLabel(context, item.status)),
        ],
      ),
    );
  }
}

class _LabCaseDetails extends ConsumerWidget {
  const _LabCaseDetails({
    required this.item,
    required this.canManage,
    required this.onEdit,
  });

  final ClinicalLabCaseModel item;
  final bool canManage;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = FluentTheme.of(context);
    final auth = ref.watch(authControllerProvider);
    final attachmentsQuery = ClinicalAttachmentsQuery(
      patientUuid: item.patientUuid,
      toothNumber: item.toothNumber ?? '',
      visitId: item.visitId,
      visitUuid: item.visitUuid,
    );
    final attachments = ref.watch(
      clinicalAttachmentsProvider(attachmentsQuery),
    );
    final canAddAttachment =
        auth.hasPermission(PermissionKeys.clinicalAttachmentsManage) &&
        item.visitUuid != null &&
        item.visitUuid!.isNotEmpty;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.workType,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.subtitle,
                ),
              ),
              AppStatusChip(label: localizedCodeLabel(context, item.status)),
              if (canManage)
                IconButton(
                  icon: const Icon(FluentIcons.edit),
                  onPressed: onEdit,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _DetailLine(
            label: AppLocalizations.of(context).patients,
            value: item.patientName ?? item.patientUuid,
          ),
          _DetailLine(
            label: AppLocalizations.of(context).doctor,
            value: item.doctorName ?? '-',
          ),
          _DetailLine(
            label: AppLocalizations.of(context).service,
            value: item.serviceName ?? item.workType,
          ),
          _DetailLine(
            label: AppLocalizations.of(context).tooth,
            value: item.toothNumbers.isEmpty
                ? (item.toothNumber ?? '-')
                : item.toothNumbers.join(', '),
          ),
          _DetailLine(
            label: AppLocalizations.of(context).surface,
            value: item.surface ?? '-',
          ),
          _DetailLine(
            label: AppLocalizations.of(context).dentition,
            value: item.dentitionType ?? '-',
          ),
          _DetailLine(
            label: AppLocalizations.of(context).lab,
            value: item.labSupplierName ?? item.labName ?? '-',
          ),
          _DetailLine(
            label: _txt(context, 'Lab invoice', 'فاتورة المخبر'),
            value:
                item.labPurchaseNumber ?? item.labSupplierInvoiceNumber ?? '-',
          ),
          _DetailLine(
            label: _txt(context, 'Expected lab cost', 'تكلفة مخبر متوقعة'),
            value: item.expectedLabCost.toStringAsFixed(2),
          ),
          _DetailLine(
            label: _txt(context, 'Actual lab cost', 'تكلفة مخبر فعلية'),
            value: item.actualLabCost.toStringAsFixed(2),
          ),
          _DetailLine(
            label: _txt(context, 'Lab payment status', 'حالة دفع المخبر'),
            value:
                '${item.labPaymentStatus} (${item.labPaidAmount.toStringAsFixed(2)} / ${item.labRemainingAmount.toStringAsFixed(2)})',
          ),
          _DetailLine(
            label: _txt(context, 'Patient sale', 'سعر البيع للمريض'),
            value: item.patientSaleAmount.toStringAsFixed(2),
          ),
          _DetailLine(
            label: _txt(context, 'Lab profit margin', 'هامش ربح المختبر'),
            value: item.labProfitMargin.toStringAsFixed(2),
          ),
          _DetailLine(
            label: AppLocalizations.of(context).color,
            value: item.shade ?? '-',
          ),
          _DetailLine(
            label: AppLocalizations.of(context).measurements,
            value: item.measurements ?? '-',
          ),
          _DetailLine(
            label: AppLocalizations.of(context).amount,
            value: item.cost.toStringAsFixed(2),
          ),
          _DetailLine(
            label: AppLocalizations.of(context).sent,
            value: _date(item.sentAt),
          ),
          _DetailLine(
            label: AppLocalizations.of(context).due,
            value: _date(item.dueAt),
          ),
          _DetailLine(
            label: AppLocalizations.of(context).received,
            value: _date(item.receivedAt ?? item.deliveredAt),
          ),
          _DetailLine(
            label: AppLocalizations.of(context).fitted,
            value: _date(item.fittedAt),
          ),
          _DetailLine(
            label: AppLocalizations.of(context).doctorNotes,
            value: item.doctorNotes ?? '-',
          ),
          _DetailLine(
            label: AppLocalizations.of(context).labNotes,
            value: item.labNotes ?? '-',
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context).attachments,
                  style: theme.typography.bodyStrong,
                ),
              ),
              if (auth.hasPermission(PermissionKeys.clinicalAttachmentsManage))
                IconButton(
                  icon: const Icon(FluentIcons.attach),
                  onPressed: canAddAttachment
                      ? () async {
                          final saved = await showClinicalAttachmentDialog(
                            context: context,
                            ref: ref,
                            patientUuid: item.patientUuid,
                            visitUuid: item.visitUuid!,
                            visitId: item.visitId,
                            toothNumber: item.toothNumber,
                            surface: item.surface,
                          );
                          if (saved != null) {
                            ref.invalidate(
                              clinicalAttachmentsProvider(attachmentsQuery),
                            );
                          }
                        }
                      : null,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          attachments.when(
            loading: () => const ProgressRing(),
            error: (error, _) => Text(error.toString()),
            data: (items) => items.isEmpty
                ? Text(AppLocalizations.of(context).noClinicalAttachmentsLinked)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final attachment in items.take(5))
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Text(
                            attachment.title.trim().isNotEmpty
                                ? attachment.title
                                : attachment.originalFilename ?? '-',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppLocalizations.of(context).notes,
            style: theme.typography.bodyStrong,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(item.notes?.isNotEmpty ?? false ? item.notes! : '-'),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: FluentTheme.of(context).typography.caption,
            ),
          ),
          Expanded(
            child: Text(value, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

String _date(DateTime? date) {
  return date == null ? '-' : date.toLocal().toString().split(' ').first;
}

String _txt(BuildContext context, String en, String ar) {
  return Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
}
