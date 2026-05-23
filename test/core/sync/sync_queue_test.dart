import 'package:dental_clinic/core/database/database.dart';
import 'package:dental_clinic/core/sync/sync_operation.dart';
import 'package:dental_clinic/core/sync/sync_queue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase database;
  late SyncQueue queue;

  setUp(() {
    sqfliteFfiInit();
    database = AppDatabase.test(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    queue = SyncQueue(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'persists retry state with exponential backoff and dead letters',
    () async {
      await SyncOutboxDao(database: database).enqueue(
        entityTable: DatabaseTables.patients,
        entityUuid: '00000000-0000-4000-8000-000000000001',
        operation: 'create',
        payload: const {'full_name': 'Queued Patient'},
      );

      final firstAttempt = (await queue.dueOperations()).single;
      await queue.markInFlight([firstAttempt]);
      await queue.markFailed(
        firstAttempt,
        error: 'temporary failure',
        retryPolicy: const SyncRetryPolicy(
          maxAttempts: 2,
          baseDelay: Duration(seconds: 1),
        ),
      );

      var diagnostics = await queue.diagnostics();
      expect(diagnostics.failed, 1);
      expect(await queue.dueOperations(), isEmpty);

      final retry = (await queue.dueOperations(
        now: DateTime.now().add(const Duration(seconds: 2)),
      )).single;
      expect(retry.state, SyncOperationState.failed);
      expect(retry.attemptCount, 1);

      await queue.markInFlight([retry]);
      await queue.markFailed(
        retry,
        error: 'permanent failure',
        retryPolicy: const SyncRetryPolicy(
          maxAttempts: 2,
          baseDelay: Duration(seconds: 1),
        ),
      );

      diagnostics = await queue.diagnostics();
      expect(diagnostics.failed, 0);
      expect(diagnostics.deadLetter, 1);
    },
  );

  test('stores sync checkpoints and logs', () async {
    await queue.saveCheckpoint('2026-05-15T10:00:00Z');
    await queue.log(
      level: 'info',
      message: 'checkpoint saved',
      runId: 'run-1',
      context: const {'source': 'test'},
    );

    final diagnostics = await queue.diagnostics();

    expect(diagnostics.checkpoint, '2026-05-15T10:00:00Z');
    expect(diagnostics.lastLogs, hasLength(1));
    expect(diagnostics.lastLogs.single.context['source'], 'test');
  });
}
