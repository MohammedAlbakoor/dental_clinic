import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/detail_side_panel.dart';
import '../../../../shared/utils/display_name.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../visits/data/models/visit_model.dart';
import '../../../visits/presentation/widgets/visit_form_dialog.dart';
import '../../data/models/appointment_financial_summary_model.dart';
import '../../data/models/appointment_model.dart';
import '../providers/appointments_providers.dart';
import 'appointment_status_badge.dart';
import 'create_appointment_dialog.dart';
import 'reschedule_appointment_dialog.dart';

class AppointmentDetailPanel extends ConsumerWidget {
  const AppointmentDetailPanel({
    required this.appointment,
    required this.visible,
    required this.onClose,
    super.key,
  });

  final AppointmentModel? appointment;
  final bool visible;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final item = appointment;
    final auth = ref.watch(authControllerProvider);

    return DetailSidePanel(
      visible: visible && item != null,
      title: item == null ? l10n.appointmentDetails : item.title,
      onClose: onClose,
      actions: [
        if (item != null &&
            auth.hasPermission(PermissionKeys.appointmentsUpdate))
          IconButton(
            icon: const Icon(FluentIcons.edit),
            onPressed: () => showCreateAppointmentDialog(
              context: context,
              ref: ref,
              appointment: item,
            ),
          ),
      ],
      child: item == null
          ? const SizedBox.shrink()
          : _AppointmentDetailContent(appointment: item, onClose: onClose),
    );
  }
}

class _AppointmentDetailContent extends ConsumerWidget {
  const _AppointmentDetailContent({
    required this.appointment,
    required this.onClose,
  });

