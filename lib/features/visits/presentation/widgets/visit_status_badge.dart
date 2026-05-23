import 'package:fluent_ui/fluent_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../shared/widgets/app_status_chip.dart';

class VisitStatusBadge extends StatelessWidget {
  const VisitStatusBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final (label, tone) = switch (status) {
      'completed' => (l10n.completed, AppStatusTone.success),
      'cancelled' => (l10n.cancelled, AppStatusTone.danger),
      _ => (l10n.draft, AppStatusTone.neutral),
    };

    return AppStatusChip(label: label, tone: tone);
  }
}
