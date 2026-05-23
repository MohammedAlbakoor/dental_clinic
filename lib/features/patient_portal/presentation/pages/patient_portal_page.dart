import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/utils/localized_code_labels.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_date_time_pickers.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../data/models/patient_portal_model.dart';
import '../providers/patient_portal_providers.dart';

class PatientPortalPage extends ConsumerWidget {
  const PatientPortalPage({required this.token, super.key});

  final String token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portal = ref.watch(patientPortalProvider(token));
    final l10n = AppLocalizations.of(context);

    return ScaffoldPage(
      content: SafeArea(
        child: portal.when(
          loading: () => const Center(child: ProgressRing()),
          error: (error, _) => _PortalError(
            title: l10n.portalUnavailable,
            message: l10n.portalUnavailableMessage,
            onRetry: () => ref.invalidate(patientPortalProvider(token)),
          ),
          data: (data) => _PortalContent(token: token, data: data),
        ),
      ),
    );
  }
}

class _PortalContent extends ConsumerWidget {
  const _PortalContent({required this.token, required this.data});

  final String token;
  final PatientPortalModel data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final horizontalPadding = wide ? 48.0 : AppSpacing.md;
        final availableWidth = constraints.maxWidth - (horizontalPadding * 2);
        final sectionWidth = wide ? 420.0 : availableWidth;
        return ListView(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: AppSpacing.lg,
          ),
          children: [
            _PortalHeader(
              data: data,
              onRequestAppointment: () =>
                  _showRequestDialog(context: context, ref: ref, token: token),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                _PortalSection(
                  title: l10n.upcomingAppointments,
                  icon: FluentIcons.calendar,
                  items: data.appointments,
                  appointmentActions: true,
                  width: sectionWidth,
                  onConfirm: (item) =>
                      _confirmAppointment(context, ref, token, item),
                  onCancel: (item) =>
                      _cancelAppointment(context, ref, token, item),
                ),
                _PortalSection(
                  title: l10n.recentVisits,
                  icon: FluentIcons.clipboard_list,
                  items: data.visits,
                  width: sectionWidth,
                ),
                _PortalSection(
                  title: l10n.treatmentPlanSummary,
                  icon: FluentIcons.test_plan,
                  items: data.treatmentPlans,
                  width: sectionWidth,
                ),
                _PortalSection(
                  title: l10n.invoiceSummary,
                  icon: FluentIcons.invoice,
                  items: data.invoices,
                  width: sectionWidth,
                ),
                _PortalSection(
                  title: l10n.paymentSummary,
                  icon: FluentIcons.payment_card,
                  items: data.payments,
                  width: sectionWidth,
                ),
                if (data.portal.visibility['prescriptions'] ?? false)
                  _PortalSection(
                    title: l10n.prescriptionSummary,
                    icon: FluentIcons.medical,
                    items: data.prescriptions,
                    width: sectionWidth,
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmAppointment(
    BuildContext context,
    WidgetRef ref,
    String token,
    PortalSummaryItemModel item,
  ) async {
    final uuid = item.uuid;
    if (uuid == null || uuid.isEmpty) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(patientPortalRepositoryProvider)
          .confirmAppointment(token, uuid);
      ref.invalidate(patientPortalProvider(token));
      if (context.mounted) {
        await AppToast.show(
          context,
          title: l10n.confirmAppointment,
          type: AppToastType.success,
        );
      }
    } catch (error) {
      if (context.mounted) {
        await AppToast.show(
          context,
          title: l10n.operationFailed,
          message: error.toString(),
          type: AppToastType.error,
        );
      }
    }
  }

  Future<void> _cancelAppointment(
    BuildContext context,
    WidgetRef ref,
    String token,
    PortalSummaryItemModel item,
  ) async {
    final uuid = item.uuid;
    if (uuid == null || uuid.isEmpty) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(patientPortalRepositoryProvider)
          .cancelAppointment(token, uuid);
      ref.invalidate(patientPortalProvider(token));
      if (context.mounted) {
        await AppToast.show(
          context,
          title: l10n.cancelAppointment,
          type: AppToastType.success,
        );
      }
    } catch (error) {
      if (context.mounted) {
        await AppToast.show(
          context,
          title: l10n.operationFailed,
          message: error.toString(),
          type: AppToastType.error,
        );
      }
    }
  }

  Future<void> _showRequestDialog({
    required BuildContext context,
    required WidgetRef ref,
    required String token,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _AppointmentRequestDialog(
        options: data.appointmentRequestOptions,
        onSubmit:
            ({
              required branchId,
              required doctorId,
              chairId,
              required startAt,
              required endAt,
              notes,
            }) async {
              await ref
                  .read(patientPortalRepositoryProvider)
                  .requestAppointment(
                    token,
                    branchId: branchId,
                    doctorId: doctorId,
                    chairId: chairId,
                    startAt: startAt,
                    endAt: endAt,
                    notes: notes,
                  );
              ref.invalidate(patientPortalProvider(token));
            },
      ),
    );
  }
}

class _PortalHeader extends StatelessWidget {
  const _PortalHeader({required this.data, required this.onRequestAppointment});