  final AppointmentModel appointment;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);

    return ListView(
      children: [
        Row(
          children: [
            AppointmentStatusBadge(status: appointment.status),
            const SizedBox(width: AppSpacing.xs),
            AppStatusChip(
              label: localizedCodeLabel(
                context,
                appointment.confirmationStatus,
              ),
            ),
            if (appointment.isEmergency) ...[
              const SizedBox(width: AppSpacing.xs),
              AppStatusChip(
                label: l10n.emergencyAppointment,
                tone: AppStatusTone.danger,
              ),
            ],
            if (appointment.hasPendingSync) ...[
              const SizedBox(width: AppSpacing.xs),
              AppStatusChip(
                label: l10n.pendingSync,
                tone: AppStatusTone.warning,
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _DetailLine(
          label: l10n.appointmentType,
          value: appointment.appointmentType,
        ),
        _DetailLine(
          label: l10n.patient,
          value: appointment.patientName ?? appointment.patientUuid ?? '-',
        ),
        _DetailLine(label: l10n.phone, value: appointment.patientPhone ?? '-'),
        _DetailLine(
          label: l10n.doctor,
          value: displayNamedReference(
            l10n.doctor,
            appointment.doctorId,
            appointment.doctorName,
          ),
        ),
        _DetailLine(
          label: l10n.chair,
          value: displayNumberedLabel(
            l10n.chair,
            appointment.chairId,
            appointment.chairName,
          ),
        ),
        _DetailLine(
          label: l10n.branch,
          value: displayNamedReference(
            l10n.branch,
            appointment.branchId,
            appointment.branchName,
          ),
        ),
        _DetailLine(
          label: l10n.startTime,
          value: _dateTime(appointment.startAt),
        ),
        _DetailLine(label: l10n.endTime, value: _dateTime(appointment.endAt)),
        _DetailLine(
          label: l10n.duration,
          value: l10n.durationMinutes(appointment.duration.inMinutes),
        ),
        _DetailLine(
          label: l10n.reminder,
          value: appointment.reminderAt == null
              ? '-'
              : _dateTime(appointment.reminderAt!),
        ),
        if (appointment.repeatRule != null)
          _DetailLine(label: l10n.repeatRule, value: appointment.repeatRule!),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          title: l10n.notes,
          child: Text(
            appointment.notes?.isEmpty ?? true ? '-' : appointment.notes!,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _SectionCard(
          title: l10n.internalNotes,
          child: Text(
            appointment.internalNotes?.isEmpty ?? true
                ? '-'
                : appointment.internalNotes!,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            if (auth.hasPermission(PermissionKeys.appointmentsUpdate))
              AppButton.secondary(
                label: l10n.confirmAppointment,
                icon: FluentIcons.accept,
                compact: true,
                onPressed: appointment.status != 'confirmed'
                    ? () => _confirm(context, ref)
                    : null,
              ),
            if (auth.hasPermission(PermissionKeys.visitsCreate))
              AppButton.primary(
                label: l10n.startVisit,
                icon: FluentIcons.clipboard_list,
                compact: true,
                onPressed: appointment.patientUuid != null
                    ? () => _startVisit(context, ref)
                    : null,
              ),
            if (auth.hasPermission(PermissionKeys.appointmentsReschedule)) ...[
              AppButton.secondary(
                label: l10n.reschedule,
                icon: FluentIcons.calendar,
                compact: true,
                onPressed: () => showRescheduleAppointmentDialog(
                  context: context,
                  ref: ref,
                  appointment: appointment,
                ),
              ),
              AppButton.secondary(
                label: '+15 ${l10n.duration}',
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => _resize(context, ref, 15),
              ),
              AppButton.secondary(
                label: '-15 ${l10n.duration}',
                icon: FluentIcons.remove,
                compact: true,
                onPressed: appointment.duration.inMinutes > 15
                    ? () => _resize(context, ref, -15)
                    : null,
              ),
            ],
            AppButton.secondary(
              label: l10n.whatsappShortcut,
              icon: FluentIcons.message,
              compact: true,
              onPressed: _whatsappNumber(appointment) == null
                  ? null
                  : () => _openWhatsApp(context),
            ),
            if (auth.hasPermission(PermissionKeys.appointmentsCancel))
              AppButton.danger(
                label: l10n.cancelAppointment,
                icon: FluentIcons.cancel,
                compact: true,
                onPressed: () => _cancel(context, ref),
              ),
            if (auth.hasPermission(PermissionKeys.appointmentsDelete))
              AppButton.danger(
                label: l10n.archive,
                icon: FluentIcons.blocked,
                compact: true,
                onPressed: () => _delete(context, ref),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          title: l10n.relatedVisits,
          child: Text(
            appointment.visitId == null
                ? l10n.noVisitLinkedToAppointment
                : l10n.linkedVisitId(appointment.visitId!),
          ),
        ),
        if (auth.hasPermission(PermissionKeys.financeView)) ...[
          const SizedBox(height: AppSpacing.sm),
          _SectionCard(
            title: l10n.financialSummary,
            child: ref
                .watch(appointmentFinancialSummaryProvider(appointment.uuid))
                .when(
                  loading: () => const ProgressRing(),
                  error: (error, _) => InfoBar(
                    title: Text(l10n.operationFailed),
                    content: Text(error.toString()),
                    severity: InfoBarSeverity.error,
                  ),
                  data: (summary) => summary == null
                      ? Text(l10n.appointmentFinanceUnavailable)
                      : _FinancialSummaryContent(summary: summary),
                ),
          ),
        ],
      ],
    );
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final number = _whatsappNumber(appointment);
    if (number == null) return;
    final message = Uri.encodeComponent(
      l10n.whatsappAppointmentMessage(
        appointment.patientName ?? appointment.title,
        _dateTime(appointment.startAt),
      ),
    );
    final uri = Uri.parse('https://wa.me/$number?text=$message');
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!context.mounted) return;
    if (!opened) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: l10n.whatsappOpenFailed,
        type: AppToastType.error,
      );
    }
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final saved = await ref
        .read(appointmentFormControllerProvider.notifier)
        .confirm(appointment);
    if (saved != null && context.mounted) {
      await AppToast.show(
        context,
        title: l10n.updated,
        type: AppToastType.success,
      );
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.cancelAppointment,
      message: l10n.cancelAppointmentMessage,
      destructive: true,
    );
    if (!confirmed) return;

    final saved = await ref
        .read(appointmentFormControllerProvider.notifier)
        .cancel(appointment);
    if (saved != null && context.mounted) {
      await AppToast.show(
        context,
        title: l10n.appointmentCancelled,
        type: AppToastType.success,
      );
    }
  }

  Future<void> _startVisit(BuildContext context, WidgetRef ref) async {
    await showVisitFormDialog(
      context: context,
      ref: ref,
      initialVisit: VisitModel(
        uuid: '',
        patientId: appointment.patientId,
        patientUuid: appointment.patientUuid ?? '',
        patientName: appointment.patientName,
        doctorId: appointment.doctorId,
        appointmentId: appointment.id,
        appointmentUuid: appointment.uuid,
        branchId: appointment.branchId,
        visitDate: appointment.startAt,
        clinicalNotes: appointment.notes,
        status: 'draft',
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.archive,
      message: l10n.deleteAppointmentMessage,
      confirmLabel: l10n.archive,
      destructive: true,
    );
    if (!confirmed) return;

    final deleted = await ref
        .read(appointmentFormControllerProvider.notifier)
        .delete(appointment);
    if (deleted && context.mounted) {
      onClose();
      await AppToast.show(
        context,
        title: l10n.appointmentDeleted,
        type: AppToastType.success,
      );
    }
  }

  Future<void> _resize(BuildContext context, WidgetRef ref, int minutes) async {
    final l10n = AppLocalizations.of(context);
    final saved = await ref
        .read(appointmentFormControllerProvider.notifier)
        .reschedule(
          appointment,
          startAt: appointment.startAt,
          endAt: appointment.endAt.add(Duration(minutes: minutes)),
        );
    if (saved != null && context.mounted) {
      await AppToast.show(
        context,
        title: l10n.appointmentRescheduled,
        type: AppToastType.success,
      );
    }
  }
}

class _FinancialSummaryContent extends StatelessWidget {
  const _FinancialSummaryContent({required this.summary});

  final AppointmentFinancialSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            _FinancialMetric(label: l10n.total, value: summary.invoiceTotal),
            _FinancialMetric(label: l10n.paidAmount, value: summary.paidAmount),
            _FinancialMetric(
              label: l10n.remaining,
              value: summary.remainingAmount,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          summary.visitCount == 0
              ? l10n.noVisitLinkedToAppointment
              : l10n.linkedVisitId(
                  summary.visits
                      .map((visit) => visit.id)
                      .whereType<int>()
                      .join(', '),
                ),
        ),
        if (summary.invoices.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.invoiceNumber,
            style: FluentTheme.of(context).typography.bodyStrong,
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final invoice in summary.invoices)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                '${invoice.invoiceNumber ?? invoice.uuid} - '
                '${l10n.total}: ${_money(invoice.total)} | '
                '${l10n.paidAmount}: ${_money(invoice.paidAmount)} | '
                '${l10n.remaining}: ${_money(invoice.remainingAmount)}',
              ),
            ),
        ],
      ],
    );
  }
}

class _FinancialMetric extends StatelessWidget {
  const _FinancialMetric({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: FluentTheme.of(context).typography.caption),
          const SizedBox(height: 2),
          Text(
            _money(value),
            style: FluentTheme.of(context).typography.bodyStrong,
          ),
        ],
      ),
    );
  }
}

String? _whatsappNumber(AppointmentModel appointment) {
  final raw = appointment.patientPhone?.trim();
  if (raw == null || raw.isEmpty) return null;
  final digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.isEmpty) return null;
  if (digits.startsWith('+')) return digits.substring(1);
  if (digits.startsWith('00')) return digits.substring(2);
  return digits;
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: FluentTheme.of(context).typography.caption,
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: FluentTheme.of(context).typography.bodyStrong),
          const SizedBox(height: AppSpacing.xs),
          child,
        ],
      ),
    );
  }
}

String _dateTime(DateTime date) {
  final local = date.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} '
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String _money(double value) => value.toStringAsFixed(2);
