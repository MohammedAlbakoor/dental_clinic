import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../data/models/hr_models.dart';
import '../providers/hr_providers.dart';

Future<void> showDoctorDialog(
  BuildContext context,
  WidgetRef ref, {
  DoctorModel? doctor,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => _DoctorDialog(ref: ref, doctor: doctor),
  );
}

Future<void> showEmployeeDialog(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (context) => _EmployeeDialog(ref: ref),
  );
}

class _DoctorDialog extends StatefulWidget {
  const _DoctorDialog({required this.ref, this.doctor});
  final WidgetRef ref;
  final DoctorModel? doctor;
  @override
  State<_DoctorDialog> createState() => _DoctorDialogState();
}

class _DoctorDialogState extends State<_DoctorDialog> {
  final _name = TextEditingController();
  final _specialty = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _commission = TextEditingController(text: '30');

  @override
  void initState() {
    super.initState();
    final doctor = widget.doctor;
    if (doctor != null) {
      _name.text = doctor.name;
      _specialty.text = doctor.specialty ?? '';
      _phone.text = doctor.phone ?? '';
      _email.text = doctor.email ?? '';
      _commission.text = doctor.commissionValue.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _specialty.dispose();
    _phone.dispose();
    _email.dispose();
    _commission.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppDialog(
      title: widget.doctor == null ? l10n.addDoctor : l10n.edit,
      icon: FluentIcons.medical_care,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(label: l10n.name, controller: _name),
          const SizedBox(height: AppSpacing.md),
          AppTextField(label: l10n.specialty, controller: _specialty),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppTextField(label: l10n.phone, controller: _phone),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(label: l10n.email, controller: _email),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: l10n.commissionValue,
            controller: _commission,
            keyboardType: TextInputType.number,
            inputFormatters: [_decimalFormatter],
          ),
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
    final existing = widget.doctor;
    final doctor = DoctorModel(
      uuid: existing?.uuid ?? '',
      id: existing?.id,
      name: _name.text.trim(),
      specialty: _nullIfEmpty(_specialty.text),
      phone: _nullIfEmpty(_phone.text),
      email: _nullIfEmpty(_email.text),
      color: existing?.color ?? '#0078d4',
      commissionType: existing?.commissionType ?? 'percentage',
      commissionValue: double.tryParse(_commission.text) ?? 0,
      status: existing?.status ?? 'active',
    );
    final saved = existing == null
        ? await widget.ref
              .read(hrActionControllerProvider.notifier)
              .createDoctor(doctor)
        : await widget.ref
              .read(hrActionControllerProvider.notifier)
              .updateDoctor(doctor);
    if (!mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.doctorSaved,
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

class _EmployeeDialog extends StatefulWidget {
  const _EmployeeDialog({required this.ref});
  final WidgetRef ref;
  @override
  State<_EmployeeDialog> createState() => _EmployeeDialogState();
}

class _EmployeeDialogState extends State<_EmployeeDialog> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _job = TextEditingController();
  final _salary = TextEditingController(text: '0');

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _job.dispose();
    _salary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppDialog(
      title: l10n.addEmployee,
      icon: FluentIcons.employee_self_service,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(label: l10n.name, controller: _name),
          const SizedBox(height: AppSpacing.md),
          AppTextField(label: l10n.jobTitle, controller: _job),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppTextField(label: l10n.phone, controller: _phone),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(label: l10n.email, controller: _email),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: l10n.salary,
            controller: _salary,
            keyboardType: TextInputType.number,
            inputFormatters: [_decimalFormatter],
          ),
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
    final saved = await widget.ref
        .read(hrActionControllerProvider.notifier)
        .createEmployee(
          EmployeeModel(
            uuid: '',
            name: _name.text.trim(),
            phone: _nullIfEmpty(_phone.text),
            email: _nullIfEmpty(_email.text),
            jobTitle: _nullIfEmpty(_job.text),
            salary: double.tryParse(_salary.text) ?? 0,
            hireDate: DateTime.now(),
          ),
        );
    if (!mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : l10n.employeeSaved,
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

String? _nullIfEmpty(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

final _decimalFormatter = FilteringTextInputFormatter.allow(
  RegExp(r'^\d*\.?\d{0,2}'),
);
