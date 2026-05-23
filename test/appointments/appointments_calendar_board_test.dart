import 'package:dental_clinic/core/localization/app_localizations.dart';
import 'package:dental_clinic/features/appointments/data/models/appointment_filters.dart';
import 'package:dental_clinic/features/appointments/data/models/appointment_model.dart';
import 'package:dental_clinic/features/appointments/presentation/widgets/appointments_calendar_board.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('calendar board renders and selects appointments', (
    tester,
  ) async {
    final appointment = _appointment();
    AppointmentModel? selected;

    await tester.pumpWidget(
      FluentApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SizedBox(
          width: 900,
          height: 620,
          child: AppointmentsCalendarBoard(
            filters: AppointmentFilters(
              viewMode: CalendarViewMode.day,
              anchorDate: DateTime(2026, 5, 15),
            ),
            appointments: [appointment],
            selectedUuid: null,
            onAppointmentPressed: (value) => selected = value,
            onSlotDoublePressed: (_) {},
            onAppointmentDropped: (_) {},
            onAppointmentResized: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Root canal prep'), findsOneWidget);

    await tester.tap(find.textContaining('Root canal prep'));
    await tester.pump();

    expect(selected?.uuid, appointment.uuid);
  });

  testWidgets('calendar board double-clicks empty slots', (tester) async {
    AppointmentSlotIntent? createdSlot;

    await tester.pumpWidget(
      FluentApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SizedBox(
          width: 900,
          height: 620,
          child: AppointmentsCalendarBoard(
            filters: AppointmentFilters(
              viewMode: CalendarViewMode.day,
              anchorDate: DateTime(2026, 5, 15),
            ),
            appointments: const [],
            selectedUuid: null,
            onAppointmentPressed: (_) {},
            onSlotDoublePressed: (value) => createdSlot = value,
            onAppointmentDropped: (_) {},
            onAppointmentResized: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    final topLeft = tester.getTopLeft(find.byType(AppointmentsCalendarBoard));
    await tester.tapAt(topLeft + const Offset(100, 198));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(topLeft + const Offset(100, 198));
    await tester.pump(const Duration(milliseconds: 400));

    expect(createdSlot?.startAt.hour, 10);
    expect(createdSlot?.startAt.minute, 0);
  });
}

AppointmentModel _appointment() {
  return AppointmentModel(
    uuid: 'appointment-1',
    doctorId: 7,
    chairId: 2,
    title: 'Root canal prep',
    appointmentType: 'treatment',
    startAt: DateTime(2026, 5, 15, 9),
    endAt: DateTime(2026, 5, 15, 9, 45),
    status: 'confirmed',
    confirmationStatus: 'confirmed',
    color: '#16a34a',
  );
}
