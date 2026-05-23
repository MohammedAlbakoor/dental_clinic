import 'package:dental_clinic/core/localization/app_localizations.dart';
import 'package:dental_clinic/features/accounting/data/models/invoice_item_model.dart';
import 'package:dental_clinic/features/accounting/data/models/invoice_model.dart';
import 'package:dental_clinic/features/accounting/presentation/widgets/create_invoice_dialog.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('create invoice dialog displays calculated item totals', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: FluentApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CreateInvoiceDialog(
            initialInvoice: InvoiceModel(
              uuid: '',
              patientUuid: 'patient-1',
              invoiceDate: DateTime(2026, 5, 14),
              status: 'unpaid',
              items: const [
                InvoiceItemModel(
                  description: 'Exam',
                  quantity: 1,
                  unitPrice: 100,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Total: 100.00'), findsWidgets);
  });

  testWidgets('create invoice dialog does not expose manual paid statuses', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: FluentApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CreateInvoiceDialog(
            initialInvoice: InvoiceModel(
              uuid: '',
              patientUuid: 'patient-1',
              invoiceDate: DateTime(2026, 5, 14),
              status: 'unpaid',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Paid'), findsNothing);
    expect(find.text('Partially paid'), findsNothing);
  });

  test('invoice payload does not allow client-forced payment status', () {
    final payload = InvoiceModel(
      uuid: 'invoice-1',
      patientUuid: 'patient-1',
      invoiceDate: DateTime(2026, 5, 14),
      status: 'paid',
    ).toPayload();

    expect(payload.containsKey('status'), isFalse);
  });
}
