import 'package:dental_clinic/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('renders the unauthenticated login flow', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: DentalClinicApp()));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to the clinic'), findsOneWidget);
    expect(find.text('Email or phone'), findsOneWidget);
  });
}
