import 'package:fluent_ui/fluent_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../shared/widgets/app_status_chip.dart';

class PatientStatusBadge extends StatelessWidget {
  const PatientStatusBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AppStatusChip(
      label: switch (status) {
        'vip' => l10n.vip,
        'blocked' => l10n.blocked,
        'inactive' => l10n.inactive,
        _ => l10n.active,
      },
      tone: switch (status) {
        'vip' => AppStatusTone.info,
        'blocked' => AppStatusTone.danger,
        'inactive' => AppStatusTone.warning,
        _ => AppStatusTone.success,
      },
    );
  }
}
