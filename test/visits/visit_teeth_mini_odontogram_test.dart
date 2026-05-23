import 'package:dental_clinic/core/localization/app_localizations.dart';
import 'package:dental_clinic/features/visits/presentation/widgets/visit_teeth_mini_odontogram.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('mini odontogram toggles selected teeth', (tester) async {
    var selected = <String>{};

    await tester.pumpWidget(
      FluentApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Center(
          child: SizedBox(
            width: 760,
            child: StatefulBuilder(
              builder: (context, setState) {
                return VisitTeethMiniOdontogram(
                  selectedTeeth: selected,
                  onChanged: (value) => setState(() => selected = value),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('18'));
    await tester.pump();

    expect(selected, contains('18'));
    expect(find.text('1 selected'), findsOneWidget);

    await tester.tap(find.text('18'));
    await tester.pump();

    expect(selected, isNot(contains('18')));
    expect(find.text('0 selected'), findsOneWidget);
  });
}