  final PatientPortalModel data;
  final VoidCallback onRequestAppointment;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = FluentTheme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: theme.accentColor.lightest.withValues(alpha: 0.18),
        border: Border.all(color: theme.resources.cardStrokeColorDefault),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Wrap(
        spacing: AppSpacing.xl,
        runSpacing: AppSpacing.md,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.patientPortal, style: theme.typography.subtitle),
                const SizedBox(height: AppSpacing.xs),
                Text(data.patient.fullName, style: theme.typography.titleLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${l10n.fileNumber}: ${data.patient.fileNumber}',
                  style: theme.typography.body,
                ),
                if (data.patient.phone?.isNotEmpty ?? false)
                  Text('${l10n.phone}: ${data.patient.phone}'),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MetaLine(
                label: l10n.portalStatus,
                value: localizedCodeLabel(context, data.portal.status),
              ),
              if (data.portal.expiresAt != null)
                _MetaLine(
                  label: l10n.portalExpiresAt,
                  value: _date(data.portal.expiresAt),
                ),
              Text(
                l10n.patientPortalSecureNotice,
                style: theme.typography.caption,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton.primary(
                label: l10n.addAppointment,
                icon: FluentIcons.add_event,
                onPressed: onRequestAppointment,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PortalSection extends StatelessWidget {
  const _PortalSection({
    required this.title,
    required this.icon,
    required this.items,
    required this.width,
    this.appointmentActions = false,
    this.onConfirm,
    this.onCancel,
  });

  final String title;
  final IconData icon;
  final List<PortalSummaryItemModel> items;
  final double width;
  final bool appointmentActions;
  final ValueChanged<PortalSummaryItemModel>? onConfirm;
  final ValueChanged<PortalSummaryItemModel>? onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  style: FluentTheme.of(context).typography.subtitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (items.isEmpty)
            _PortalItem(item: PortalSummaryItemModel(title: l10n.noPortalItems))
          else
            for (final item in items) ...[
              _PortalItem(
                item: item,
                appointmentActions: appointmentActions,
                onConfirm: onConfirm,
                onCancel: onCancel,
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
        ],
      ),
    );
  }
}

class _PortalItem extends StatelessWidget {
  const _PortalItem({
    required this.item,
    this.appointmentActions = false,
    this.onConfirm,
    this.onCancel,
  });

