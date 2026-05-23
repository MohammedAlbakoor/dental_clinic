import 'package:fluent_ui/fluent_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../data/models/appointment_model.dart';
import 'appointment_status_badge.dart';

class WaitingListPanel extends StatelessWidget {
  const WaitingListPanel({
    required this.appointments,
    required this.onAppointmentPressed,
    super.key,
  });

  final List<AppointmentModel> appointments;
  final ValueChanged<AppointmentModel> onAppointmentPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      width: 300,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(FluentIcons.clock),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    l10n.waitingList,
                    style: FluentTheme.of(context).typography.bodyStrong,
                  ),
                ),
                Text('${appointments.length}'),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: appointments.isEmpty
                  ? AppEmptyState(
                      title: l10n.noWaitingListTitle,
                      message: l10n.noWaitingListMessage,
                      icon: FluentIcons.clock,
                    )
                  : ListView.separated(
                      itemCount: appointments.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final appointment = appointments[index];
                        return _WaitingListTile(
                          appointment: appointment,
                          onPressed: () => onAppointmentPressed(appointment),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WaitingListTile extends StatelessWidget {
  const _WaitingListTile({required this.appointment, required this.onPressed});

  final AppointmentModel appointment;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return AppCard(
      onPressed: onPressed,
      padding: const EdgeInsets.all(AppSpacing.sm),
      borderRadius: 6,
      backgroundColor: theme.resources.subtleFillColorSecondary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            appointment.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.bodyStrong,
          ),
          const SizedBox(height: 4),
          Text(
            appointment.patientName ?? appointment.patientUuid ?? '-',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              AppointmentStatusBadge(status: appointment.status),
              if (appointment.isEmergency)
                Icon(FluentIcons.warning, size: 14, color: Colors.red),
            ],
          ),
        ],
      ),
    );
  }
}
