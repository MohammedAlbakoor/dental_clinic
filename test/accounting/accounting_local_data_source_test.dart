import 'package:dental_clinic/core/database/database.dart';
import 'package:dental_clinic/features/accounting/data/datasources/accounting_local_data_source_io.dart';
import 'package:dental_clinic/features/accounting/data/models/finance_filters.dart';
import 'package:dental_clinic/features/accounting/data/models/finance_sync_status.dart';
import 'package:dental_clinic/features/accounting/data/models/invoice_item_model.dart';
import 'package:dental_clinic/features/accounting/data/models/invoice_model.dart';
import 'package:dental_clinic/features/accounting/data/models/payment_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase database;
  late AccountingLocalDataSource local;

  setUp(() {
    sqfliteFfiInit();
    database = AppDatabase.test(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    local = AccountingLocalDataSource(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  test('persists invoices, items, payments, and visit links durably', () async {
    final invoice = _invoice(
      uuid: 'invoice-1',
      visitUuid: 'visit-1',
      items: const [
        InvoiceItemModel(
          id: 10,
          visitUuid: 'visit-1',
          description: 'Composite filling',
          quantity: 1,
          unitPrice: 150,
        ),
      ],
    );
    final payment = _payment(
      uuid: 'payment-1',
      invoiceUuid: invoice.uuid,
      amount: 50,
    );

    await local.upsertInvoice(invoice);
    await local.upsertPayment(payment);

    final reloaded = AccountingLocalDataSource(database: database);
    final byVisit = await reloaded.invoices(
      FinanceFilters(visitUuid: 'visit-1', includeDateRange: false),
    );
    final visitPayments = await reloaded.payments(
      FinanceFilters(visitUuid: 'visit-1', includeDateRange: false),
    );
    final detail = await reloaded.invoice(invoice.uuid);

    expect(byVisit.single.uuid, invoice.uuid);
    expect(byVisit.single.visitUuid, 'visit-1');
    expect(detail?.items.single.visitUuid, 'visit-1');
    expect(visitPayments.single.uuid, payment.uuid);
  });

  test(
    'remote invoice upserts do not overwrite pending local changes',
    () async {
      final pending = _invoice(uuid: 'invoice-2', notes: 'local draft');
      await local.createPendingInvoice(pending);

      await local.upsertInvoice(
        _invoice(uuid: 'invoice-2', notes: 'server version', syncVersion: 5),
      );

      final saved = await local.invoice('invoice-2');
      expect(saved?.notes, 'local draft');
      expect(saved?.syncStatus, FinanceSyncStatus.pendingCreate);
    },
  );

  test(
    'pending payment updates cached invoice totals and remains local',
    () async {
      final invoice = _invoice(uuid: 'invoice-3', total: 200);
      await local.upsertInvoice(invoice);

      final payment = await local.createPendingPayment(
        _payment(uuid: 'payment-3', invoiceUuid: invoice.uuid, amount: 125),
      );

      final savedInvoice = await local.invoice(invoice.uuid);
      final savedPayments = await local.payments(
        FinanceFilters(visitUuid: invoice.visitUuid, includeDateRange: false),
      );

      expect(payment.syncStatus, FinanceSyncStatus.pendingCreate);
      expect(savedInvoice?.paidAmount, 125);
      expect(savedInvoice?.remainingAmount, 75);
      expect(savedInvoice?.status, 'partially_paid');
      expect(savedPayments.single.syncStatus, FinanceSyncStatus.pendingCreate);
    },
  );

  test(
    'pending payment update and delete enqueue durable sync operations',
    () async {
      final invoice = _invoice(uuid: 'invoice-4', total: 200);
      await local.upsertInvoice(invoice);

      final payment = await local.createPendingPayment(
        _payment(uuid: 'payment-4', invoiceUuid: invoice.uuid, amount: 75),
      );
      final updated = await local.updatePendingPayment(
        payment.copyWith(amount: 125),
      );
      await local.deletePendingPayment(updated);

      final savedInvoice = await local.invoice(invoice.uuid);
      final outbox = await SyncOutboxDao(database: database).pending();

      expect(savedInvoice?.paidAmount, 0);
      expect(savedInvoice?.remainingAmount, 200);
      expect(outbox.map((operation) => operation.operation), [
        'create',
        'update',
        'delete',
      ]);
      expect(
        outbox.every(
          (operation) => operation.entityTable == DatabaseTables.payments,
        ),
        isTrue,
      );
    },
  );
}

InvoiceModel _invoice({
  required String uuid,
  String visitUuid = 'visit-1',
  String? notes,
  double total = 150,
  int syncVersion = 1,
  List<InvoiceItemModel> items = const [],
}) {
  return InvoiceModel(
    uuid: uuid,
    patientUuid: 'patient-1',
    patientName: 'Patient One',
    visitUuid: visitUuid,
    doctorId: 7,
    invoiceNumber: 'INV-$uuid',
    invoiceDate: DateTime.utc(2026, 5, 16),
    subtotal: total,
    total: total,
    remainingAmount: total,
    status: 'unpaid',
    notes: notes,
    items: items,
    syncVersion: syncVersion,
    createdAt: DateTime.utc(2026, 5, 16),
    updatedAt: DateTime.utc(2026, 5, 16),
  );
}

PaymentModel _payment({
  required String uuid,
  required String invoiceUuid,
  required double amount,
}) {
  return PaymentModel(
    uuid: uuid,
    patientUuid: 'patient-1',
    patientName: 'Patient One',
    invoiceUuid: invoiceUuid,
    amount: amount,
    paymentMethod: 'cash',
    paymentDate: DateTime.utc(2026, 5, 16),
    referenceNumber: 'RCT-$uuid',
    createdAt: DateTime.utc(2026, 5, 16),
    updatedAt: DateTime.utc(2026, 5, 16),
  );
}
