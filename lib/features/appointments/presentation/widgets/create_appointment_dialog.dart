import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_date_time_pickers.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../../patients/data/models/patient_model.dart';
import '../../../patients/presentation/widgets/patient_status_policy.dart';
import '../../data/models/appointment_model.dart';
import '../providers/appointments_providers.dart';

Future<AppointmentModel?> showCreateAppointmentDialog({
  required BuildContext context,
  required WidgetRef ref,
  AppointmentModel? appointment,
  String? patientUuid,
  String? patientName,
  String? patientStatus,
  DateTime? startAt,
  DateTime? endAt,
  int? doctorId,
  String? doctorUuid,
  int? chairId,
}) {
  return showDialog<AppointmentModel>(
    context: context,
    barrierDismissible: false,
    builder: (context) => CreateAppointmentDialog(
      appointment: appointment,
      patientUuid: patientUuid,
      patientName: patientName,
      patientStatus: patientStatus,
      startAt: startAt,
      endAt: endAt,
      doctorId: doctorId,
      doctorUuid: doctorUuid,
      chairId: chairId,
    ),
  );
}

class CreateAppointmentDialog extends ConsumerStatefulWidget {
  const CreateAppointmentDialog({
    this.appointment,
    this.patientUuid,
    this.patientName,
    this.patientStatus,
    this.startAt,
    this.endAt,
    this.doctorId,
    this.doctorUuid,
    this.chairId,
    super.key,
  });

  final AppointmentModel? appointment;
  final String? patientUuid;
  final String? patientName;
  final String? patientStatus;
  final DateTime? startAt;
  final DateTime? endAt;
  final int? doctorId;
  final String? doctorUuid;
  final int? chairId;

  @override
  ConsumerState<CreateAppointmentDialog> createState() =>
      _CreateAppointmentDialogState();
}

