import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/appointment_filters.dart';
import '../../data/models/appointment_model.dart';
import '../providers/appointments_providers.dart';
import '../widgets/appointment_detail_panel.dart';
import '../widgets/appointments_calendar_board.dart';
import '../widgets/create_appointment_dialog.dart';
import '../widgets/waiting_list_panel.dart';

class AppointmentsCalendarPage extends ConsumerStatefulWidget {
  const AppointmentsCalendarPage({super.key});

  @override
  ConsumerState<AppointmentsCalendarPage> createState() =>
      _AppointmentsCalendarPageState();
}

class _AppointmentsCalendarPageState
    extends ConsumerState<AppointmentsCalendarPage> {
  final _doctorController = TextEditingController();
  final _chairController = TextEditingController();

  @override
  void dispose() {
    _doctorController.dispose();
    _chairController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final filters = ref.watch(calendarFiltersProvider);
    final appointments = ref.watch(appointmentsCalendarProvider);
    final waitingList = ref.watch(waitingListProvider);
    final selectedUuid = ref.watch(selectedAppointmentUuidProvider);
    final selectedAppointment = _selectedAppointment(selectedUuid);

    if (!auth.hasPermission(PermissionKeys.appointmentsView)) {
      return ScaffoldPage(
        content: AppEmptyState(
          title: l10n.accessDeniedTitle,
          message: l10n.accessDeniedMessage,
          icon: FluentIcons.blocked,
        ),
      );
    }

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(child: Text(l10n.appointments)),
            AppButton.secondary(
              label: l10n.today,
              icon: FluentIcons.goto_today,
              compact: true,
              onPressed: () =>
                  ref.read(calendarFiltersProvider.notifier).goToday(),
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () =>
                  ref.read(calendarFiltersProvider.notifier).move(-1),
            ),
            IconButton(
              icon: const Icon(FluentIcons.forward),
              onPressed: () =>
                  ref.read(calendarFiltersProvider.notifier).move(1),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () {
                ref.invalidate(appointmentsCalendarProvider);
                ref.invalidate(waitingListProvider);
                ref.invalidate(availabilityProvider);
              },
            ),
            const SizedBox(width: AppSpacing.sm),
            if (auth.hasPermission(PermissionKeys.appointmentsCreate))
              AppButton.primary(
                label: l10n.addAppointment,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => showCreateAppointmentDialog(
                  context: context,
                  ref: ref,
                  startAt: _defaultSlot(filters),
                  endAt: _defaultSlot(filters).add(const Duration(minutes: 30)),
                  doctorId: filters.doctorId,
                  doctorUuid: filters.doctorUuid,
                  chairId: filters.chairId,
                ),
              ),
          ],
        ),
      ),
      content: Stack(
        children: [
          Column(
            children: [
              _CalendarFilters(
                filters: filters,
                doctorController: _doctorController,
                chairController: _chairController,
                onChanged: (next) {
                  ref.read(calendarFiltersProvider.notifier).setFilters(next);
                },
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: appointments.when(
                    loading: () => const Center(child: ProgressRing()),
                    error: (error, _) => InfoBar(
                      title: Text(l10n.operationFailed),
                      content: Text(error.toString()),
                      severity: InfoBarSeverity.error,
                    ),
                    data: (items) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: items.isEmpty
                                ? AppEmptyState(
                                    title: l10n.noAppointmentsTitle,
                                    message: l10n.noAppointmentsMessage,
                                    icon: FluentIcons.calendar,
                                    actionLabel:
                                        auth.hasPermission(
                                          PermissionKeys.appointmentsCreate,
                                        )
                                        ? l10n.addAppointment
                                        : null,
                                    onActionPressed:
                                        auth.hasPermission(
                                          PermissionKeys.appointmentsCreate,
                                        )
                                        ? () => showCreateAppointmentDialog(
                                            context: context,
                                            ref: ref,
                                            startAt: _defaultSlot(filters),
                                            endAt: _defaultSlot(
                                              filters,
                                            ).add(const Duration(minutes: 30)),
                                          )
                                        : null,
                                  )
                                : AppointmentsCalendarBoard(
                                    filters: filters,
                                    appointments: items,
                                    selectedUuid: selectedUuid,
                                    onAppointmentPressed: _selectAppointment,
                                    onSlotDoublePressed: _createFromSlot,
                                    onAppointmentDropped: _dropAppointment,
                                    onAppointmentResized: _resizeAppointment,
                                  ),
                          ),
                          if (filters.showWaitingList) ...[
                            const SizedBox(width: AppSpacing.md),
                            waitingList.when(
                              loading: () => const SizedBox(
                                width: 300,
                                child: Center(child: ProgressRing()),
                              ),
                              error: (error, _) => SizedBox(
                                width: 300,
                                child: InfoBar(
                                  title: Text(l10n.operationFailed),
                                  content: Text(error.toString()),
                                  severity: InfoBarSeverity.error,
                                ),
                              ),
                              data: (rows) => WaitingListPanel(
                                appointments: rows,
                                onAppointmentPressed: _selectAppointment,
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          AppointmentDetailPanel(
            appointment: selectedAppointment,
            visible: selectedAppointment != null,
            onClose: () {
              ref.read(selectedAppointmentUuidProvider.notifier).select(null);
            },
          ),
        ],
      ),
    );
  }

  AppointmentModel? _selectedAppointment(String? uuid) {
    if (uuid == null) return null;
    final calendar = ref
        .watch(appointmentsCalendarProvider)
        .maybeWhen(data: (value) => value, orElse: () => const []);
    final waiting = ref
        .watch(waitingListProvider)
        .maybeWhen(data: (value) => value, orElse: () => const []);
    for (final appointment in [...calendar, ...waiting]) {
      if (appointment.uuid == uuid) {
        return appointment;
      }
    }
    return null;
  }

  void _selectAppointment(AppointmentModel appointment) {
    ref.read(selectedAppointmentUuidProvider.notifier).select(appointment.uuid);
  }

  Future<void> _createFromSlot(AppointmentSlotIntent slot) async {
    final auth = ref.read(authControllerProvider);
    if (!auth.hasPermission(PermissionKeys.appointmentsCreate)) return;
    await showCreateAppointmentDialog(
      context: context,
      ref: ref,
      startAt: slot.startAt,
      endAt: slot.endAt,
      doctorId: slot.doctorId ?? ref.read(calendarFiltersProvider).doctorId,
      doctorUuid: ref.read(calendarFiltersProvider).doctorUuid,
      chairId: slot.chairId ?? ref.read(calendarFiltersProvider).chairId,
    );
  }

  Future<void> _dropAppointment(AppointmentDropIntent intent) async {
    await _rescheduleWithConflictPrompt(
      intent.appointment,
      startAt: intent.startAt,
      endAt: intent.endAt,
      doctorId: intent.doctorId,
      chairId: intent.chairId,
    );
  }

  Future<void> _resizeAppointment(AppointmentResizeIntent intent) async {
    if (intent.minutesDelta < 0 &&
        intent.appointment.duration.inMinutes <= 15) {
      return;
    }
    await _rescheduleWithConflictPrompt(
      intent.appointment,
      startAt: intent.appointment.startAt,
      endAt: intent.appointment.endAt.add(
        Duration(minutes: intent.minutesDelta),
      ),
    );
  }

  Future<void> _rescheduleWithConflictPrompt(
    AppointmentModel appointment, {
    required DateTime startAt,
    required DateTime endAt,
    int? doctorId,
    int? chairId,
  }) async {
    final l10n = AppLocalizations.of(context);
    final auth = ref.read(authControllerProvider);
    if (!auth.hasPermission(PermissionKeys.appointmentsReschedule)) return;

    final candidate = appointment.copyWith(
      startAt: startAt,
      endAt: endAt,
      doctorId: doctorId ?? appointment.doctorId,
      chairId: chairId ?? appointment.chairId,
    );
    final hasConflict = await ref
        .read(appointmentFormControllerProvider.notifier)
        .hasLocalConflict(candidate, exceptUuid: appointment.uuid);
    if (hasConflict && mounted) {
      final proceed = await ConfirmDialog.show(
        context: context,
        title: l10n.conflictDetected,
        message: l10n.conflictDetectedMessage,
        destructive: true,
      );
      if (!proceed) return;
    }

    final saved = await ref
        .read(appointmentFormControllerProvider.notifier)
        .reschedule(
          appointment,
          startAt: startAt,
          endAt: endAt,
          doctorId: doctorId,
          chairId: chairId,
        );
    if (saved != null && mounted) {
      await AppToast.show(
        context,
        title: l10n.appointmentRescheduled,
        type: AppToastType.success,
      );
    } else if (mounted) {
      final error = ref.read(appointmentFormControllerProvider).errorMessage;
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: error,
        type: AppToastType.error,
      );
    }
  }
}

class _CalendarFilters extends ConsumerWidget {
  const _CalendarFilters({
    required this.filters,
    required this.doctorController,
    required this.chairController,
    required this.onChanged,
  });

  final AppointmentFilters filters;
  final TextEditingController doctorController;
  final TextEditingController chairController;
  final ValueChanged<AppointmentFilters> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final doctors = ref
        .watch(doctorSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final referenceSearch = ref.read(referenceSelectorSearchProvider);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: AppCard(
        child: Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            SizedBox(
              width: 140,
              child: InfoLabel(
                label: l10n.calendarView,
                child: ComboBox<CalendarViewMode>(
                  value: filters.viewMode,
                  isExpanded: true,
                  items: [
                    ComboBoxItem(
                      value: CalendarViewMode.day,
                      child: Text(l10n.dayView),
                    ),
                    ComboBoxItem(
                      value: CalendarViewMode.week,
                      child: Text(l10n.weekView),
                    ),
                    ComboBoxItem(
                      value: CalendarViewMode.month,
                      child: Text(l10n.monthView),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      onChanged(filters.copyWith(viewMode: value));
                    }
                  },
                ),
              ),
            ),
            SizedBox(
              width: 150,
              child: InfoLabel(
                label: l10n.groupBy,
                child: ComboBox<CalendarGroupMode>(
                  value: filters.groupMode,
                  isExpanded: true,
                  items: [
                    ComboBoxItem(
                      value: CalendarGroupMode.none,
                      child: Text(l10n.noGrouping),
                    ),
                    ComboBoxItem(
                      value: CalendarGroupMode.doctor,
                      child: Text(l10n.doctorColumns),
                    ),
                    ComboBoxItem(
                      value: CalendarGroupMode.chair,
                      child: Text(l10n.chairColumns),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      onChanged(filters.copyWith(groupMode: value));
                    }
                  },
                ),
              ),
            ),
            SizedBox(
              width: 135,
              child: AppSelectorField(
                label: l10n.doctor,
                value: filters.doctorUuid ?? '',
                placeholder: l10n.doctor,
                items: doctors,
                search: referenceSearch.doctors,
                filterLocally: false,
                itemValue: (doctor) => doctor.uuid,
                itemLabel: (doctor) => doctor.name,
                onChanged: (value) {
                  doctorController.text = '';
                  onChanged(
                    filters.copyWith(
                      doctorUuid: value,
                      clearDoctor: value == null || value.trim().isEmpty,
                    ),
                  );
                },
                onItemSelected: (doctor) {
                  doctorController.text = doctor?.id?.toString() ?? '';
                  onChanged(
                    filters.copyWith(
                      doctorId: doctor?.id,
                      doctorUuid: doctor?.uuid,
                      clearDoctor: doctor == null,
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              width: 130,
              child: InfoLabel(
                label: l10n.chair,
                child: TextBox(
                  controller: chairController,
                  placeholder: l10n.chair,
                  onChanged: (value) => onChanged(
                    filters.copyWith(
                      chairId: int.tryParse(value),
                      clearChair: value.trim().isEmpty,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 145,
              child: InfoLabel(
                label: l10n.status,
                child: ComboBox<String>(
                  value: filters.status,
                  isExpanded: true,
                  placeholder: Text(l10n.allStatuses),
                  items: [
                    ComboBoxItem(
                      value: 'new',
                      child: Text(l10n.appointmentStatusNew),
                    ),
                    ComboBoxItem(
                      value: 'confirmed',
                      child: Text(l10n.appointmentStatusConfirmed),
                    ),
                    ComboBoxItem(
                      value: 'arrived',
                      child: Text(l10n.appointmentStatusArrived),
                    ),
                    ComboBoxItem(
                      value: 'no_show',
                      child: Text(l10n.appointmentStatusNoShow),
                    ),
                    ComboBoxItem(
                      value: 'cancelled',
                      child: Text(l10n.cancelled),
                    ),
                    ComboBoxItem(
                      value: 'postponed',
                      child: Text(l10n.appointmentStatusPostponed),
                    ),
                    ComboBoxItem(
                      value: 'in_treatment',
                      child: Text(l10n.appointmentStatusInTreatment),
                    ),
                    ComboBoxItem(
                      value: 'completed',
                      child: Text(l10n.completed),
                    ),
                  ],
                  onChanged: (value) => onChanged(
                    filters.copyWith(status: value, clearStatus: value == null),
                  ),
                ),
              ),
            ),
            ToggleSwitch(
              checked: filters.showWaitingList,
              content: Text(l10n.showWaitingList),
              onChanged: (value) =>
                  onChanged(filters.copyWith(showWaitingList: value)),
            ),
          ],
        ),
      ),
    );
  }
}

DateTime _defaultSlot(AppointmentFilters filters) {
  final date = filters.anchorDate;
  final now = DateTime.now();
  if (date.year == now.year && date.month == now.month && date.day == now.day) {
    final minute = now.minute < 30 ? 30 : 60;
    return DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
    ).add(Duration(minutes: minute));
  }
  return DateTime(date.year, date.month, date.day, 9);
}
