import 'dart:convert';

import 'package:dental_clinic/core/database/database.dart';
import 'package:dental_clinic/core/sync/sync_operation.dart';
import 'package:dental_clinic/core/sync/sync_pull_local_applier.dart';
import 'package:dental_clinic/core/sync/sync_registry.dart';
import 'package:dental_clinic/features/accounting/data/datasources/accounting_local_data_source_io.dart';
import 'package:dental_clinic/features/accounting/data/models/finance_filters.dart';
import 'package:dental_clinic/features/accounting/data/models/finance_sync_status.dart';
import 'package:dental_clinic/features/notifications/data/datasources/notifications_local_data_source_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase database;
  late SyncPullLocalApplier applier;

  setUp(() {
    sqfliteFfiInit();
    database = AppDatabase.test(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    applier = SyncPullLocalApplier(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  test('core registry enables durable pull handlers', () {
    final registry = SyncRegistry.core(pullApplier: applier);

    expect(
      registry.pullEntityTables,
      containsAll([
        DatabaseTables.enterpriseSettings,
        DatabaseTables.patients,
        DatabaseTables.patientTags,
        DatabaseTables.appointments,
        DatabaseTables.visits,
        DatabaseTables.dentalChartItems,
        DatabaseTables.dentalChartItemSurfaces,
        DatabaseTables.toothEvents,
        DatabaseTables.clinicalAttachments,
        DatabaseTables.clinicalLabCases,
        DatabaseTables.clinicalPrescriptions,
        DatabaseTables.clinicalPrescriptionItems,
        DatabaseTables.clinicalNotes,
        DatabaseTables.treatmentPlans,
        DatabaseTables.treatmentPlanStages,
        DatabaseTables.treatmentPlanItems,
        DatabaseTables.invoices,
        DatabaseTables.invoiceItems,
        DatabaseTables.payments,
        DatabaseTables.notifications,
        DatabaseTables.employeeLeaves,
      ]),
    );
  });

  test('applies remote patient upserts and soft deletes', () async {
    final changedAt = DateTime.utc(2026, 5, 16, 8);
    await applier.apply(
      SyncPullChange(
        entityTable: DatabaseTables.patients,
        entityUuid: '00000000-0000-4000-8000-000000000101',
        operation: 'upsert',
        version: 2,
        changedAt: changedAt,
        payload: const {
          'uuid': '00000000-0000-4000-8000-000000000101',
          'file_number': 'P-101',
          'full_name': 'Remote Patient',
          'phone': '+966500000101',
          'status': 'active',
          'created_at': '2026-05-16T07:00:00Z',
          'updated_at': '2026-05-16T08:00:00Z',
        },
      ),
    );

    var rows = await database.read(
      (db) => db.query(
        DatabaseTables.patients,
        where: 'uuid = ?',
        whereArgs: ['00000000-0000-4000-8000-000000000101'],
      ),
    );
    expect(rows.single['full_name'], 'Remote Patient');
    expect(rows.single['sync_status'], 'synced');
    expect(rows.single['version'], 2);

    await applier.apply(
      SyncPullChange(
        entityTable: DatabaseTables.patients,
        entityUuid: '00000000-0000-4000-8000-000000000101',
        operation: 'delete',
        version: 3,
        changedAt: DateTime.utc(2026, 5, 16, 9),
        deletedAt: DateTime.utc(2026, 5, 16, 9),
        payload: const {'uuid': '00000000-0000-4000-8000-000000000101'},
      ),
    );

    rows = await database.read(
      (db) => db.query(
        DatabaseTables.patients,
        where: 'uuid = ?',
        whereArgs: ['00000000-0000-4000-8000-000000000101'],
      ),
    );
    expect(rows.single['deleted_at'], isNotNull);
    expect(rows.single['version'], 3);
  });

  test('does not overwrite pending local records during pull', () async {
    final uuid = '00000000-0000-4000-8000-000000000102';
    await applier.apply(
      SyncPullChange(
        entityTable: DatabaseTables.patients,
        entityUuid: uuid,
        operation: 'upsert',
        version: 1,
        changedAt: DateTime.utc(2026, 5, 16, 8),
        payload: const {
          'uuid': '00000000-0000-4000-8000-000000000102',
          'file_number': 'P-102',
          'full_name': 'Original Server Patient',
          'phone': '+966500000102',
          'status': 'active',
        },
      ),
    );

    await database.transaction((txn) async {
      await txn.update(
        DatabaseTables.patients,
        {
          'full_name': 'Pending Local Patient',
          'sync_status': 'pendingUpdate',
          'version': 2,
        },
        where: 'uuid = ?',
        whereArgs: [uuid],
      );
    });

    await applier.apply(
      SyncPullChange(
        entityTable: DatabaseTables.patients,
        entityUuid: uuid,
        operation: 'upsert',
        version: 3,
        changedAt: DateTime.utc(2026, 5, 16, 10),
        payload: const {
          'uuid': '00000000-0000-4000-8000-000000000102',
          'file_number': 'P-102',
          'full_name': 'New Server Patient',
          'phone': '+966500000102',
          'status': 'active',
        },
      ),
    );

    final rows = await database.read(
      (db) => db.query(
        DatabaseTables.patients,
        where: 'uuid = ?',
        whereArgs: [uuid],
      ),
    );
    expect(rows.single['full_name'], 'Pending Local Patient');
    expect(rows.single['sync_status'], 'pendingUpdate');
    expect(rows.single['version'], 2);
  });

  test(
    'applies finance pulls with visit links and pending protection',
    () async {
      await applier.apply(
        SyncPullChange(
          entityTable: DatabaseTables.invoices,
          entityUuid: '00000000-0000-4000-8000-000000000201',
          operation: 'upsert',
          version: 4,
          changedAt: DateTime.utc(2026, 5, 16, 8),
          payload: const {
            'uuid': '00000000-0000-4000-8000-000000000201',
            'patient_uuid': '00000000-0000-4000-8000-000000000210',
            'patient_name': 'Finance Patient',
            'visit_uuid': '00000000-0000-4000-8000-000000000220',
            'doctor_id': 5,
            'invoice_number': 'INV-SYNC-001',
            'invoice_date': '2026-05-16T08:00:00Z',
            'subtotal': 250,
            'total': 250,
            'paid_amount': 100,
            'remaining_amount': 150,
            'status': 'partially_paid',
            'items': [],
            'payments': [],
          },
        ),
      );
      await applier.apply(
        SyncPullChange(
          entityTable: DatabaseTables.invoiceItems,
          entityUuid: '00000000-0000-4000-8000-000000000202',
          operation: 'upsert',
          version: 1,
          changedAt: DateTime.utc(2026, 5, 16, 8),
          payload: const {
            'uuid': '00000000-0000-4000-8000-000000000202',
            'invoice_uuid': '00000000-0000-4000-8000-000000000201',
            'visit_uuid': '00000000-0000-4000-8000-000000000220',
            'description': 'Crown',
            'quantity': 1,
            'unit_price': 250,
            'total': 250,
          },
        ),
      );
      await applier.apply(
        SyncPullChange(
          entityTable: DatabaseTables.payments,
          entityUuid: '00000000-0000-4000-8000-000000000203',
          operation: 'upsert',
          version: 2,
          changedAt: DateTime.utc(2026, 5, 16, 9),
          payload: const {
            'uuid': '00000000-0000-4000-8000-000000000203',
            'patient_uuid': '00000000-0000-4000-8000-000000000210',
            'invoice_uuid': '00000000-0000-4000-8000-000000000201',
            'amount': 100,
            'payment_method': 'cash',
            'payment_date': '2026-05-16T09:00:00Z',
            'reference_number': 'RCT-SYNC-001',
          },
        ),
      );

      final local = AccountingLocalDataSource(database: database);
      final invoices = await local.invoices(
        FinanceFilters(
          visitUuid: '00000000-0000-4000-8000-000000000220',
          includeDateRange: false,
        ),
      );
      final payments = await local.payments(
        FinanceFilters(
          visitUuid: '00000000-0000-4000-8000-000000000220',
          includeDateRange: false,
        ),
      );

      expect(invoices.single.visitUuid, '00000000-0000-4000-8000-000000000220');
      expect(invoices.single.items.single.visitUuid, invoices.single.visitUuid);
      expect(payments.single.invoiceUuid, invoices.single.uuid);

      await database.transaction((txn) async {
        await txn.update(
          DatabaseTables.invoices,
          {'notes': 'local edit', 'sync_status': 'pendingUpdate'},
          where: 'uuid = ?',
          whereArgs: ['00000000-0000-4000-8000-000000000201'],
        );
      });
      await applier.apply(
        SyncPullChange(
          entityTable: DatabaseTables.invoices,
          entityUuid: '00000000-0000-4000-8000-000000000201',
          operation: 'upsert',
          version: 5,
          changedAt: DateTime.utc(2026, 5, 16, 10),
          payload: const {
            'uuid': '00000000-0000-4000-8000-000000000201',
            'patient_uuid': '00000000-0000-4000-8000-000000000210',
            'visit_uuid': '00000000-0000-4000-8000-000000000220',
            'invoice_number': 'INV-SYNC-001',
            'invoice_date': '2026-05-16T10:00:00Z',
            'total': 300,
            'remaining_amount': 200,
            'status': 'partially_paid',
          },
        ),
      );
      final protected = await local.invoice(
        '00000000-0000-4000-8000-000000000201',
      );
      expect(protected?.syncStatus, FinanceSyncStatus.pendingUpdate);
      expect(protected?.total, 250);
    },
  );

  test('applies employee leave pulls with pending protection', () async {
    const uuid = '00000000-0000-4000-8000-000000000401';
    await applier.apply(
      SyncPullChange(
        entityTable: DatabaseTables.employeeLeaves,
        entityUuid: uuid,
        operation: 'upsert',
        version: 1,
        changedAt: DateTime.utc(2026, 5, 18, 8),
        payload: const {
          'uuid': uuid,
          'employee_uuid': '00000000-0000-4000-8000-000000000402',
          'employee_name': 'Leave Employee',
          'start_date': '2026-06-01',
          'end_date': '2026-06-03',
          'type': 'annual',
          'status': 'pending',
          'notes': 'Family leave',
        },
      ),
    );

    var rows = await database.read(
      (db) => db.query(
        DatabaseTables.employeeLeaves,
        where: 'uuid = ?',
        whereArgs: [uuid],
      ),
    );
    expect(rows.single['employee_name'], 'Leave Employee');
    expect(rows.single['status'], 'pending');
    expect(rows.single['sync_status'], 'synced');

    await database.transaction((txn) async {
      await txn.update(
        DatabaseTables.employeeLeaves,
        {'status': 'approved', 'sync_status': 'pendingUpdate'},
        where: 'uuid = ?',
        whereArgs: [uuid],
      );
    });

    await applier.apply(
      SyncPullChange(
        entityTable: DatabaseTables.employeeLeaves,
        entityUuid: uuid,
        operation: 'upsert',
        version: 2,
        changedAt: DateTime.utc(2026, 5, 18, 9),
        payload: const {
          'uuid': uuid,
          'employee_uuid': '00000000-0000-4000-8000-000000000402',
          'employee_name': 'Leave Employee',
          'start_date': '2026-06-01',
          'end_date': '2026-06-03',
          'type': 'annual',
          'status': 'rejected',
        },
      ),
    );

    rows = await database.read(
      (db) => db.query(
        DatabaseTables.employeeLeaves,
        where: 'uuid = ?',
        whereArgs: [uuid],
      ),
    );
    expect(rows.single['status'], 'approved');
    expect(rows.single['sync_status'], 'pendingUpdate');
    expect(rows.single['version'], 1);
  });

  test(
    'applies notification pulls to durable cache and unread stats',
    () async {
      await applier.apply(
        SyncPullChange(
          entityTable: DatabaseTables.notifications,
          entityUuid: '00000000-0000-4000-8000-000000000301',
          operation: 'upsert',
          version: 7,
          changedAt: DateTime.utc(2026, 5, 16, 8),
          payload: const {
            'uuid': '00000000-0000-4000-8000-000000000301',
            'type': 'system.notice',
            'category': 'system',
            'priority': 'normal',
            'status': 'delivered',
            'channel': 'in_app',
            'title': 'Remote notification',
            'body': 'Pulled from backend sync.',
            'delivered_at': '2026-05-16T08:00:00Z',
            'push_ready': true,
            'sync_version': 7,
            'created_at': '2026-05-16T08:00:00Z',
            'updated_at': '2026-05-16T08:00:00Z',
          },
        ),
      );

      final local = NotificationsLocalDataSource(database: database);
      final unread = await local.notifications(status: 'unread');
      final stats = await local.stats();
      final rows = await database.read(
        (db) => db.query(
          DatabaseTables.notifications,
          where: 'uuid = ?',
          whereArgs: ['00000000-0000-4000-8000-000000000301'],
        ),
      );

      expect(unread.single.title, 'Remote notification');
      expect(unread.single.body, 'Pulled from backend sync.');
      expect(unread.single.syncVersion, 7);
      expect(stats.unread, 1);
      expect(stats.byCategory['system'], 1);
      expect(stats.pushReady, 1);
      expect(rows.single['version'], 7);
      expect(rows.single['sync_status'], 'synced');
    },
  );

  test(
    'notification pulls preserve pending conflict and failed local rows',
    () async {
      for (final status in ['pendingUpdate', 'conflict', 'failed']) {
        final uuid = '00000000-0000-4000-8000-0000000003$status';
        await applier.apply(
          SyncPullChange(
            entityTable: DatabaseTables.notifications,
            entityUuid: uuid,
            operation: 'upsert',
            version: 1,
            changedAt: DateTime.utc(2026, 5, 16, 8),
            payload: {
              'uuid': uuid,
              'type': 'system.notice',
              'category': 'system',
              'priority': 'normal',
              'status': 'delivered',
              'channel': 'in_app',
              'title': 'Original server title',
              'sync_version': 1,
            },
          ),
        );
        final localPayload = {
          'uuid': uuid,
          'type': 'system.notice',
          'category': 'system',
          'priority': 'normal',
          'status': 'delivered',
          'channel': 'in_app',
          'title': 'Protected $status',
          'sync_status': status,
          'sync_version': 2,
        };
        await database.transaction((txn) async {
          await txn.update(
            DatabaseTables.notifications,
            {
              'title': 'Protected $status',
              'payload': jsonEncode(localPayload),
              'sync_status': status,
              'version': 2,
            },
            where: 'uuid = ?',
            whereArgs: [uuid],
          );
        });

        await applier.apply(
          SyncPullChange(
            entityTable: DatabaseTables.notifications,
            entityUuid: uuid,
            operation: 'upsert',
            version: 3,
            changedAt: DateTime.utc(2026, 5, 16, 9),
            payload: {
              'uuid': uuid,
              'type': 'system.notice',
              'category': 'system',
              'priority': 'normal',
              'status': 'delivered',
              'channel': 'in_app',
              'title': 'New server title',
              'sync_version': 3,
            },
          ),
        );
      }

      final rows = await database.read(
        (db) => db.query(DatabaseTables.notifications, orderBy: 'uuid ASC'),
      );

      expect(rows, hasLength(3));
      for (final row in rows) {
        final payload =
            jsonDecode(row['payload']?.toString() ?? '{}')
                as Map<String, dynamic>;
        expect(payload['title']?.toString(), startsWith('Protected '));
        expect(row['sync_status'], payload['sync_status']);
        expect(row['version'], 2);
      }
    },
  );

  test('notification pull soft deletes synced local rows', () async {
    const uuid = '00000000-0000-4000-8000-000000000302';
    await applier.apply(
      SyncPullChange(
        entityTable: DatabaseTables.notifications,
        entityUuid: uuid,
        operation: 'upsert',
        version: 1,
        changedAt: DateTime.utc(2026, 5, 16, 8),
        payload: const {
          'uuid': uuid,
          'type': 'system.notice',
          'category': 'system',
          'priority': 'normal',
          'status': 'delivered',
          'channel': 'in_app',
          'title': 'Delete me',
          'sync_version': 1,
        },
      ),
    );

    await applier.apply(
      SyncPullChange(
        entityTable: DatabaseTables.notifications,
        entityUuid: uuid,
        operation: 'delete',
        version: 2,
        changedAt: DateTime.utc(2026, 5, 16, 9),
        deletedAt: DateTime.utc(2026, 5, 16, 9),
        payload: const {'uuid': uuid},
      ),
    );

    final local = NotificationsLocalDataSource(database: database);
    final visible = await local.notifications(status: 'all');
    final rows = await database.read(
      (db) => db.query(
        DatabaseTables.notifications,
        where: 'uuid = ?',
        whereArgs: [uuid],
      ),
    );

    expect(visible, isEmpty);
    expect(rows.single['deleted_at'], isNotNull);
    expect(rows.single['version'], 2);
  });
}
