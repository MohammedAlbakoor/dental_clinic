import 'package:fluent_ui/fluent_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_status_chip.dart';

String money(num value) => value.toStringAsFixed(2);

String dateTime(DateTime date) {
  final local = date.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} '
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String paymentMethodLabel(AppLocalizations l10n, String method) {
  final ar = l10n.localeName == 'ar';
  return switch (method) {
    'cash' => ar ? 'نقداً' : 'Cash',
    'card' => ar ? 'بطاقة' : 'Card',
    'bank_transfer' => ar ? 'تحويل بنكي' : 'Bank transfer',
    'insurance' => ar ? 'تأمين' : 'Insurance',
    'installment' => ar ? 'تقسيط' : 'Installment',
    'wallet' => ar ? 'محفظة' : 'Wallet',
    'other' => l10n.other,
    _ => localizedCodeLabelFromLocale(l10n, method),
  };
}

String localizedCodeLabelFromLocale(AppLocalizations l10n, String value) {
  final raw = value.trim();
  if (raw.isEmpty) return '-';
  final key = raw.toLowerCase();
  if (l10n.localeName == 'ar') {
    return switch (key) {
      'cash' => 'نقداً',
      'card' => 'بطاقة',
      'bank_transfer' => 'تحويل بنكي',
      'insurance' => 'تأمين',
      'installment' => 'تقسيط',
      'wallet' => 'محفظة',
      _ => raw.replaceAll('_', ' '),
    };
  }
  return raw.replaceAll('_', ' ');
}

class InvoiceStatusBadge extends StatelessWidget {
  const InvoiceStatusBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (label, tone) = switch (status) {
      'paid' => (l10n.paid, AppStatusTone.success),
      'partially_paid' => (l10n.partiallyPaid, AppStatusTone.warning),
      'unpaid' => (l10n.unpaid, AppStatusTone.danger),
      'cancelled' => (l10n.cancelled, AppStatusTone.neutral),
      'refunded' => (l10n.refunded, AppStatusTone.info),
      _ => (localizedCodeLabel(context, status), AppStatusTone.neutral),
    };
    return AppStatusChip(label: label, tone: tone);
  }
}

class FinanceKpiCard extends StatelessWidget {
  const FinanceKpiCard({
    required this.title,
    required this.value,
    required this.icon,
    this.tone = AppStatusTone.info,
    super.key,
  });

  final String title;
  final String value;
  final IconData icon;
  final AppStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return AppCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth.isFinite
                    ? constraints.maxWidth
                    : 240,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppStatusChip(label: title, tone: tone, icon: icon),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(value, style: theme.typography.title),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class FinanceSectionCard extends StatelessWidget {
  const FinanceSectionCard({
    required this.title,
    required this.child,
    super.key,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: FluentTheme.of(context).typography.subtitle),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}
