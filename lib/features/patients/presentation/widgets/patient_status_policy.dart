import 'package:fluent_ui/fluent_ui.dart';

import '../../../../core/localization/app_localizations.dart';

bool patientStatusBlocksCare(String? status) => status == 'blocked';

String patientStatusDescription(AppLocalizations l10n, String? status) {
  return switch (status) {
    'blocked' => l10n.patientStatusBlockedDescription,
    'inactive' => l10n.patientStatusInactiveDescription,
    'vip' => l10n.patientStatusVipDescription,
    _ => l10n.patientStatusActiveDescription,
  };
}

InfoBarSeverity patientStatusSeverity(String? status) {
  return switch (status) {
    'blocked' => InfoBarSeverity.error,
    'inactive' => InfoBarSeverity.warning,
    'vip' => InfoBarSeverity.info,
    _ => InfoBarSeverity.info,
  };
}
