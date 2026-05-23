import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/utils/display_name.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../data/models/appointment_filters.dart';
import '../../data/models/appointment_model.dart';
import 'appointment_status_badge.dart';

class AppointmentSlotIntent {
  const AppointmentSlotIntent({
    required this.startAt,
    required this.endAt,
    this.doctorId,
    this.chairId,
  });

  final DateTime startAt;
  final DateTime endAt;
  final int? doctorId;
  final int? chairId;
}

class AppointmentDropIntent {
  const AppointmentDropIntent({
    required this.appointment,
    required this.startAt,
    required this.endAt,
    this.doctorId,
    this.chairId,
  });

  final AppointmentModel appointment;
  final DateTime startAt;
  final DateTime endAt;
  final int? doctorId;
  final int? chairId;
}

class AppointmentResizeIntent {
  const AppointmentResizeIntent({
    required this.appointment,
    required this.minutesDelta,
  });

  final AppointmentModel appointment;
  final int minutesDelta;
}

class AppointmentsCalendarBoard extends StatelessWidget {
  const AppointmentsCalendarBoard({
    required this.filters,
    required this.appointments,
    required this.selectedUuid,
    required this.onAppointmentPressed,
    required this.onSlotDoublePressed,
    required this.onAppointmentDropped,
    required this.onAppointmentResized,
    super.key,
  });

  final AppointmentFilters filters;
  final List<AppointmentModel> appointments;
  final String? selectedUuid;
  final ValueChanged<AppointmentModel> onAppointmentPressed;
  final ValueChanged<AppointmentSlotIntent> onSlotDoublePressed;
  final ValueChanged<AppointmentDropIntent> onAppointmentDropped;
  final ValueChanged<AppointmentResizeIntent> onAppointmentResized;

  @override
  Widget build(BuildContext context) {
    if (filters.viewMode == CalendarViewMode.month) {
      return _MonthCalendar(
        filters: filters,
        appointments: appointments,
        selectedUuid: selectedUuid,
        onAppointmentPressed: onAppointmentPressed,
        onSlotDoublePressed: onSlotDoublePressed,
      );
    }

    return _TimeGridCalendar(
      filters: filters,
      appointments: appointments,
      selectedUuid: selectedUuid,
      onAppointmentPressed: onAppointmentPressed,
      onSlotDoublePressed: onSlotDoublePressed,
      onAppointmentDropped: onAppointmentDropped,
      onAppointmentResized: onAppointmentResized,
    );
  }
}

class _TimeGridCalendar extends StatelessWidget {
  const _TimeGridCalendar({
    required this.filters,
    required this.appointments,
    required this.selectedUuid,
    required this.onAppointmentPressed,
    required this.onSlotDoublePressed,
    required this.onAppointmentDropped,
    required this.onAppointmentResized,
  });

  static const _hourHeight = 72.0;
  static const _timeColumnWidth = 64.0;
  static const _headerHeight = 42.0;
  static const _dayStartHour = 8;
  static const _dayEndHour = 18;

  final AppointmentFilters filters;
  final List<AppointmentModel> appointments;
  final String? selectedUuid;
  final ValueChanged<AppointmentModel> onAppointmentPressed;
  final ValueChanged<AppointmentSlotIntent> onSlotDoublePressed;
  final ValueChanged<AppointmentDropIntent> onAppointmentDropped;
  final ValueChanged<AppointmentResizeIntent> onAppointmentResized;

