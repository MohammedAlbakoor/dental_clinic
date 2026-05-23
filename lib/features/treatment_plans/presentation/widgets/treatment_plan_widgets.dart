import 'dart:convert';

import 'package:fluent_ui/fluent_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../data/models/treatment_plan_model.dart';

String money(num value) => value.toStringAsFixed(2);

String dateText(DateTime? date) {
  if (date == null) {
    return '-';
  }
  final local = date.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
}

class TreatmentPlanStatusBadge extends StatelessWidget {
  const TreatmentPlanStatusBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    return AppStatusChip(
      label: treatmentPlanStatusLabel(context, status),
      icon: FluentIcons.test_plan,
      tone: switch (status) {
        'completed' => AppStatusTone.success,
        'approved' || 'in_progress' => AppStatusTone.info,
        'cancelled' => AppStatusTone.danger,
        'proposed' => AppStatusTone.warning,
        _ => AppStatusTone.neutral,
      },
    );
  }
}

class TreatmentApprovalBadge extends StatelessWidget {
  const TreatmentApprovalBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    return AppStatusChip(
      label: treatmentPlanStatusLabel(context, status),
      icon: FluentIcons.certificate,
      tone: switch (status) {
        'approved' || 'patient_approved' => AppStatusTone.success,
        'pending' => AppStatusTone.warning,
        'rejected' => AppStatusTone.danger,
        _ => AppStatusTone.neutral,
      },
    );
  }
}

class TreatmentProgressBar extends StatelessWidget {
  const TreatmentProgressBar({required this.progress, super.key});

  final int progress;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Row(
      children: [
        Expanded(
          child: ProgressBar(
            value: progress.clamp(0, 100).toDouble(),
            backgroundColor: theme.resources.controlFillColorDefault,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(width: 44, child: Text('$progress%')),
      ],
    );
  }
}

class TreatmentPlanPdfSummary extends StatelessWidget {
  const TreatmentPlanPdfSummary({required this.pdf, super.key});

  final TreatmentPlanPdfModel pdf;

  @override
  Widget build(BuildContext context) {
    final bytes = base64Decode(pdf.contentBase64);
    return Text('${pdf.filename} - ${bytes.length} bytes');
  }
}

String treatmentPlanStatusLabel(BuildContext context, String value) {
  final l10n = AppLocalizations.of(context);
  if (l10n.localeName == 'ar') {
    return switch (value) {
      'draft' => 'مسودة',
      'proposed' => 'مقترحة',
      'approved' => 'معتمدة',
      'in_progress' => 'قيد التنفيذ',
      'completed' => 'مكتملة',
      'cancelled' => 'ملغاة',
      'pending' => 'بانتظار الموافقة',
      'patient_approved' => 'وافق المريض',
      'rejected' => 'مرفوضة',
      'planned' => 'مخطط',
      _ => value,
    };
  }
  return value
      .replaceAll('_', ' ')
      .split(' ')
      .map((part) {
        if (part.isEmpty) {
          return part;
        }
        return part[0].toUpperCase() + part.substring(1);
      })
      .join(' ');
}
