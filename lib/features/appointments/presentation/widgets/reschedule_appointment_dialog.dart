import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_date_time_pickers.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../data/models/appointment_model.dart';
import '../providers/appointments_providers.dart';

Future<AppointmentModel?> showRescheduleAppointmentDialog({
  required BuildContext context,
  required WidgetRef ref,
  required AppointmentModel appointment,
}) {
  return showDialog<AppointmentModel>(
    context: context,
    barrierDismissible: false,
    builder: (context) => RescheduleAppointmentDialog(appointment: appointment),
  );
}

class RescheduleAppointmentDialog extends ConsumerStatefulWidget {
  const RescheduleAppointmentDialog({required this.appointment, super.key});

  final AppointmentModel appointment;

  @override
  ConsumerState<RescheduleAppointmentDialog> createState() =>
      _RescheduleAppointmentDialogState();
}

class _RescheduleAppointmentDialogState
    extends ConsumerState<RescheduleAppointmentDialog> {
  late final TextEditingController _doctorController;
  late final TextEditingController _doctorUuidController;
  late final TextEditingController _chairController;
  late final TextEditingController _branchController;
  late final TextEditingController _notesController;
  late DateTime _startDate;
  late DateTime _startTime;
  late DateTime _endDate;
  late DateTime _endTime;

  @override
  void initState() {
    super.initState();
    final appointment = widget.appointment;
    _doctorController = TextEditingController(
      text: appointment.doctorId.toString(),
    );
    _doctorUuidController = TextEditingController(
      text: appointment.doctorUuid ?? '',
    );
    _chairController = TextEditingController(
      text: appointment.chairId?.toString() ?? '',
    );
    _branchController = TextEditingController(
      text: appointment.branchId?.toString() ?? '',
    );
    _notesController = TextEditingController();
    _startDate = appointment.startAt.toLocal();
    _startTime = appointment.startAt.toLocal();
    _endDate = appointment.endAt.toLocal();
    _endTime = appointment.endAt.toLocal();
  }

  @override
  void dispose() {
    _doctorController.dispose();
    _doctorUuidController.dispose();
    _chairController.dispose();
    _branchController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(appointmentFormControllerProvider);
    final doctors = ref
        .watch(doctorSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final branches = ref
        .watch(branchSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final referenceSearch = ref.read(referenceSelectorSearchProvider);

    return AppDialog(
      title: l10n.rescheduleAppointment,
      icon: FluentIcons.calendar,
      maxWidth: 520,
      content: Column(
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
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              SizedBox(
                width: 220,
                child: AppDatePickerField(
                  label: l10n.startDate,
                  selected: _startDate,
                  onChanged: (value) => setState(() => _startDate = value),
                ),
              ),
              SizedBox(
                width: 180,
                child: AppTimePickerField(
                  label: l10n.startTime,
                  selected: _startTime,
                  minuteIncrement: 15,
                  onChanged: (value) => setState(() => _startTime = value),
                ),
              ),
              SizedBox(
                width: 220,
                child: AppDatePickerField(
                  label: l10n.endDate,
                  selected: _endDate,
                  onChanged: (value) => setState(() => _endDate = value),
                ),
              ),
              SizedBox(
                width: 180,
                child: AppTimePickerField(
                  label: l10n.endTime,
                  selected: _endTime,
                  minuteIncrement: 15,
                  onChanged: (value) => setState(() => _endTime = value),
                ),
              ),
              SizedBox(
                width: 130,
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
                width: 130,
                child: InfoLabel(
                  label: l10n.chair,
                  child: TextBox(controller: _chairController),
                ),
              ),
              SizedBox(
                width: 130,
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
                width: 420,
                child: InfoLabel(
                  label: l10n.notes,
                  child: TextBox(controller: _notesController, maxLines: 3),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: state.isSaving
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(
          label: l10n.reschedule,
          icon: FluentIcons.save,
          onPressed: state.isSaving ? null : _submit,
        ),
      ],
    );
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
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

    final saved = await ref
        .read(appointmentFormControllerProvider.notifier)
        .reschedule(
          widget.appointment,
          startAt: start,
          endAt: end,
          doctorId: int.tryParse(_doctorController.text.trim()),
          doctorUuid: _doctorUuidController.text.trim().isEmpty
              ? null
              : _doctorUuidController.text.trim(),
          chairId: int.tryParse(_chairController.text.trim()),
          branchId: int.tryParse(_branchController.text.trim()),
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );

    if (saved != null && mounted) {
      await AppToast.show(
        context,
        title: l10n.appointmentRescheduled,
        type: AppToastType.success,
      );
      if (mounted) Navigator.of(context, rootNavigator: true).pop(saved);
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
}

DateTime _combine(DateTime date, DateTime time) {
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}
