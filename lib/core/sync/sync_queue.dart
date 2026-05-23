import 'dart:convert';
import 'dart:math' as math;

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../database/database.dart';
import 'sync_operation.dart';

class SyncRetryPolicy {
  const SyncRetryPolicy({
    this.maxAttempts = 5,
    this.baseDelay = const Duration(seconds: 10),
    this.maxDelay = const Duration(minutes: 30),
    this.multiplier = 2,
  });

  final int maxAttempts;
  final Duration baseDelay;
  final Duration maxDelay;
  final double multiplier;

  bool shouldRetry(int attemptCount) => attemptCount < maxAttempts;

  Duration delayForAttempt(int attemptCount) {
    final exponent = math.max(attemptCount - 1, 0);
    final seconds =
        baseDelay.inSeconds * math.pow(multiplier, exponent).toDouble();
    return Duration(seconds: math.min(seconds.round(), maxDelay.inSeconds));
  }
}

class SyncQueueDiagnostics {
  const SyncQueueDiagnostics({
    required this.pending,
    required this.inFlight,
    required this.failed,
    required this.deadLetter,
    required this.conflicts,
    required this.acknowledged,
    required this.lastLogs,
    this.checkpoint,
  });

  final int pending;
  final int inFlight;
  final int failed;
  final int deadLetter;
  final int conflicts;
  final int acknowledged;
  final String? checkpoint;
  final List<SyncLogEntry> lastLogs;

  int get queued => pending + failed;
  bool get hasFailures => failed > 0 || deadLetter > 0 || conflicts > 0;
}

class SyncLogEntry {
  const SyncLogEntry({
    required this.level,
    required this.message,
    required this.createdAt,
    this.runId,
    this.operationUuid,
    this.context = const {},
  });

  final String? runId;
  final String level;
  final String message;
  final String? operationUuid;
  final Map<String, dynamic> context;
  final DateTime createdAt;

