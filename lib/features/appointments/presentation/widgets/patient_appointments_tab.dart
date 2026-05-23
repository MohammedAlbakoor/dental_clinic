import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/utils/display_name.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../patients/data/models/patient_model.dart';
import '../../data/models/appointment_model.dart';
import '../providers/appointments_providers.dart';
import 'appointment_status_badge.dart';
import 'create_appointment_dialog.dart';

class PatientAppointmentsTab extends ConsumerWidget {
  const PatientAppointmentsTab({required this.patient, super.key});

  final PatientModel patient;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final appointments = ref.watch(patientAppointmentsProvider(patient.uuid));

    if (!auth.hasPermission(PermissionKeys.appointmentsView)) {
      return AppEmptyState(
        title: l10n.accessDeniedTitle,
        message: l10n.accessDeniedMessage,
        icon: FluentIcons.blocked,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.appointments)),
              AppButton.secondary(
                label: l10n.refresh,
                icon: FluentIcons.refresh,
                compact: true,
                onPressed: () =>
                    ref.invalidate(patientAppointmentsProvider(patient.uuid)),
              ),
              if (auth.hasPermission(PermissionKeys.appointmentsCreate)) ...[
                const SizedBox(width: AppSpacing.sm),
                AppButton.primary(
                  label: l10n.addAppointment,
                  icon: FluentIcons.add,
                  compact: true,
                  onPressed: () => _createAppointment(context, ref),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: appointments.when(
              loading: () => AppTable<AppointmentModel>(
                loading: true,
                rows: const [],
                columns: _columns(context, ref, auth),
              ),
              error: (error, _) => AppEmptyState(
                title: l10n.operationFailed,
                message: error.toString(),
                icon: FluentIcons.error,
                actionLabel: l10n.retry,
                onActionPressed: () =>
                    ref.invalidate(patientAppointmentsProvider(patient.uuid)),
              ),
              data: (rows) => SingleChildScrollView(
                child: AppTable<AppointmentModel>(
                  rows: rows,
                  columns: _columns(context, ref, auth),
                  emptyState: AppEmptyState(
                    title: l10n.noAppointmentsTitle,
                    message: l10n.noAppointmentsMessage,
                    icon: FluentIcons.calendar,
                    actionLabel:
                        auth.hasPermission(PermissionKeys.appointmentsCreate)
                        ? l10n.addAppointment
                        : null,
                    onActionPressed:
                        auth.hasPermission(PermissionKeys.appointmentsCreate)
                        ? () => _createAppointment(context, ref)
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<AppTableColumn<AppointmentModel>> _columns(
    BuildContext context,
    WidgetRef ref,
    AuthState auth,
  ) {
    final l10n = AppLocalizations.of(context);
    final canUpdate = auth.hasPermission(PermissionKeys.appointmentsUpdate);
    final canDelete = auth.hasPermission(PermissionKeys.appointmentsDelete);

    return [
      AppTableColumn(
        label: l10n.appointmentTitle,
        flex: 2,
        cellBuilder: (_, appointment) => Text(appointment.title),
      ),
      AppTableColumn(
        label: l10n.startDate,
        flex: 2,
        cellBuilder: (_, appointment) => Text(_dateTime(appointment.startAt)),
      ),
      AppTableColumn(
        label: l10n.appointmentType,
        cellBuilder: (_, appointment) => Text(appointment.appointmentType),
      ),
      AppTableColumn(
        label: l10n.doctor,
        cellBuilder: (_, appointment) => Text(
          displayNamedReference(
            l10n.doctor,
            appointment.doctorId,
            appointment.doctorName,
          ),
        ),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, appointment) =>
            AppointmentStatusBadge(status: appointment.status),
      ),
      if (canUpdate || canDelete)
        AppTableColumn(
          label: '',
          width: 170,
          cellBuilder: (context, appointment) => Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              if (canUpdate)
                AppButton.secondary(
                  label: l10n.edit,
                  icon: FluentIcons.edit,
                  compact: true,
                  onPressed: () => _editAppointment(context, ref, appointment),
                ),
              if (canDelete)
                AppButton.danger(
                  label: l10n.archive,
                  icon: FluentIcons.blocked,
                  compact: true,
                  onPressed: () =>
                      _deleteAppointment(context, ref, appointment),
                ),
            ],
          ),
        ),
    ];
  }

  Future<void> _createAppointment(BuildContext context, WidgetRef ref) async {
    final saved = await showCreateAppointmentDialog(
      context: context,
      ref: ref,
      patientUuid: patient.uuid,
      patientName: patient.fullName,
    );
    if (saved != null) {
      ref.invalidate(patientAppointmentsProvider(patient.uuid));
    }
  }

  Future<void> _editAppointment(
    BuildContext context,
    WidgetRef ref,
    AppointmentModel appointment,
  ) async {
    final saved = await showCreateAppointmentDialog(
      context: context,
      ref: ref,
      appointment: appointment,
      patientUuid: patient.uuid,
      patientName: patient.fullName,
    );
    if (saved != null) {
      ref.invalidate(patientAppointmentsProvider(patient.uuid));
    }
  }

  Future<void> _deleteAppointment(
    BuildContext context,
    WidgetRef ref,
    AppointmentModel appointment,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.archive,
      message: appointment.title,
      confirmLabel: l10n.archive,
      destructive: true,
    );
    if (!confirmed) return;

    final deleted = await ref
        .read(appointmentFormControllerProvider.notifier)
        .delete(appointment);
    if (!context.mounted) return;
    if (deleted) {
      ref.invalidate(patientAppointmentsProvider(patient.uuid));
      await AppToast.show(
        context,
        title: l10n.appointmentDeleted,
        type: AppToastType.success,
      );
    } else {
      final state = ref.read(appointmentFormControllerProvider);
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: state.errorMessage,
        type: AppToastType.error,
      );
    }
  }
}

String _dateTime(DateTime date) {
  final local = date.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} '
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}
