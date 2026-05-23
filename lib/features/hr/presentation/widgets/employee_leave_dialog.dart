import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../data/models/hr_models.dart';
import '../providers/hr_providers.dart';

Future<void> showEmployeeLeaveDialog(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (context) => _EmployeeLeaveDialog(ref: ref),
  );
}

class _EmployeeLeaveDialog extends StatefulWidget {
  const _EmployeeLeaveDialog({required this.ref});

  final WidgetRef ref;

  @override
  State<_EmployeeLeaveDialog> createState() => _EmployeeLeaveDialogState();
}

class _EmployeeLeaveDialogState extends State<_EmployeeLeaveDialog> {
  final _startDate = TextEditingController(text: _dateOnly(DateTime.now()));
  final _endDate = TextEditingController(text: _dateOnly(DateTime.now()));
  final _notes = TextEditingController();
  String? _employeeUuid;
  String _type = 'annual';

  @override
  void dispose() {
    _startDate.dispose();
    _endDate.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final employees = widget.ref
        .watch(employeesProvider)
        .maybeWhen(data: (rows) => rows, orElse: () => const <EmployeeModel>[]);

    return AppDialog(
      title: l10n.requestLeave,
      icon: FluentIcons.calendar,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InfoLabel(
            label: l10n.employee,
            child: ComboBox<String>(
              value: _employeeUuid,
              isExpanded: true,
              placeholder: Text(l10n.selectEmployee),
              items: [
                for (final employee in employees)
                  ComboBoxItem(
                    value: employee.uuid,
                    child: Text(employee.name),
                  ),
              ],
              onChanged: (value) => setState(() => _employeeUuid = value),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: l10n.startDate,
                  controller: _startDate,
                  placeholder: 'YYYY-MM-DD',
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(
                  label: l10n.endDate,
                  controller: _endDate,
                  placeholder: 'YYYY-MM-DD',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          InfoLabel(
            label: l10n.leaveType,
            child: ComboBox<String>(
              value: _type,
              isExpanded: true,
              items: [
                ComboBoxItem(value: 'annual', child: Text(l10n.annualLeave)),
                ComboBoxItem(value: 'sick', child: Text(l10n.sickLeave)),
                ComboBoxItem(value: 'unpaid', child: Text(l10n.unpaidLeave)),
                ComboBoxItem(
                  value: 'emergency',
                  child: Text(l10n.emergencyLeave),
                ),
                ComboBoxItem(value: 'other', child: Text(l10n.otherLeave)),
              ],
              onChanged: (value) => setState(() => _type = value ?? 'annual'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(label: l10n.notes, controller: _notes, maxLines: 3),
        ],
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(label: l10n.save, onPressed: _save),
      ],
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final employeeUuid = _employeeUuid;
    final start = DateTime.tryParse(_startDate.text.trim());
    final end = DateTime.tryParse(_endDate.text.trim());
    if (employeeUuid == null ||
        start == null ||
        end == null ||
        end.isBefore(start)) {
      await AppToast.show(
        context,
        title: l10n.validationError,
        message: l10n.leaveValidationMessage,
        type: AppToastType.warning,
      );
      return;
    }

    final saved = await widget.ref
        .read(hrActionControllerProvider.notifier)
        .createEmployeeLeave(
          employeeUuid: employeeUuid,
          startDate: start,
          endDate: end,
          type: _type,
          notes: _nullIfEmpty(_notes.text),
        );
    if (!mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.leaveRequestSaved,
      message: saved == null
          ? widget.ref.read(hrActionControllerProvider).errorMessage
          : null,
      type: saved == null ? AppToastType.error : AppToastType.success,
    );
    if (saved != null && mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

String _dateOnly(DateTime value) {
  return '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}

String? _nullIfEmpty(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