class _CreateAppointmentDialogState
    extends ConsumerState<CreateAppointmentDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _patientUuidController;
  late final TextEditingController _patientNameController;
  late final TextEditingController _doctorController;
  late final TextEditingController _doctorUuidController;
  late final TextEditingController _chairController;
  late final TextEditingController _branchController;
  late final TextEditingController _notesController;
  late final TextEditingController _internalNotesController;
  late final TextEditingController _repeatRuleController;
  late final TextEditingController _patientStatusOverrideReasonController;
  late DateTime _startDate;
  late DateTime _startTime;
  late DateTime _endDate;
  late DateTime _endTime;
  DateTime? _reminderDate;
  DateTime? _reminderTime;
  late String _type;
  late String _status;
  late bool _isWaitingList;
  late bool _isEmergency;
  late bool _patientStatusOverride;
  String? _patientStatus;

  @override
  void initState() {
    super.initState();
    final item = widget.appointment;
    final start = item?.startAt.toLocal() ?? widget.startAt ?? _nextHalfHour();
    final end =
        item?.endAt.toLocal() ??
        widget.endAt ??
        start.add(const Duration(minutes: 30));
    _titleController = TextEditingController(text: item?.title ?? '');
    _patientUuidController = TextEditingController(
      text: item?.patientUuid ?? widget.patientUuid ?? '',
    );
    _patientNameController = TextEditingController(
      text: item?.patientName ?? widget.patientName ?? '',
    );
    _doctorController = TextEditingController(
      text: (item?.doctorId ?? widget.doctorId)?.toString() ?? '',
    );
    _doctorUuidController = TextEditingController(
      text: item?.doctorUuid ?? widget.doctorUuid ?? '',
    );
    _chairController = TextEditingController(
      text: (item?.chairId ?? widget.chairId)?.toString() ?? '',
    );
    _branchController = TextEditingController(
      text:
          item?.branchId?.toString() ??
          selectedBranchIdValue(
            ref.read(selectedBranchIdProvider),
          )?.toString() ??
          '',
    );
    _notesController = TextEditingController(text: item?.notes ?? '');
    _internalNotesController = TextEditingController(
      text: item?.internalNotes ?? '',
    );
    _repeatRuleController = TextEditingController(text: item?.repeatRule ?? '');
    _patientStatusOverrideReasonController = TextEditingController(
      text: item?.patientStatusOverrideReason ?? '',
    );
    _startDate = start;
    _startTime = start;
    _endDate = end;
    _endTime = end;
    _reminderDate = item?.reminderAt?.toLocal();
    _reminderTime = item?.reminderAt?.toLocal();
    _type = item?.appointmentType ?? 'consultation';
    _status = item?.status ?? 'new';
    _isWaitingList = item?.isWaitingList ?? false;
    _isEmergency = item?.isEmergency ?? false;
    _patientStatusOverride = item?.patientStatusOverride ?? false;
    _patientStatus = item?.patientStatus ?? widget.patientStatus;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _patientUuidController.dispose();
    _patientNameController.dispose();
    _doctorController.dispose();
    _doctorUuidController.dispose();
    _chairController.dispose();
    _branchController.dispose();
    _notesController.dispose();
    _internalNotesController.dispose();
    _repeatRuleController.dispose();
    _patientStatusOverrideReasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(appointmentFormControllerProvider);
    final patients = ref
        .watch(patientSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final doctors = ref
        .watch(doctorSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final branches = ref
        .watch(branchSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final referenceSearch = ref.read(referenceSelectorSearchProvider);
    final auth = ref.watch(authControllerProvider);
    final canPatientStatusOverride = auth.hasPermission(
      PermissionKeys.patientsStatusOverride,
    );
    final selectedPatient = _selectedPatient(patients);
    final patientStatus = selectedPatient?.status ?? _patientStatus;

    return AppDialog(
      title: widget.appointment == null
          ? l10n.createAppointment
          : l10n.editAppointment,
      icon: FluentIcons.calendar,
      maxWidth: 720,
      content: SizedBox(
        width: 650,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.errorMessage != null) ...[
              InfoBar(
                title: Text(l10n.operationFailed),
                content: Text(state.errorMessage!),
                severity: InfoBarSeverity.error,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (patientStatus != null && patientStatus != 'active') ...[
              _PatientCareStatusNotice(
                status: patientStatus,
                canOverride: canPatientStatusOverride,
                overrideChecked: _patientStatusOverride,
                reasonController: _patientStatusOverrideReasonController,
                onOverrideChanged: (value) => setState(
                  () => _patientStatusOverride = value ?? false,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                SizedBox(
                  width: 300,
                  child: InfoLabel(
                    label: l10n.appointmentTitle,
                    child: TextBox(controller: _titleController),
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: InfoLabel(
                    label: l10n.appointmentType,
                    child: ComboBox<String>(
                      value: _type,
                      isExpanded: true,
                      items: _types(l10n),
                      onChanged: (value) => setState(() {
                        _type = value ?? _type;
                      }),
                    ),
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: InfoLabel(
                    label: l10n.status,
                    child: ComboBox<String>(
                      value: _status,
                      isExpanded: true,
                      items: _statuses(l10n),
                      onChanged: (value) => setState(() {
                        _status = value ?? _status;
                      }),
                    ),
                  ),
                ),
                SizedBox(
                  width: 300,
                  child: AppSelectorField(
                    label: l10n.patient,
                    value: _patientUuidController.text,
                    items: patients,
                    search: referenceSearch.patients,
                    filterLocally: false,
                    itemValue: (patient) => patient.uuid,
                    itemLabel: (patient) => patient.fullName,
                    onChanged: (value) {
                      setState(() {
                        _patientUuidController.text = value ?? '';
                        _patientStatus = null;
                        _patientStatusOverride = false;
                        _patientStatusOverrideReasonController.clear();
                      });
                    },
                    onItemSelected: (patient) {
                      setState(() {
                        _patientNameController.text = patient?.fullName ?? '';
                        _patientStatus = patient?.status;
                        _patientStatusOverride = false;
                        _patientStatusOverrideReasonController.clear();
                      });
                    },
                  ),
                ),
                SizedBox(
                  width: 300,
                  child: InfoLabel(
                    label: l10n.patientName,
                    child: TextBox(controller: _patientNameController),
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: AppSelectorField(
                    label: l10n.doctor,
                    value: _doctorSelectorValue(doctors),
                    items: doctors,
                    search: referenceSearch.doctors,
                    filterLocally: false,
                    itemValue: (doctor) => doctor.uuid,
                    itemLabel: (doctor) => doctor.name,
                    onChanged: (value) {
                      _doctorUuidController.text = value ?? '';
                    },
                    onItemSelected: (doctor) {
                      _doctorController.text = doctor?.id?.toString() ?? '';
                      _doctorUuidController.text = doctor?.uuid ?? '';
                    },
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: InfoLabel(
                    label: l10n.chair,
                    child: TextBox(controller: _chairController),
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: AppSelectorField(
                    label: l10n.branch,
                    value: _branchController.text,
                    items: branches,
                    search: referenceSearch.branches,
                    filterLocally: false,
                    itemValue: (branch) => branch.id.toString(),
                    itemLabel: (branch) => branch.name,
                    onChanged: (value) {
                      _branchController.text = value ?? '';
                    },
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: AppDatePickerField(
                    label: l10n.startDate,
                    selected: _startDate,
                    onChanged: (value) => setState(() => _startDate = value),
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: AppTimePickerField(
                    label: l10n.startTime,
                    selected: _startTime,
                    onChanged: (value) => setState(() => _startTime = value),
                    minuteIncrement: 15,
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: AppDatePickerField(
                    label: l10n.endDate,
                    selected: _endDate,
                    onChanged: (value) => setState(() => _endDate = value),
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: AppTimePickerField(
                    label: l10n.endTime,
                    selected: _endTime,
                    onChanged: (value) => setState(() => _endTime = value),
                    minuteIncrement: 15,
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: AppDatePickerField(
                    label: l10n.reminder,
                    selected: _reminderDate,
                    onChanged: (value) => setState(() => _reminderDate = value),
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: AppTimePickerField(
                    label: l10n.reminderTime,
                    selected: _reminderTime,
                    onChanged: (value) => setState(() => _reminderTime = value),
                    minuteIncrement: 15,
                  ),
                ),
                SizedBox(
                  width: 300,
                  child: InfoLabel(
                    label: l10n.repeatRule,
                    child: TextBox(controller: _repeatRuleController),
                  ),
                ),
                SizedBox(
                  width: 300,
                  child: Checkbox(
                    checked: _isWaitingList,
                    content: Text(l10n.waitingListItem),
                    onChanged: (value) => setState(() {
                      _isWaitingList = value ?? false;
                    }),
                  ),
                ),
                SizedBox(
                  width: 300,
                  child: Checkbox(
                    checked: _isEmergency,
                    content: Text(l10n.emergencyAppointment),
                    onChanged: (value) => setState(() {
                      _isEmergency = value ?? false;
                    }),
                  ),
                ),
                SizedBox(
                  width: 300,
                  child: InfoLabel(
                    label: l10n.notes,
                    child: TextBox(controller: _notesController, maxLines: 3),
                  ),
                ),
                SizedBox(
                  width: 300,
                  child: InfoLabel(
                    label: l10n.internalNotes,
                    child: TextBox(
                      controller: _internalNotesController,
                      maxLines: 3,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: state.isSaving
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(
          label: l10n.save,
          icon: FluentIcons.save,
          onPressed: state.isSaving ? null : _submit,
        ),
      ],
    );
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final title = _titleController.text.trim();
    final doctorId = int.tryParse(_doctorController.text.trim());
    final doctorUuid = _doctorUuidController.text.trim();
    if (title.isEmpty || (doctorId == null && doctorUuid.isEmpty)) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: l10n.requiredField,
        type: AppToastType.error,
      );
      return;
    }

    final start = _combine(_startDate, _startTime);
    final end = _combine(_endDate, _endTime);
    if (!end.isAfter(start)) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: l10n.endAfterStartMessage,
        type: AppToastType.error,
      );
      return;
    }
    if (!await _validatePatientStatus(l10n)) {
      return;
    }

    final reminder = _reminderDate == null || _reminderTime == null
        ? null
        : _combine(_reminderDate!, _reminderTime!);
    final effectivePatientStatus = _effectivePatientStatus();
    final existing = widget.appointment;
    final appointment =
        (existing ??
                AppointmentModel(
                  uuid: '',
                  doctorId: doctorId ?? 0,
                  doctorUuid: doctorUuid.isEmpty ? null : doctorUuid,
                  title: title,
                  startAt: start,
                  endAt: end,
                  status: _status,
                  confirmationStatus: 'pending',
                  appointmentType: _type,
                ))
            .copyWith(
              title: title,
              patientUuid: _patientUuidController.text.trim().isEmpty
                  ? null
                  : _patientUuidController.text.trim(),
              patientName: _patientNameController.text.trim().isEmpty
                  ? null
                  : _patientNameController.text.trim(),
              patientStatus: effectivePatientStatus,
              doctorId: doctorId ?? 0,
              doctorUuid: doctorUuid.isEmpty ? null : doctorUuid,
              chairId: int.tryParse(_chairController.text.trim()),
              branchId:
                  int.tryParse(_branchController.text.trim()) ??
                  selectedBranchIdValue(ref.read(selectedBranchIdProvider)),
              appointmentType: _type,
              startAt: start,
              endAt: end,
              status: _status,
              reminderAt: reminder,
              notes: _notesController.text.trim().isEmpty
                  ? null
                  : _notesController.text.trim(),
              internalNotes: _internalNotesController.text.trim().isEmpty
                  ? null
                  : _internalNotesController.text.trim(),
              repeatRule: _repeatRuleController.text.trim().isEmpty
                  ? null
                  : _repeatRuleController.text.trim(),
              isWaitingList: _isWaitingList,
              isEmergency: _isEmergency,
              patientStatusOverride: _patientStatusOverride,
              patientStatusOverrideReason:
                  _patientStatusOverrideReasonController.text.trim().isEmpty
                  ? null
                  : _patientStatusOverrideReasonController.text.trim(),
            );

    final controller = ref.read(appointmentFormControllerProvider.notifier);
    final saved = existing == null
        ? await controller.create(appointment)
        : await controller.update(appointment);
    if (saved != null && mounted) {
      await AppToast.show(
        context,
        title: l10n.appointmentSaved,
        type: AppToastType.success,
      );
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(saved);
      }
    }
  }

  String _doctorSelectorValue(List<dynamic> doctors) {
    if (_doctorUuidController.text.isNotEmpty) {
      return _doctorUuidController.text;
    }
    final doctorId = int.tryParse(_doctorController.text.trim());
    if (doctorId == null) {
      return '';
    }
    for (final doctor in doctors) {
      if (doctor.id == doctorId) {
        return doctor.uuid;
      }
    }
    return '';
  }

  PatientModel? _selectedPatient(List<PatientModel> patients) {
    final uuid = _patientUuidController.text.trim();
    if (uuid.isEmpty) return null;
    for (final patient in patients) {
      if (patient.uuid == uuid) return patient;
    }
    return null;
  }

  String? _effectivePatientStatus() {
    if (_patientStatus != null) return _patientStatus;
    final patients = ref
        .read(patientSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => const <PatientModel>[]);
    return _selectedPatient(patients)?.status;
  }

  Future<bool> _validatePatientStatus(AppLocalizations l10n) async {
    if (!patientStatusBlocksCare(_effectivePatientStatus())) {
      return true;
    }
    final canOverride = ref
        .read(authControllerProvider)
        .hasPermission(PermissionKeys.patientsStatusOverride);
    if (!canOverride || !_patientStatusOverride) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: l10n.blockedPatientCareBlocked,
        type: AppToastType.warning,
      );
      return false;
    }
    if (_patientStatusOverrideReasonController.text.trim().length < 10) {
      await AppToast.show(
        context,
        title: l10n.patientStatusOverrideReason,
        message: l10n.patientStatusOverrideReasonRequired,
        type: AppToastType.warning,
      );
      return false;
    }
    return true;
  }

  List<ComboBoxItem<String>> _types(AppLocalizations l10n) {
    return [
      ComboBoxItem(value: 'consultation', child: Text(l10n.consultation)),
      ComboBoxItem(value: 'treatment', child: Text(l10n.treatment)),
      ComboBoxItem(value: 'follow_up', child: Text(l10n.followUp)),
      ComboBoxItem(value: 'emergency', child: Text(l10n.emergency)),
      ComboBoxItem(value: 'hygiene', child: Text(l10n.hygiene)),
      ComboBoxItem(value: 'waiting_list', child: Text(l10n.waitingList)),
    ];
  }

  List<ComboBoxItem<String>> _statuses(AppLocalizations l10n) {
    return [
      ComboBoxItem(value: 'new', child: Text(l10n.appointmentStatusNew)),
      ComboBoxItem(
        value: 'confirmed',
        child: Text(l10n.appointmentStatusConfirmed),
      ),
      ComboBoxItem(
        value: 'arrived',
        child: Text(l10n.appointmentStatusArrived),
      ),
      ComboBoxItem(value: 'no_show', child: Text(l10n.appointmentStatusNoShow)),
      ComboBoxItem(value: 'cancelled', child: Text(l10n.cancelled)),
      ComboBoxItem(
        value: 'postponed',
        child: Text(l10n.appointmentStatusPostponed),
      ),
      ComboBoxItem(
        value: 'in_treatment',
        child: Text(l10n.appointmentStatusInTreatment),
      ),
      ComboBoxItem(value: 'completed', child: Text(l10n.completed)),
    ];
  }
}

class _PatientCareStatusNotice extends StatelessWidget {
  const _PatientCareStatusNotice({
    required this.status,
    required this.canOverride,
    required this.overrideChecked,
    required this.reasonController,
    required this.onOverrideChanged,
  });

  final String status;
  final bool canOverride;
  final bool overrideChecked;
  final TextEditingController reasonController;
  final ValueChanged<bool?> onOverrideChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final blocked = patientStatusBlocksCare(status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InfoBar(
          title: Text(l10n.patientStatusPolicy),
          content: Text(
            blocked
                ? l10n.blockedPatientCareBlocked
                : patientStatusDescription(l10n, status),
          ),
          severity: patientStatusSeverity(status),
        ),
        if (blocked) ...[
          const SizedBox(height: AppSpacing.sm),
          Checkbox(
            checked: overrideChecked,
            content: Text(l10n.patientStatusOverrideConfirm),
            onChanged: canOverride ? onOverrideChanged : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            label: l10n.patientStatusOverrideReason,
            controller: reasonController,
            enabled: canOverride,
            maxLines: 2,
          ),
        ],
      ],
    );
  }
}

DateTime _combine(DateTime date, DateTime time) {
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

DateTime _nextHalfHour() {
  final now = DateTime.now();
  final minute = now.minute < 30 ? 30 : 60;
  return DateTime(
    now.year,
    now.month,
    now.day,
    now.hour,
  ).add(Duration(minutes: minute));
}