  factory SyncLogEntry.fromRow(Map<String, Object?> row) {
    return SyncLogEntry(
      runId: row['run_id']?.toString(),
      level: row['level']?.toString() ?? 'info',
      message: row['message']?.toString() ?? '',
      operationUuid: row['operation_uuid']?.toString(),
      context:
          jsonDecode(row['context']?.toString() ?? '{}')
              as Map<String, dynamic>,
      createdAt:
          DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class SyncQueue {
  SyncQueue({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<List<SyncOperation>> dueOperations({
    int limit = 50,
    DateTime? now,
  }) async {
    final db = await _database.database;
    final threshold = (now ?? DateTime.now()).toIso8601String();
    final rows = await db.query(
      DatabaseTables.syncOutbox,
      where: '''
        sync_status IN (?, ?)
        AND (next_retry_at IS NULL OR next_retry_at <= ?)
      ''',
      whereArgs: [
        SyncOperationState.pending.value,
        SyncOperationState.failed.value,
        threshold,
      ],
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows.map(SyncOperation.fromRow).toList();
  }

  Future<void> markInFlight(List<SyncOperation> operations) async {
    if (operations.isEmpty) {
      return;
    }

    final now = DateTime.now().toIso8601String();
    await _database.transaction((txn) async {
      final batch = txn.batch();
      for (final operation in operations) {
        batch.update(
          DatabaseTables.syncOutbox,
          {
            'sync_status': SyncOperationState.inFlight.value,
            'attempt_count': operation.attemptCount + 1,
            'last_attempt_at': now,
            'locked_at': now,
            'updated_at': now,
          },
          where: 'uuid = ?',
          whereArgs: [operation.uuid],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> markAcknowledged(
    String operationUuid, {
    int? serverVersion,
  }) async {
    final now = DateTime.now().toIso8601String();
    final db = await _database.database;
    await db.update(
      DatabaseTables.syncOutbox,
      {
        'sync_status': SyncOperationState.acknowledged.value,
        'acknowledged_at': now,
        'locked_at': null,
        'last_error': null,
        'server_version': serverVersion,
        'updated_at': now,
      },
      where: 'uuid = ?',
      whereArgs: [operationUuid],
    );
  }

  Future<void> markConflict(
    SyncOperation operation, {
    required String error,
  }) async {
    final now = DateTime.now().toIso8601String();
    final db = await _database.database;
    await db.update(
      DatabaseTables.syncOutbox,
      {
        'sync_status': SyncOperationState.conflict.value,
        'next_retry_at': null,
        'locked_at': null,
        'last_error': error,
        'updated_at': now,
      },
      where: 'uuid = ?',
      whereArgs: [operation.uuid],
    );
  }

  Future<bool> markFailed(
    SyncOperation operation, {
    required String error,
    required SyncRetryPolicy retryPolicy,
  }) async {
    final attemptCount = operation.attemptCount + 1;
    final now = DateTime.now();
    final terminal = !retryPolicy.shouldRetry(attemptCount);
    final db = await _database.database;
    await db.update(
      DatabaseTables.syncOutbox,
      {
        'sync_status': terminal
            ? SyncOperationState.deadLetter.value
            : SyncOperationState.failed.value,
        'next_retry_at': terminal
            ? null
            : now
                  .add(retryPolicy.delayForAttempt(attemptCount))
                  .toIso8601String(),
        'locked_at': null,
        'last_error': error,
        'updated_at': now.toIso8601String(),
      },
      where: 'uuid = ?',
      whereArgs: [operation.uuid],
    );

    return terminal;
  }

  Future<void> markTerminalFailure(
    String operationUuid, {
    required String error,
  }) async {
    final now = DateTime.now().toIso8601String();
    final db = await _database.database;
    await db.update(
      DatabaseTables.syncOutbox,
      {
        'sync_status': SyncOperationState.deadLetter.value,
        'next_retry_at': null,
        'locked_at': null,
        'last_error': error,
        'updated_at': now,
      },
      where: 'uuid = ?',
      whereArgs: [operationUuid],
    );
  }

  Future<int> resetStaleInFlight({
    Duration staleAfter = const Duration(minutes: 5),
  }) async {
    final db = await _database.database;
    return db.update(
      DatabaseTables.syncOutbox,
      {
        'sync_status': SyncOperationState.failed.value,
        'locked_at': null,
        'next_retry_at': DateTime.now().toIso8601String(),
        'last_error': 'Sync attempt was interrupted.',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'sync_status = ? AND locked_at <= ?',
      whereArgs: [
        SyncOperationState.inFlight.value,
        DateTime.now().subtract(staleAfter).toIso8601String(),
      ],
    );
  }

  Future<String?> checkpoint({String scope = 'default'}) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.syncCheckpoints,
      where: 'scope = ?',
      whereArgs: [scope],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['checkpoint']?.toString();
  }

  Future<void> saveCheckpoint(
    String checkpoint, {
    String scope = 'default',
  }) async {
    final db = await _database.database;
    await db.insert(DatabaseTables.syncCheckpoints, {
      'scope': scope,
      'checkpoint': checkpoint,
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> log({
    required String level,
    required String message,
    String? runId,
    String? operationUuid,
    Map<String, Object?> context = const {},
  }) async {
    final db = await _database.database;
    await db.insert(DatabaseTables.syncLogs, {
      'run_id': runId,
      'level': level,
      'message': message,
      'operation_uuid': operationUuid,
      'context': jsonEncode(context),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<SyncQueueDiagnostics> diagnostics() async {
    final db = await _database.database;
    final counts = await db.rawQuery('''
      SELECT sync_status, COUNT(*) AS count
      FROM ${DatabaseTables.syncOutbox}
      GROUP BY sync_status
    ''');
    final byStatus = {
      for (final row in counts)
        row['sync_status']?.toString() ?? '':
            int.tryParse(row['count']?.toString() ?? '') ?? 0,
    };
    final logs = await db.query(
      DatabaseTables.syncLogs,
      orderBy: 'created_at DESC',
      limit: 50,
    );

    return SyncQueueDiagnostics(
      pending: byStatus[SyncOperationState.pending.value] ?? 0,
      inFlight: byStatus[SyncOperationState.inFlight.value] ?? 0,
      failed: byStatus[SyncOperationState.failed.value] ?? 0,
      deadLetter: byStatus[SyncOperationState.deadLetter.value] ?? 0,
      conflicts: byStatus[SyncOperationState.conflict.value] ?? 0,
      acknowledged: byStatus[SyncOperationState.acknowledged.value] ?? 0,
      checkpoint: await checkpoint(),
      lastLogs: logs.map(SyncLogEntry.fromRow).toList(),
    );
  }
}