  final PortalSummaryItemModel item;
  final bool appointmentActions;
  final ValueChanged<PortalSummaryItemModel>? onConfirm;
  final ValueChanged<PortalSummaryItemModel>? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border.all(color: theme.resources.cardStrokeColorDefault),
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.title.isEmpty ? '-' : item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (item.amount != null) Text(item.amount!),
            ],
          ),
          if (item.subtitle?.isNotEmpty ?? false) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              item.subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption,
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            children: [
              if (item.status?.isNotEmpty ?? false) _Pill(item.status!),
              if (item.date?.isNotEmpty ?? false) _Pill(_dateText(item.date)),
              if (item.dueDate?.isNotEmpty ?? false)
                _Pill('${l10n.dueDate}: ${_dateText(item.dueDate)}'),
              if (item.totalAmount != null)
                _Pill('${l10n.total}: ${item.totalAmount}'),
              if (item.paidAmount != null)
                _Pill('${l10n.paidAmount}: ${item.paidAmount}'),
              if (item.isRefund) _Pill(l10n.refunded),
              for (final detail in item.details)
                if (detail.isNotEmpty) _Pill(detail),
            ],
          ),
          if (appointmentActions &&
              (item.canConfirm || item.canCancel) &&
              item.uuid != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              children: [
                if (item.canConfirm)
                  AppButton.primary(
                    label: l10n.confirmAppointment,
                    icon: FluentIcons.accept,
                    compact: true,
                    onPressed: () => onConfirm?.call(item),
                  ),
                if (item.canCancel)
                  AppButton.danger(
                    label: l10n.cancelAppointment,
                    icon: FluentIcons.cancel,
                    compact: true,
                    onPressed: () => onCancel?.call(item),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AppointmentRequestDialog extends StatefulWidget {
  const _AppointmentRequestDialog({
    required this.options,
    required this.onSubmit,
  });

  final PortalAppointmentRequestOptionsModel options;
  final Future<void> Function({
    required int branchId,
    required int doctorId,
    int? chairId,
    required DateTime startAt,
    required DateTime endAt,
    String? notes,
  })
  onSubmit;

  @override
  State<_AppointmentRequestDialog> createState() =>
      _AppointmentRequestDialogState();
}

class _AppointmentRequestDialogState extends State<_AppointmentRequestDialog> {
  final _branchController = TextEditingController();
  final _doctorController = TextEditingController();
  final _chairController = TextEditingController();
  final _notesController = TextEditingController();
  PortalReferenceOptionModel? _selectedBranch;
  PortalReferenceOptionModel? _selectedDoctor;
  late DateTime _startDate;
  late DateTime _startTime;
  late DateTime _endDate;
  late DateTime _endTime;
  String? _error;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final start = _nextHalfHour();
    final end = start.add(const Duration(minutes: 30));
    _startDate = start;
    _startTime = start;
    _endDate = end;
    _endTime = end;
  }

  @override
  void dispose() {
    _branchController.dispose();
    _doctorController.dispose();
    _chairController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ContentDialog(
      title: Text(l10n.addAppointment),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ...[
                InfoBar(
                  title: Text(l10n.operationFailed),
                  content: Text(_error!),
                  severity: InfoBarSeverity.error,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              _referencePicker(
                context: context,
                label: l10n.branch,
                value: _selectedBranch,
                items: widget.options.branches,
                fallbackController: _branchController,
                onChanged: (value) => setState(() => _selectedBranch = value),
              ),
              const SizedBox(height: AppSpacing.sm),
              _referencePicker(
                context: context,
                label: l10n.doctor,
                value: _selectedDoctor,
                items: widget.options.doctors,
                fallbackController: _doctorController,
                onChanged: (value) => setState(() => _selectedDoctor = value),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextBox(
                controller: _chairController,
                placeholder: l10n.chair,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.sm),
              _DateTimeRow(
                date: _startDate,
                time: _startTime,
                dateLabel: l10n.startDate,
                timeLabel: l10n.startTime,
                onDateChanged: (value) => setState(() => _startDate = value),
                onTimeChanged: (value) => setState(() => _startTime = value),
              ),
              const SizedBox(height: AppSpacing.sm),
              _DateTimeRow(
                date: _endDate,
                time: _endTime,
                dateLabel: l10n.endDate,
                timeLabel: l10n.endTime,
                onDateChanged: (value) => setState(() => _endDate = value),
                onTimeChanged: (value) => setState(() => _endTime = value),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextBox(
                controller: _notesController,
                placeholder: l10n.notes,
                maxLines: 3,
              ),
            ],
          ),
        ),
      ),
      actions: [
        Button(
          onPressed: _submitting
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting ? const ProgressRing() : Text(l10n.submit),
        ),
      ],
    );
  }

  Widget _referencePicker({
    required BuildContext context,
    required String label,
    required PortalReferenceOptionModel? value,
    required List<PortalReferenceOptionModel> items,
    required TextEditingController fallbackController,
    required ValueChanged<PortalReferenceOptionModel?> onChanged,
  }) {
    if (items.isEmpty) {
      return TextBox(
        controller: fallbackController,
        placeholder: label,
        keyboardType: TextInputType.number,
      );
    }

    return ComboBox<PortalReferenceOptionModel>(
      value: value,
      isExpanded: true,
      placeholder: Text(label),
      items: [
        for (final item in items)
          ComboBoxItem(
            value: item,
            child: Text(
              item.subtitle == null || item.subtitle!.isEmpty
                  ? item.name
                  : '${item.name} - ${item.subtitle}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }

  Future<void> _submit() async {
    final branchId =
        _selectedBranch?.id ?? int.tryParse(_branchController.text.trim());
    final doctorId =
        _selectedDoctor?.id ?? int.tryParse(_doctorController.text.trim());
    final chairId = int.tryParse(_chairController.text.trim());
    final startAt = _combineDateAndTime(_startDate, _startTime);
    final endAt = _combineDateAndTime(_endDate, _endTime);
    if (branchId == null || doctorId == null) {
      setState(() => _error = AppLocalizations.of(context).requiredField);
      return;
    }
    if (!endAt.isAfter(startAt)) {
      setState(
        () => _error = AppLocalizations.of(context).endAfterStartMessage,
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onSubmit(
        branchId: branchId,
        doctorId: doctorId,
        chairId: chairId,
        startAt: startAt,
        endAt: endAt,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = error.toString();
        });
      }
    }
  }
}

class _DateTimeRow extends StatelessWidget {
  const _DateTimeRow({
    required this.date,
    required this.time,
    required this.dateLabel,
    required this.timeLabel,
    required this.onDateChanged,
    required this.onTimeChanged,
  });

  final DateTime date;
  final DateTime time;
  final String dateLabel;
  final String timeLabel;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<DateTime> onTimeChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        SizedBox(
          width: 250,
          child: AppDatePickerField(
            label: dateLabel,
            selected: date,
            onChanged: onDateChanged,
            startDate: DateTime.now(),
            endDate: DateTime.now().add(const Duration(days: 365)),
          ),
        ),
        SizedBox(
          width: 180,
          child: AppTimePickerField(
            label: timeLabel,
            selected: time,
            onChanged: onTimeChanged,
            minuteIncrement: 5,
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: theme.resources.controlFillColorSecondary,
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Text(label, style: theme.typography.caption),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text('$label: $value');
  }
}

class _PortalError extends StatelessWidget {
  const _PortalError({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(FluentIcons.blocked, size: 42, color: theme.accentColor),
            const SizedBox(height: AppSpacing.md),
            Text(title, style: theme.typography.subtitle),
            const SizedBox(height: AppSpacing.xs),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            AppButton.primary(
              label: l10n.retry,
              icon: FluentIcons.refresh,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

String _date(DateTime? date) {
  if (date == null) {
    return '-';
  }
  return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String _dateText(String? value) {
  final parsed = DateTime.tryParse(value ?? '');
  return parsed == null ? value ?? '-' : _date(parsed);
}

DateTime _combineDateAndTime(DateTime date, DateTime time) {
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

DateTime _nextHalfHour() {
  final now = DateTime.now();
  final roundedMinute = now.minute < 30 ? 30 : 0;
  final baseHour = roundedMinute == 0 ? now.hour + 1 : now.hour;
  return DateTime(now.year, now.month, now.day, baseHour, roundedMinute);
}
