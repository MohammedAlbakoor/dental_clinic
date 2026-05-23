import 'dart:ui';

import 'package:dental_clinic/features/dental_chart/data/models/dental_chart_item_model.dart';
import 'package:dental_clinic/features/dental_chart/presentation/widgets/odontogram_chart.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('odontogram hit-tests drawn permanent teeth', (tester) async {
    String? pressedTooth;

    await tester.pumpWidget(
      FluentApp(
        home: Center(
          child: SizedBox(
            width: 900,
            height: 500,
            child: OdontogramChart(
              items: const [],
              selectedTeeth: const {},
              dentitionType: 'permanent',
              onToothPressed: (tooth) => pressedTooth = tooth,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final chartTopLeft = tester.getTopLeft(find.byType(OdontogramChart));

    await tester.tapAt(chartTopLeft + const Offset(441, 135));
    await tester.pump();

    expect(pressedTooth, '18');
  });

  testWidgets('odontogram shows hover details for tooth conditions', (
    tester,
  ) async {
    final item = DentalChartItemModel(
      uuid: 'chart-item-1',
      patientUuid: 'patient-1',
      toothNumber: '18',
      dentitionType: 'permanent',
      conditionCode: 'caries',
      conditionLabel: 'Caries',
      status: 'current',
      severity: 'high',
      color: '#ef4444',
      surface: 'occlusal',
      updatedAt: DateTime(2026, 5, 14),
    );

    await tester.pumpWidget(
      FluentApp(
        home: Center(
          child: SizedBox(
            width: 900,
            height: 500,
            child: OdontogramChart(
              items: [item],
              selectedTeeth: const {'18'},
              dentitionType: 'permanent',
              onToothPressed: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final chartTopLeft = tester.getTopLeft(find.byType(OdontogramChart));
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: chartTopLeft + const Offset(441, 135));
    await gesture.moveTo(chartTopLeft + const Offset(441, 135));
    await tester.pump();

    expect(find.text('18 - Third molar'), findsOneWidget);
    expect(find.text('Caries'), findsOneWidget);

    await gesture.removePointer();
  });
}