  @override
  Widget build(BuildContext context) {
    final columns = _columns(context);
    final totalHeight =
        _headerHeight + (_dayEndHour - _dayStartHour) * _hourHeight;
    final minWidth = _timeColumnWidth + columns.length * 190;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Scrollbar(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: math.max(minWidth.toDouble(), 780),
            child: SingleChildScrollView(
              child: SizedBox(
                height: totalHeight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TimeRuler(
                      headerHeight: _headerHeight,
                      hourHeight: _hourHeight,
                      startHour: _dayStartHour,
                      endHour: _dayEndHour,
                    ),
                    for (final column in columns)
                      Expanded(
                        child: _TimeColumn(
                          column: column,
                          appointments: _appointmentsForColumn(column),
                          selectedUuid: selectedUuid,
                          onAppointmentPressed: onAppointmentPressed,
                          onSlotDoublePressed: onSlotDoublePressed,
                          onAppointmentDropped: onAppointmentDropped,
                          onAppointmentResized: onAppointmentResized,
                          headerHeight: _headerHeight,
                          hourHeight: _hourHeight,
                          startHour: _dayStartHour,
                          endHour: _dayEndHour,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<_CalendarColumn> _columns(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (filters.viewMode == CalendarViewMode.day &&
        filters.groupMode != CalendarGroupMode.none) {
      final ids = appointments
          .map(
            (appointment) => filters.groupMode == CalendarGroupMode.doctor
                ? appointment.doctorId
                : appointment.chairId,
          )
          .whereType<int>()
          .toSet();
      if (filters.groupMode == CalendarGroupMode.doctor &&
          filters.doctorId != null) {
        ids.add(filters.doctorId!);
      }
      if (filters.groupMode == CalendarGroupMode.chair &&
          filters.chairId != null) {
        ids.add(filters.chairId!);
      }
      final sortedIds = ids.toList()..sort();
      final fallback = filters.groupMode == CalendarGroupMode.doctor
          ? [filters.doctorId ?? 1]
          : [filters.chairId ?? 1];
      return [
        for (final id in sortedIds.isEmpty ? fallback : sortedIds)
          _CalendarColumn(
            date: filters.rangeStart,
            label: filters.groupMode == CalendarGroupMode.doctor
                ? _doctorColumnLabel(l10n, id)
                : _chairColumnLabel(l10n, id),
            doctorId: filters.groupMode == CalendarGroupMode.doctor ? id : null,
            chairId: filters.groupMode == CalendarGroupMode.chair ? id : null,
          ),
      ];
    }

    final days = filters.viewMode == CalendarViewMode.day ? 1 : 7;
    return [
      for (var index = 0; index < days; index++)
        _CalendarColumn(
          date: filters.rangeStart.add(Duration(days: index)),
          label: _weekdayLabel(
            l10n,
            filters.rangeStart.add(Duration(days: index)),
          ),
        ),
    ];
  }

  List<AppointmentModel> _appointmentsForColumn(_CalendarColumn column) {
    return appointments.where((appointment) {
      final sameDay =
          appointment.startAt.year == column.date.year &&
          appointment.startAt.month == column.date.month &&
          appointment.startAt.day == column.date.day;
      final matchesDoctor =
          column.doctorId == null || appointment.doctorId == column.doctorId;
      final matchesChair =
          column.chairId == null || appointment.chairId == column.chairId;
      return sameDay &&
          matchesDoctor &&
          matchesChair &&
          !appointment.isWaitingList;
    }).toList();
  }

  String _doctorColumnLabel(AppLocalizations l10n, int id) {
    for (final appointment in appointments) {
      if (appointment.doctorId == id &&
          appointment.doctorName != null &&
          appointment.doctorName!.trim().isNotEmpty) {
        return appointment.doctorName!.trim();
      }
    }

    return displayNamedReference(l10n.doctor, id, null);
  }

  String _chairColumnLabel(AppLocalizations l10n, int id) {
    for (final appointment in appointments) {
      if (appointment.chairId == id &&
          appointment.chairName != null &&
          appointment.chairName!.trim().isNotEmpty) {
        return appointment.chairName!.trim();
      }
    }

    return displayNumberedLabel(l10n.chair, id, null);
  }
}

class _TimeRuler extends StatelessWidget {
  const _TimeRuler({
    required this.headerHeight,
    required this.hourHeight,
    required this.startHour,
    required this.endHour,
  });

  final double headerHeight;
  final double hourHeight;
  final int startHour;
  final int endHour;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return SizedBox(
      width: _TimeGridCalendar._timeColumnWidth,
      child: Column(
        children: [
          SizedBox(height: headerHeight),
          for (var hour = startHour; hour < endHour; hour++)
            SizedBox(
              height: hourHeight,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(top: 4, end: 8),
                child: Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: Text(
                    '${hour.toString().padLeft(2, '0')}:00',
                    style: theme.typography.caption,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimeColumn extends StatelessWidget {
  const _TimeColumn({
    required this.column,
    required this.appointments,
    required this.selectedUuid,
    required this.onAppointmentPressed,
    required this.onSlotDoublePressed,
    required this.onAppointmentDropped,
    required this.onAppointmentResized,
    required this.headerHeight,
    required this.hourHeight,
    required this.startHour,
    required this.endHour,
  });

  final _CalendarColumn column;
  final List<AppointmentModel> appointments;
  final String? selectedUuid;
  final ValueChanged<AppointmentModel> onAppointmentPressed;
  final ValueChanged<AppointmentSlotIntent> onSlotDoublePressed;
  final ValueChanged<AppointmentDropIntent> onAppointmentDropped;
  final ValueChanged<AppointmentResizeIntent> onAppointmentResized;
  final double headerHeight;
  final double hourHeight;
  final int startHour;
  final int endHour;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final now = DateTime.now();
    final isToday =
        column.date.year == now.year &&
        column.date.month == now.month &&
        column.date.day == now.day;

    return Container(
      decoration: BoxDecoration(
        border: BorderDirectional(
          start: BorderSide(color: theme.resources.cardStrokeColorDefault),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: headerHeight,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isToday
                  ? theme.accentColor.lightest.withValues(alpha: 0.32)
                  : theme.resources.subtleFillColorSecondary,
              border: Border(
                bottom: BorderSide(
                  color: theme.resources.cardStrokeColorDefault,
                ),
              ),
            ),
            child: Text(
              column.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.bodyStrong,
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                for (var hour = startHour; hour < endHour; hour++)
                  Positioned(
                    top: (hour - startHour) * hourHeight,
                    left: 0,
                    right: 0,
                    height: hourHeight,
                    child: _SlotCell(
                      startAt: DateTime(
                        column.date.year,
                        column.date.month,
                        column.date.day,
                        hour,
                      ),
                      endAt: DateTime(
                        column.date.year,
                        column.date.month,
                        column.date.day,
                        hour,
                        30,
                      ),
                      doctorId: column.doctorId,
                      chairId: column.chairId,
                      onSlotDoublePressed: onSlotDoublePressed,
                      onAppointmentDropped: onAppointmentDropped,
                    ),
                  ),
                if (isToday)
                  _TodayIndicator(hourHeight: hourHeight, startHour: startHour),
                for (final appointment in appointments)
                  _PositionedAppointment(
                    appointment: appointment,
                    selected: selectedUuid == appointment.uuid,
                    hourHeight: hourHeight,
                    startHour: startHour,
                    onPressed: onAppointmentPressed,
                    onResized: onAppointmentResized,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotCell extends StatelessWidget {
  const _SlotCell({
    required this.startAt,
    required this.endAt,
    required this.doctorId,
    required this.chairId,
    required this.onSlotDoublePressed,
    required this.onAppointmentDropped,
  });

  final DateTime startAt;
  final DateTime endAt;
  final int? doctorId;
  final int? chairId;
  final ValueChanged<AppointmentSlotIntent> onSlotDoublePressed;
  final ValueChanged<AppointmentDropIntent> onAppointmentDropped;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return DragTarget<AppointmentModel>(
      onAcceptWithDetails: (details) {
        final duration = details.data.duration;
        onAppointmentDropped(
          AppointmentDropIntent(
            appointment: details.data,
            startAt: startAt,
            endAt: startAt.add(duration),
            doctorId: doctorId,
            chairId: chairId,
          ),
        );
      },
      builder: (context, candidateData, rejectedData) {
        return GestureDetector(
          onDoubleTap: () => onSlotDoublePressed(
            AppointmentSlotIntent(
              startAt: startAt,
              endAt: endAt,
              doctorId: doctorId,
              chairId: chairId,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: candidateData.isEmpty
                  ? Colors.transparent
                  : theme.accentColor.lightest.withValues(alpha: 0.26),
              border: Border(
                bottom: BorderSide(
                  color: theme.resources.cardStrokeColorDefault,
                ),
              ),
            ),
            child: const SizedBox.expand(),
          ),
        );
      },
    );
  }
}

class _PositionedAppointment extends StatelessWidget {
  const _PositionedAppointment({
    required this.appointment,
    required this.selected,
    required this.hourHeight,
    required this.startHour,
    required this.onPressed,
    required this.onResized,
  });

  final AppointmentModel appointment;
  final bool selected;
  final double hourHeight;
  final int startHour;
  final ValueChanged<AppointmentModel> onPressed;
  final ValueChanged<AppointmentResizeIntent> onResized;

  @override
  Widget build(BuildContext context) {
    final startMinutes =
        appointment.startAt.hour * 60 + appointment.startAt.minute;
    final dayStartMinutes = startHour * 60;
    final top = ((startMinutes - dayStartMinutes) / 60) * hourHeight;
    final height = math.max(
      38.0,
      appointment.duration.inMinutes / 60 * hourHeight,
    );

    return PositionedDirectional(
      top: math.max(0, top),
      start: 8,
      end: 8,
      height: height,
      child: Draggable<AppointmentModel>(
        data: appointment,
        feedback: SizedBox(
          width: 220,
          child: Opacity(
            opacity: 0.88,
            child: _AppointmentBlock(
              appointment: appointment,
              selected: true,
              onPressed: () => onPressed(appointment),
              onResized: onResized,
            ),
          ),
        ),
        childWhenDragging: Opacity(
          opacity: 0.35,
          child: _AppointmentBlock(
            appointment: appointment,
            selected: selected,
            onPressed: () => onPressed(appointment),
            onResized: onResized,
          ),
        ),
        child: _AppointmentBlock(
          appointment: appointment,
          selected: selected,
          onPressed: () => onPressed(appointment),
          onResized: onResized,
        ),
      ),
    );
  }
}

class _AppointmentBlock extends StatelessWidget {
  const _AppointmentBlock({
    required this.appointment,
    required this.selected,
    required this.onPressed,
    required this.onResized,
  });

  final AppointmentModel appointment;
  final bool selected;
  final VoidCallback onPressed;
  final ValueChanged<AppointmentResizeIntent> onResized;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final color = _hexColor(appointment.color) ?? theme.accentColor;
    final label = '${_time(appointment.startAt)} ${appointment.title}';
    final doctorLabel = displayNamedReference(
      l10n.doctor,
      appointment.doctorId,
      appointment.doctorName,
    );
    final chairLabel = appointment.chairId == null
        ? ''
        : ' - ${l10n.chair}: ${displayNumberedLabel(l10n.chair, appointment.chairId, appointment.chairName)}';

    return Tooltip(
      message: '$label\n${l10n.doctor}: $doctorLabel$chairLabel',
      child: GestureDetector(
        onTap: onPressed,
        child: AnimatedContainer(
          duration: theme.fastAnimationDuration,
          decoration: BoxDecoration(
            color: color.withValues(alpha: selected ? 0.24 : 0.16),
            borderRadius: BorderRadius.circular(AppRadii.sm),
            border: Border.all(
              color: selected ? theme.accentColor : color,
              width: selected ? 2 : 1,
            ),
          ),
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 58;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.bodyStrong,
                        ),
                      ),
                      if (appointment.isEmergency)
                        Icon(FluentIcons.warning, size: 13, color: Colors.red),
                    ],
                  ),
                  if (!compact) ...[
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 4,
                      runSpacing: 3,
                      children: [
                        AppointmentStatusBadge(status: appointment.status),
                        if (appointment.hasPendingSync)
                          const AppointmentStatusBadge(status: 'postponed'),
                        if (appointment.hasConflict)
                          Icon(FluentIcons.error, size: 14, color: Colors.red),
                      ],
                    ),
                    const Spacer(),
                    GestureDetector(
                      onVerticalDragEnd: (details) {
                        final delta = (details.primaryVelocity ?? 0) > 0
                            ? 15
                            : -15;
                        onResized(
                          AppointmentResizeIntent(
                            appointment: appointment,
                            minutesDelta: delta,
                          ),
                        );
                      },
                      child: Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TodayIndicator extends StatelessWidget {
  const _TodayIndicator({required this.hourHeight, required this.startHour});

  final double hourHeight;
  final int startHour;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    if (now.hour < startHour || now.hour >= _TimeGridCalendar._dayEndHour) {
      return const SizedBox.shrink();
    }
    final top =
        ((now.hour * 60 + now.minute - startHour * 60) / 60) * hourHeight;
    return PositionedDirectional(
      top: top,
      start: 0,
      end: 0,
      child: Container(height: 2, color: Colors.red),
    );
  }
}

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.filters,
    required this.appointments,
    required this.selectedUuid,
    required this.onAppointmentPressed,
    required this.onSlotDoublePressed,
  });

  final AppointmentFilters filters;
  final List<AppointmentModel> appointments;
  final String? selectedUuid;
  final ValueChanged<AppointmentModel> onAppointmentPressed;
  final ValueChanged<AppointmentSlotIntent> onSlotDoublePressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final start = filters.rangeStart;
    final gridStart = start.subtract(Duration(days: start.weekday - 1));
    final days = [
      for (var index = 0; index < 42; index++)
        gridStart.add(Duration(days: index)),
    ];
    final now = DateTime.now();

    return AppCard(
      padding: EdgeInsets.zero,
      child: GridView.builder(
        padding: const EdgeInsets.all(AppSpacing.sm),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7,
          mainAxisExtent: 138,
          crossAxisSpacing: AppSpacing.xs,
          mainAxisSpacing: AppSpacing.xs,
        ),
        itemCount: days.length,
        itemBuilder: (context, index) {
          final day = days[index];
          final dayAppointments = appointments
              .where(
                (appointment) =>
                    appointment.startAt.year == day.year &&
                    appointment.startAt.month == day.month &&
                    appointment.startAt.day == day.day &&
                    !appointment.isWaitingList,
              )
              .toList();
          final isToday =
              day.year == now.year &&
              day.month == now.month &&
              day.day == now.day;
          final inMonth = day.month == filters.anchorDate.month;

          return GestureDetector(
            onDoubleTap: () => onSlotDoublePressed(
              AppointmentSlotIntent(
                startAt: DateTime(day.year, day.month, day.day, 9),
                endAt: DateTime(day.year, day.month, day.day, 9, 30),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: isToday
                    ? FluentTheme.of(
                        context,
                      ).accentColor.lightest.withValues(alpha: 0.3)
                    : inMonth
                    ? FluentTheme.of(context).resources.subtleFillColorSecondary
                    : FluentTheme.of(context).resources.subtleFillColorTertiary,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(
                  color: FluentTheme.of(
                    context,
                  ).resources.cardStrokeColorDefault,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${day.day}',
                    style: isToday
                        ? FluentTheme.of(context).typography.bodyStrong
                        : FluentTheme.of(context).typography.caption,
                  ),
                  const SizedBox(height: 4),
                  if (dayAppointments.isEmpty)
                    Text(
                      l10n.noDataTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FluentTheme.of(context).typography.caption,
                    ),
                  for (final appointment in dayAppointments.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: GestureDetector(
                        onTap: () => onAppointmentPressed(appointment),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (_hexColor(appointment.color) ??
                                        FluentTheme.of(context).accentColor)
                                    .withValues(
                                      alpha: selectedUuid == appointment.uuid
                                          ? 0.26
                                          : 0.16,
                                    ),
                            borderRadius: BorderRadius.circular(AppRadii.xs),
                          ),
                          child: Text(
                            '${_time(appointment.startAt)} ${appointment.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FluentTheme.of(context).typography.caption,
                          ),
                        ),
                      ),
                    ),
                  if (dayAppointments.length > 3)
                    Text(
                      '+${dayAppointments.length - 3}',
                      style: FluentTheme.of(context).typography.caption,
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

class _CalendarColumn {
  const _CalendarColumn({
    required this.date,
    required this.label,
    this.doctorId,
    this.chairId,
  });

  final DateTime date;
  final String label;
  final int? doctorId;
  final int? chairId;
}

String _weekdayLabel(AppLocalizations l10n, DateTime date) {
  final names = l10n.localeName == 'ar'
      ? const [
          'الإثنين',
          'الثلاثاء',
          'الأربعاء',
          'الخميس',
          'الجمعة',
          'السبت',
          'الأحد',
        ]
      : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${names[date.weekday - 1]} ${date.month}/${date.day}';
}

String _time(DateTime date) {
  return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

Color? _hexColor(String? hex) {
  if (hex == null || hex.isEmpty) {
    return null;
  }
  final normalized = hex.replaceFirst('#', '');
  final value = int.tryParse(normalized, radix: 16);
  if (value == null) {
    return null;
  }
  return Color(0xff000000 | value);
}
