import 'package:fluent_ui/fluent_ui.dart';

import '../../../../shared/utils/localized_code_labels.dart';
import '../../../../shared/widgets/app_status_chip.dart';

class AppointmentStatusBadge extends StatelessWidget {
  const AppointmentStatusBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    return AppStatusChip(
      label: localizedCodeLabel(context, status),
      tone: _tone(status),
    );
  }

  static AppStatusTone _tone(String status) {
    return switch (status) {
      'confirmed' || 'completed' => AppStatusTone.success,
      'arrived' || 'in_treatment' => AppStatusTone.info,
      'postponed' => AppStatusTone.warning,
      'cancelled' || 'no_show' => AppStatusTone.danger,
      _ => AppStatusTone.neutral,
    };
  }
}
