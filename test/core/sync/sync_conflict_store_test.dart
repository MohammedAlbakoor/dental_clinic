import 'package:dental_clinic/core/database/database.dart';
import 'package:dental_clinic/core/sync/sync_conflict.dart';
import 'package:dental_clinic/core/sync/sync_conflict_store.dart';
import 'package:dental_clinic/core/sync/sync_operation.dart';
import 'package:dental_clinic/core/sync/sync_queue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outbox;
  late SyncQueue queue;
  late SyncConflictStore store;

  setUp(() {
    sqfliteFfiInit();
    database = AppDatabase.test(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    outbox = SyncOutboxDao(database: database);
    queue = SyncQueue(database: database);
    store = SyncConflictStore(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  test('stores field-level conflicts and retries manual resolutions', () async {
    await outbox.enqueue(
      entityTable: DatabaseTables.patients,
      entityUuid: '00000000-0000-4000-8000-000000000101',
      operation: 'update',
      payload: const {
        'uuid': '00000000-0000-4000-8000-000000000101',
        'full_name': 'Local Patient',
        'phone': '+966500000101',
        'status': 'active',
      },
    );

    final operation = (await queue.dueOperations()).single;
    await store.recordConflict(
      operation: operation,
      serverVersion: 3,
      serverPayload: const {
        'uuid': '00000000-0000-4000-8000-000000000101',
        'full_name': 'Server Patient',
        'phone': '+966500000102',
        'status': 'active',
        'sync_version': 3,
      },
      basePayload: const {
        'uuid': '00000000-0000-4000-8000-000000000101',
        'full_name': 'Base Patient',
        'phone': '+966500000100',
        'status': 'active',
      },
    );
    await queue.markConflict(operation, error: 'Server version is newer.');

    final conflicts = await store.listOpen();
    expect(conflicts, hasLength(1));
    expect(
      conflicts.single.fieldDiffs.map((diff) => diff.field),
      contains('full_name'),
    );
    expect(
      conflicts.single.fieldDiffs.any((diff) => diff.trueConflict),
      isTrue,
    );

    final createdAudit = await store.auditLogs(conflicts.single.uuid);
    expect(createdAudit.single.action, 'created');

    await store.resolve(
      conflict: conflicts.single,
      strategy: SyncConflictResolutionStrategy.manualMerge,
      manualValues: const {
        'full_name': 'Merged Patient',
        'phone': '+966500000102',
      },
      note: 'Reviewed locally.',
    );

    expect(await store.listOpen(), isEmpty);

    final resolvedAudit = await store.auditLogs(conflicts.single.uuid);
    expect(resolvedAudit.first.action, 'resolved');
    expect(
      resolvedAudit.first.strategy,
      SyncConflictResolutionStrategy.manualMerge.value,
    );

    final retry = (await queue.dueOperations()).single;
    expect(retry.state, SyncOperationState.pending);
    expect(retry.version, 3);
    expect(retry.payload['full_name'], 'Merged Patient');
    expect(retry.payload['sync_version'], 3);
  });

  test('acknowledges the queued operation when server wins', () async {
    await outbox.enqueue(
      entityTable: DatabaseTables.patients,
      entityUuid: '00000000-0000-4000-8000-000000000201',
      operation: 'update',
      payload: const {'full_name': 'Local Patient'},
    );

    final operation = (await queue.dueOperations()).single;
    await store.recordConflict(
      operation: operation,
      serverVersion: 4,
      serverPayload: const {
        'uuid': '00000000-0000-4000-8000-000000000201',
        'full_name': 'Server Patient',
        'sync_version': 4,
      },
    );

    final conflict = (await store.listOpen()).single;
    await store.resolve(
      conflict: conflict,
      strategy: SyncConflictResolutionStrategy.serverWins,
    );

    final diagnostics = await queue.diagnostics();
    expect(diagnostics.acknowledged, 1);
    expect(diagnostics.conflicts, 0);
    expect(await queue.dueOperations(), isEmpty);
  });

  test(
    'records repository conflicts with diagnostics and local resolution',
    () async {
      const patientUuid = '00000000-0000-4000-8000-000000000301';
      final metadata = await database.syncMetadata(
        syncStatus: 'conflict',
        version: 1,
      );
      await database.transaction((txn) async {
        await EntityRegistryDao.ensure(
          txn,
          uuid: patientUuid,
          entityTable: DatabaseTables.patients,
        );
        await txn.insert(DatabaseTables.patients, {
          'uuid': patientUuid,
          'file_number': 'P-CONFLICT-001',
          'full_name': 'Local Patient',
          'phone': '+966500000301',
          'status': 'active',
          'payload':
              '{"uuid":"$patientUuid","full_name":"Local Patient","phone":"+966500000301","sync_version":1}',
          ...metadata,
        });
      });

      await store.recordRepositoryConflict(
        entityTable: DatabaseTables.patients,
        entityUuid: patientUuid,
        operation: 'update',
        localPayload: const {
          'uuid': patientUuid,
          'full_name': 'Local Patient',
          'phone': '+966500000301',
          'sync_version': 1,
        },
        serverPayload: const {
          'uuid': patientUuid,
          'full_name': 'Server Patient',
          'phone': '+966500000302',
          'sync_version': 5,
        },
        basePayload: const {
          'uuid': patientUuid,
          'full_name': 'Base Patient',
          'phone': '+966500000300',
          'sync_version': 1,
        },
      );

      final diagnostics = await store.diagnostics();
      final queueDiagnostics = await queue.diagnostics();
      expect(diagnostics.open, 1);
      expect(diagnostics.byEntityTable[DatabaseTables.patients], 1);
      expect(diagnostics.trueConflictFields, greaterThan(0));
      expect(queueDiagnostics.conflicts, 1);

      final conflict = (await store.listOpen()).single;
      await store.resolve(
        conflict: conflict,
        strategy: SyncConflictResolutionStrategy.serverWins,
      );

      final row = (await database.read(
        (db) => db.query(
          DatabaseTables.patients,
          where: 'uuid = ?',
          whereArgs: [patientUuid],
          limit: 1,
        ),
      )).single;
      final resolvedDiagnostics = await store.diagnostics();

      expect(row['sync_status'], 'synced');
      expect(row['version'], 5);
      expect(row['payload']?.toString(), contains('Server Patient'));
      expect(resolvedDiagnostics.open, 0);
      expect(resolvedDiagnostics.resolved, 1);
    },
  );
}
