import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/permission_gate.dart';
import '../../data/models/patient_medical_history_model.dart';
import '../../data/models/patient_model.dart';
import '../providers/patients_providers.dart';

class MedicalHistoryForm extends ConsumerStatefulWidget {
  const MedicalHistoryForm({required this.patient, super.key});

  final PatientModel patient;

  @override
  ConsumerState<MedicalHistoryForm> createState() => _MedicalHistoryFormState();
}

class _MedicalHistoryFormState extends ConsumerState<MedicalHistoryForm> {
  late final TextEditingController _allergiesController;
  late final TextEditingController _diseasesController;
  late final TextEditingController _medicationsController;
  late final TextEditingController _surgeriesController;
  late final TextEditingController _notesController;
  bool _hasDiabetes = false;
  bool _hasHypertension = false;
  bool _hasHeartDisease = false;
  bool _isSmoker = false;

  @override
  void initState() {
    super.initState();
    final history = widget.patient.medicalHistory;
    _allergiesController = TextEditingController(
      text: history?.allergies.join(', '),
    );
    _diseasesController = TextEditingController(
      text: history?.chronicDiseases.join(', '),
    );
    _medicationsController = TextEditingController(
      text: history?.currentMedications.join(', '),
    );
    _surgeriesController = TextEditingController(
      text: history?.previousSurgeries,
    );
    _notesController = TextEditingController(text: history?.medicalNotes);
    _hasDiabetes = history?.hasDiabetes ?? false;
    _hasHypertension = history?.hasHypertension ?? false;
    _hasHeartDisease = history?.hasHeartDisease ?? false;
    _isSmoker = history?.isSmoker ?? false;
  }

  @override
  void dispose() {
    _allergiesController.dispose();
    _diseasesController.dispose();
    _medicationsController.dispose();
    _surgeriesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final formState = ref.watch(patientFormControllerProvider);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.medicalHistory,
            style: FluentTheme.of(context).typography.subtitle,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(label: l10n.allergies, controller: _allergiesController),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            label: l10n.chronicDiseases,
            controller: _diseasesController,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            label: l10n.currentMedications,
            controller: _medicationsController,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            label: l10n.previousSurgeries,
            controller: _surgeriesController,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              _toggle(
                l10n.diabetes,
                _hasDiabetes,
                (value) => setState(() => _hasDiabetes = value),
              ),
              _toggle(
                l10n.hypertension,
                _hasHypertension,
                (value) => setState(() => _hasHypertension = value),
              ),
              _toggle(
                l10n.heartDisease,
                _hasHeartDisease,
                (value) => setState(() => _hasHeartDisease = value),
              ),
              _toggle(
                l10n.smoker,
                _isSmoker,
                (value) => setState(() => _isSmoker = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: l10n.medicalNotes,
            controller: _notesController,
            maxLines: 3,
          ),
          if (formState.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            InfoBar(
              title: Text(l10n.operationFailed),
              content: Text(formState.errorMessage!),
              severity: InfoBarSeverity.error,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: PermissionGate(
              permission: PermissionKeys.patientsMedicalHistoryUpdate,
              fallback: Text(l10n.accessDeniedMessage),
              child: AppButton.primary(
                label: formState.isSaving
                    ? l10n.loading
                    : l10n.saveMedicalHistory,
                icon: FluentIcons.save,
                onPressed: formState.isSaving ? null : _save,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) {
    return Checkbox(
      checked: value,
      content: Text(label),
      onChanged: (checked) => onChanged(checked ?? false),
    );
  }

  Future<void> _save() async {
    final history = PatientMedicalHistoryModel(
      allergies: _csv(_allergiesController.text),
      chronicDiseases: _csv(_diseasesController.text),
      currentMedications: _csv(_medicationsController.text),
      previousSurgeries: _surgeriesController.text.trim().isEmpty
          ? null
          : _surgeriesController.text.trim(),
      hasDiabetes: _hasDiabetes,
      hasHypertension: _hasHypertension,
      hasHeartDisease: _hasHeartDisease,
      isSmoker: _isSmoker,
      medicalNotes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    await ref
        .read(patientFormControllerProvider.notifier)
        .updateMedicalHistory(widget.patient.uuid, history);
  }

  List<String> _csv(String value) {
    return value
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
}
