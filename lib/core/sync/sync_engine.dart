import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../api/api_client.dart';
import '../api/endpoints.dart';
import '../database/database.dart';
import '../network/connectivity_service.dart';
import 'sync_conflict_store.dart';
import 'sync_operation.dart';
import 'sync_queue.dart';
import 'sync_registry.dart';

class SyncRunResult {
  const SyncRunResult({
    required this.runId,
    required this.startedAt,
    required this.finishedAt,
    required this.trigger,
    required this.pushed,
    required this.acknowledged,
    required this.failed,
    required this.pulled,
    required this.applied,
    required this.skipped,
    this.error,
  });

  final String runId;
  final DateTime startedAt;
  final DateTime finishedAt;
  final String trigger;
  final int pushed;
  final int acknowledged;
  final int failed;
  final int pulled;
  final int applied;
  final int skipped;
  final String? error;

  bool get succeeded => error == null && failed == 0;
}

class SyncEngine {
  SyncEngine({
    required ApiClient apiClient,
    required ConnectivityService connectivity,
    AppDatabase? database,
    SyncQueue? queue,
    SyncConflictStore? conflictStore,
    SyncRegistry? registry,
    SyncRetryPolicy retryPolicy = const SyncRetryPolicy(),
    this.maxBatchSize = 25,
    this.maxOperationsPerRun = 100,
  }) : _apiClient = apiClient,
       _connectivity = connectivity,
       _database = database ?? AppDatabase.instance,
       _queue = queue ?? SyncQueue(database: database ?? AppDatabase.instance),
       _conflictStore =
           conflictStore ??
           SyncConflictStore(database: database ?? AppDatabase.instance),
       _registry = registry ?? SyncRegistry.core(),
       _retryPolicy = retryPolicy;

  final ApiClient _apiClient;
  final ConnectivityService _connectivity;
  final AppDatabase _database;
  final SyncQueue _queue;
  final SyncConflictStore _conflictStore;
  final SyncRegistry _registry;
  final SyncRetryPolicy _retryPolicy;
  final int maxBatchSize;
  final int maxOperationsPerRun;
  static const _uuid = Uuid();

  Future<SyncRunResult>? _activeRun;

  Future<SyncRunResult> syncNow({
    String trigger = 'manual',
    bool push = true,
    bool pull = true,
  }) {
    final active = _activeRun;
    if (active != null) {
      return active;
    }

    final run = _syncNow(trigger: trigger, push: push, pull: pull);
    _activeRun = run.whenComplete(() => _activeRun = null);
    return _activeRun!;
  }

  Future<SyncQueueDiagnostics> diagnostics() => _queue.diagnostics();

  Future<SyncRunResult> _syncNow({
    required String trigger,
    required bool push,
    required bool pull,
  }) async {
    final runId = _uuid.v4();
    final startedAt = DateTime.now();
    var pushed = 0;
    var acknowledged = 0;
    var failed = 0;
    var pulled = 0;
    var applied = 0;
    var skipped = 0;
    String? error;

    await _queue.log(
      runId: runId,
      level: 'info',
      message: 'Sync run started.',
      context: {'trigger': trigger},
    );

    try {
      final connectivity = await _connectivity.current();
      if (!connectivity.isOnline) {
        skipped += 1;
        await _queue.log(
          runId: runId,
          level: 'info',
          message: 'Sync skipped while offline.',
        );
        return _result(
          runId: runId,
          startedAt: startedAt,
          trigger: trigger,
          pushed: pushed,
          acknowledged: acknowledged,
          failed: failed,
          pulled: pulled,
          applied: applied,
          skipped: skipped,
        );
      }

      await _queue.resetStaleInFlight();

      if (push) {
        final pushResult = await _pushDueOperations(runId);
        pushed += pushResult.pushed;
        acknowledged += pushResult.acknowledged;
        failed += pushResult.failed;
        skipped += pushResult.skipped;
      }

      if (pull) {
        final pullResult = await _pullChanges(runId);
        pulled += pullResult.pulled;
        applied += pullResult.applied;
        skipped += pullResult.skipped;
      }
    } catch (exception) {
      error = exception.toString();
      await _queue.log(
        runId: runId,
        level: 'error',
        message: 'Sync run failed.',
        context: {'error': error},
      );
    }

    await _queue.log(
      runId: runId,
      level: error == null ? 'info' : 'error',
      message: 'Sync run finished.',
      context: {
        'pushed': pushed,
        'acknowledged': acknowledged,
        'failed': failed,
        'pulled': pulled,
        'applied': applied,
        'skipped': skipped,
      },
    );

    return _result(
      runId: runId,
      startedAt: startedAt,
      trigger: trigger,
      pushed: pushed,
      acknowledged: acknowledged,
      failed: failed,
      pulled: pulled,
      applied: applied,
      skipped: skipped,
      error: error,
    );
  }

  Future<_PushResult> _pushDueOperations(String runId) async {
    final due = await _queue.dueOperations(limit: maxOperationsPerRun);
    final ordered = _registry.orderOperations(due);
    var pushed = 0;
    var acknowledged = 0;
    var failed = 0;
    var skipped = 0;

    for (var offset = 0; offset < ordered.length; offset += maxBatchSize) {
      final window = ordered.skip(offset).take(maxBatchSize).toList();
      final attachmentUploads = window
          .where(_isClinicalAttachmentUpload)
          .toList();
      final batch = window
          .where(
            (operation) =>
                !_isClinicalAttachmentUpload(operation) &&
                _registry.canPush(operation.entityTable),
          )
          .toList();
      final unsupported = window
          .where(
            (operation) =>
                !_isClinicalAttachmentUpload(operation) &&
                !_registry.canPush(operation.entityTable),
          )
          .toList();
      skipped += unsupported.length;

      for (final operation in unsupported) {
        await _queue.markTerminalFailure(
          operation.uuid,
          error: 'Sync push is not supported for ${operation.entityTable}.',
        );
        await _markLocalFailed(operation);
        await _queue.log(
          runId: runId,
          level: 'warning',
          message: 'Unsupported push operation moved to failed state.',
          operationUuid: operation.uuid,
          context: {
            'entity_table': operation.entityTable,
            'entity_uuid': operation.entityUuid,
          },
        );
      }

      if (batch.isEmpty) {
        if (attachmentUploads.isEmpty) {
          continue;
        }
      }

      for (final operation in attachmentUploads) {
        await _queue.markInFlight([operation]);
        pushed += 1;
        try {
          final ack = await _pushClinicalAttachmentUpload(operation);
          if (ack.acknowledged) {
            acknowledged += 1;
            await _markLocalAcknowledged(operation, ack);
            await _queue.markAcknowledged(
              operation.uuid,
              serverVersion: ack.serverVersion,
            );
          } else if (ack.retryable) {
            failed += 1;
            final terminal = await _queue.markFailed(
              operation,
              error:
                  ack.error ?? 'Retryable clinical attachment upload failure.',
              retryPolicy: _retryPolicy,
            );
            if (terminal) {
              await _markLocalFailed(operation);
            }
          } else {
            failed += 1;
            await _queue.markTerminalFailure(
              operation.uuid,
              error: ack.error ?? 'Clinical attachment upload rejected.',
            );
            await _markLocalFailed(
              operation,
              error: ack.error ?? 'Clinical attachment upload rejected.',
            );
          }
        } catch (exception) {
          failed += 1;
          final error = exception.toString();
          final terminal = await _queue.markFailed(
            operation,
            error: error,
            retryPolicy: _retryPolicy,
          );
          if (terminal) {
            await _markLocalFailed(operation, error: error);
          }
        }
      }

      if (batch.isEmpty) {
        continue;
      }

      await _queue.markInFlight(batch);
      pushed += batch.length;

      try {
        final response = await _apiClient.post<_PushResponse>(
          ApiEndpoints.syncPush,
          data: {
            'device_id': await _database.deviceId(),
            'operations': batch
                .map((operation) => operation.toPushJson())
                .toList(),
          },
          decoder: _PushResponse.fromJson,
        );
        final acknowledgements = {
          for (final ack
              in response.data?.acknowledgements ??
                  const <SyncPushAcknowledgement>[])
            ack.operationUuid: ack,
        };
        final checkpoint = response.data?.checkpoint;
        if (checkpoint != null && checkpoint.isNotEmpty) {
          await _queue.saveCheckpoint(checkpoint);
        }

        for (final operation in batch) {
          final ack = acknowledgements[operation.uuid];
          if (ack == null) {
            failed += 1;
            await _queue.markFailed(
              operation,
              error: 'Sync push did not acknowledge operation.',
              retryPolicy: _retryPolicy,
            );
            continue;
          }

          if (ack.acknowledged) {
            acknowledged += 1;
            await _markLocalAcknowledged(operation, ack);
            await _queue.markAcknowledged(
              operation.uuid,
              serverVersion: ack.serverVersion,
            );
          } else if (ack.retryable) {
            failed += 1;
            final terminal = await _queue.markFailed(
              operation,
              error: ack.error ?? 'Retryable sync failure.',
              retryPolicy: _retryPolicy,
            );
            if (terminal) {
              await _markLocalFailed(operation);
            }
          } else {
            failed += 1;
            if (ack.conflict) {
              await _markLocalConflict(operation, ack);
              await _conflictStore.recordConflict(
                operation: operation,
                serverPayload: ack.payload ?? const <String, dynamic>{},
                serverVersion: ack.serverVersion ?? operation.version,
              );
              await _queue.markConflict(
                operation,
                error: ack.error ?? 'Server version is newer.',
              );
              await _queue.log(
                runId: runId,
                level: 'warning',
                message: 'Sync conflict recorded.',
                operationUuid: operation.uuid,
                context: {
                  'entity_table': operation.entityTable,
                  'entity_uuid': operation.entityUuid,
                  'server_version': ack.serverVersion,
                },
              );
            } else {
              await _queue.markTerminalFailure(
                operation.uuid,
                error: ack.error ?? 'Sync operation rejected by server.',
              );
              await _markLocalFailed(operation);
            }
          }
        }
      } catch (exception) {
        failed += batch.length;
        for (final operation in batch) {
          final terminal = await _queue.markFailed(
            operation,
            error: exception.toString(),
            retryPolicy: _retryPolicy,
          );
          if (terminal) {
            await _markLocalFailed(operation);
          }
        }
      }
    }

    return _PushResult(
      pushed: pushed,
      acknowledged: acknowledged,
      failed: failed,
      skipped: skipped,
    );
  }

  bool _isClinicalAttachmentUpload(SyncOperation operation) {
    return operation.entityTable == DatabaseTables.clinicalAttachments &&
        operation.operation == 'create';
  }

  Future<SyncPushAcknowledgement> _pushClinicalAttachmentUpload(
    SyncOperation operation,
  ) async {
    final payload = Map<String, dynamic>.from(operation.payload);
    final patientUuid = payload['patient_uuid']?.toString();
    final filePath = payload['local_file_path']?.toString();
    if (patientUuid == null || patientUuid.isEmpty) {
      return SyncPushAcknowledgement(
        operationUuid: operation.uuid,
        status: 'failed',
        entityTable: operation.entityTable,
        entityUuid: operation.entityUuid,
        error: 'Clinical attachment upload is missing patient_uuid.',
      );
    }
    if (filePath == null || filePath.isEmpty) {
      return SyncPushAcknowledgement(
        operationUuid: operation.uuid,
        status: 'failed',
        entityTable: operation.entityTable,
        entityUuid: operation.entityUuid,
        error: 'Clinical attachment upload is missing local_file_path.',
      );
    }

    final form = FormData.fromMap({
      for (final entry in payload.entries)
        if (!_localOnlyAttachmentPayloadKeys.contains(entry.key) &&
            entry.value != null)
          entry.key: entry.value,
      'uuid': operation.entityUuid,
      'file': await MultipartFile.fromFile(
        filePath,
        filename: payload['original_filename']?.toString(),
      ),
    });
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.clinicalAttachments(patientUuid),
      data: form,
      decoder: (json) => json is Map<String, dynamic>
          ? Map<String, dynamic>.from(json)
          : <String, dynamic>{},
    );
    final serverPayload = response.data ?? const <String, dynamic>{};

    return SyncPushAcknowledgement(
      operationUuid: operation.uuid,
      status: 'acknowledged',
      entityTable: operation.entityTable,
      entityUuid: operation.entityUuid,
      serverVersion:
          int.tryParse(serverPayload['sync_version']?.toString() ?? '') ??
          operation.version,
      payload: {
        ...serverPayload,
        'local_file_path': filePath,
        'file_upload_status': 'synced',
        'file_upload_error': null,
      },
    );
  }

  Future<_PullResult> _pullChanges(String runId) async {
    final pullTables = _registry.pullEntityTables;
    if (pullTables.isEmpty) {
      await _queue.log(
        runId: runId,
        level: 'info',
        message: 'Pull skipped because no pull handlers are registered.',
      );
      return const _PullResult(pulled: 0, applied: 0, skipped: 1);
    }

    final deviceId = await _database.deviceId();
    var checkpoint = await _queue.checkpoint();
    var pulled = 0;
    var applied = 0;
    var skipped = 0;

    while (true) {
      final response = await _apiClient.get<_PullResponse>(
        ApiEndpoints.syncPull,
        queryParameters: {
          'device_id': deviceId,
          'checkpoint': checkpoint,
          'entity_tables': pullTables.join(','),
          'limit': maxOperationsPerRun,
        },
        decoder: _PullResponse.fromJson,
      );
      final data = response.data;
      if (data == null) {
        break;
      }

      pulled += data.changes.length;
      for (final change in data.changes) {
        final registration = _registry.registrationFor(change.entityTable);
        final applier = registration?.applyPull;
        if (applier == null) {
          skipped += 1;
          await _queue.log(
            runId: runId,
            level: 'warning',
            message: 'Pull change skipped without registered applier.',
            context: {
              'entity_table': change.entityTable,
              'entity_uuid': change.entityUuid,
            },
          );
          continue;
        }
        await applier(change);
        applied += 1;
      }

      if (data.checkpoint != null && skipped == 0) {
        await _queue.saveCheckpoint(data.checkpoint!);
        checkpoint = data.checkpoint;
      }

      if (!data.hasMore || data.changes.isEmpty) {
        break;
      }
    }

    return _PullResult(pulled: pulled, applied: applied, skipped: skipped);
  }

  SyncRunResult _result({
    required String runId,
    required DateTime startedAt,
    required String trigger,
    required int pushed,
    required int acknowledged,
    required int failed,
    required int pulled,
    required int applied,
    required int skipped,
    String? error,
  }) {
    return SyncRunResult(
      runId: runId,
      startedAt: startedAt,
      finishedAt: DateTime.now(),
      trigger: trigger,
      pushed: pushed,
      acknowledged: acknowledged,
      failed: failed,
      pulled: pulled,
      applied: applied,
      skipped: skipped,
      error: error,
    );
  }

  Future<void> _markLocalAcknowledged(
    SyncOperation operation,
    SyncPushAcknowledgement ack,
  ) async {
    if (await _hasNewerActiveOperation(operation)) {
      return;
    }

    final registration = _registry.registrationFor(operation.entityTable);
    if (registration == null) {
      return;
    }

    final db = await _database.database;
    final rows = await db.query(
      registration.entityTable,
      where: 'uuid = ?',
      whereArgs: [operation.entityUuid],
      limit: 1,
    );
    if (rows.isEmpty) {
      return;
    }

    final now = DateTime.now().toIso8601String();
    final payload = Map<String, dynamic>.from(ack.payload ?? operation.payload);
    final serverVersion = ack.serverVersion ?? operation.version;
    payload['sync_version'] = serverVersion;

    await db.update(
      registration.entityTable,
      {
        'payload': jsonEncode(payload),
        'sync_status': 'synced',
        'version': serverVersion,
        'last_synced_at': now,
        'deleted_at': operation.operation == 'delete'
            ? rows.first['deleted_at']?.toString() ?? now
            : null,
        'updated_at': now,
      },
      where: 'uuid = ?',
      whereArgs: [operation.entityUuid],
    );

    if (operation.entityTable == DatabaseTables.invoices) {
      await _markInvoiceItemsAcknowledged(
        operation: operation,
        payload: payload,
        serverVersion: serverVersion,
        syncedAt: now,
      );
    }
  }

  Future<void> _markInvoiceItemsAcknowledged({
    required SyncOperation operation,
    required Map<String, dynamic> payload,
    required int serverVersion,
    required String syncedAt,
  }) async {
    final db = await _database.database;
    if (operation.operation == 'delete') {
      await db.update(
        DatabaseTables.invoiceItems,
        {
          'sync_status': 'synced',
          'deleted_at': syncedAt,
          'last_synced_at': syncedAt,
          'updated_at': syncedAt,
        },
        where: 'invoice_uuid = ?',
        whereArgs: [operation.entityUuid],
      );
      return;
    }

    final rawItems = payload['items'];
    if (rawItems is! List) {
      return;
    }

    final deviceId = await _database.deviceId();
    await db.delete(
      DatabaseTables.invoiceItems,
      where: 'invoice_uuid = ?',
      whereArgs: [operation.entityUuid],
    );

    for (var index = 0; index < rawItems.length; index += 1) {
      final rawItem = rawItems[index];
      if (rawItem is! Map<String, dynamic>) {
        continue;
      }
      final item = Map<String, dynamic>.from(rawItem);
      final rawUuid = item['uuid']?.toString();
      final itemUuid = rawUuid != null && rawUuid.isNotEmpty
          ? rawUuid
          : '${operation.entityUuid}:item:$index';
      final visitUuid = item['visit_uuid']?.toString();
      final labCaseUuid = item['clinical_lab_case_uuid']?.toString();
      await EntityRegistryDao.ensure(
        db,
        uuid: itemUuid,
        entityTable: DatabaseTables.invoiceItems,
      );
      await EntityRegistryDao.ensure(
        db,
        uuid: operation.entityUuid,
        entityTable: DatabaseTables.invoices,
      );
      if (visitUuid != null && visitUuid.isNotEmpty) {
        await EntityRegistryDao.ensure(
          db,
          uuid: visitUuid,
          entityTable: DatabaseTables.visits,
        );
      }
      if (labCaseUuid != null && labCaseUuid.isNotEmpty) {
        await EntityRegistryDao.ensure(
          db,
          uuid: labCaseUuid,
          entityTable: DatabaseTables.clinicalLabCases,
        );
      }

      await db.insert(DatabaseTables.invoiceItems, {
        'uuid': itemUuid,
        'id': int.tryParse(item['id']?.toString() ?? ''),
        'invoice_uuid': operation.entityUuid,
        'service_id': int.tryParse(item['service_id']?.toString() ?? ''),
        'treatment_plan_item_id': int.tryParse(
          item['treatment_plan_item_id']?.toString() ?? '',
        ),
        'visit_id': int.tryParse(item['visit_id']?.toString() ?? ''),
        'visit_uuid': visitUuid,
        'clinical_lab_case_id': int.tryParse(
          item['clinical_lab_case_id']?.toString() ?? '',
        ),
        'clinical_lab_case_uuid': labCaseUuid,
        'has_lab_work': _boolToInt(item['has_lab_work']),
        'tooth_number': item['tooth_number']?.toString(),
        'surface': item['surface']?.toString(),
        'description': item['description']?.toString() ?? '',
        'quantity': double.tryParse(item['quantity']?.toString() ?? '') ?? 1,
        'unit_price':
            double.tryParse(item['unit_price']?.toString() ?? '') ?? 0,
        'discount_value':
            double.tryParse(item['discount_value']?.toString() ?? '') ?? 0,
        'tax_value': double.tryParse(item['tax_value']?.toString() ?? '') ?? 0,
        'total': double.tryParse(item['total']?.toString() ?? '') ?? 0,
        'payload': jsonEncode(item),
        'sync_status': 'synced',
        'version':
            int.tryParse(item['sync_version']?.toString() ?? '') ??
            serverVersion,
        'last_synced_at': syncedAt,
        'deleted_at': null,
        'device_id': deviceId,
        'created_at': item['created_at']?.toString() ?? syncedAt,
        'updated_at': item['updated_at']?.toString() ?? syncedAt,
      });
    }
  }

  Future<void> _markLocalConflict(
    SyncOperation operation,
    SyncPushAcknowledgement ack,
  ) async {
    if (await _hasNewerActiveOperation(operation)) {
      return;
    }

    final registration = _registry.registrationFor(operation.entityTable);
    if (registration == null) {
      return;
    }

    final db = await _database.database;
    await db.update(
      registration.entityTable,
      {
        'sync_status': 'conflict',
        'conflict_payload': jsonEncode(ack.payload ?? const {}),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'uuid = ?',
      whereArgs: [operation.entityUuid],
    );
  }

  Future<void> _markLocalFailed(
    SyncOperation operation, {
    String? error,
  }) async {
    if (await _hasNewerActiveOperation(operation)) {
      return;
    }

    final registration = _registry.registrationFor(operation.entityTable);
    if (registration == null) {
      return;
    }

    final db = await _database.database;
    final updates = <String, Object?>{
      'sync_status': 'failed',
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (operation.entityTable == DatabaseTables.clinicalAttachments) {
      final rows = await db.query(
        registration.entityTable,
        columns: ['payload'],
        where: 'uuid = ?',
        whereArgs: [operation.entityUuid],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final payload =
            jsonDecode(rows.first['payload']?.toString() ?? '{}')
                as Map<String, dynamic>;
        payload['file_upload_status'] = 'failed';
        payload['file_upload_error'] = error ?? operation.lastError;
        updates['payload'] = jsonEncode(payload);
      }
    }

    await db.update(
      registration.entityTable,
      updates,
      where: 'uuid = ?',
      whereArgs: [operation.entityUuid],
    );
  }

  Future<bool> _hasNewerActiveOperation(SyncOperation operation) async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      '''
      SELECT COUNT(*) AS count
      FROM ${DatabaseTables.syncOutbox}
      WHERE entity_table = ?
        AND entity_uuid = ?
        AND uuid != ?
        AND created_at > ?
        AND sync_status IN (?, ?, ?, ?)
      ''',
      [
        operation.entityTable,
        operation.entityUuid,
        operation.uuid,
        operation.createdAt.toIso8601String(),
        SyncOperationState.pending.value,
        SyncOperationState.failed.value,
        SyncOperationState.inFlight.value,
        SyncOperationState.conflict.value,
      ],
    );
    final count = int.tryParse(rows.first['count']?.toString() ?? '') ?? 0;
    return count > 0;
  }
}

class _PushResponse {
  const _PushResponse({required this.acknowledgements, this.checkpoint});

  final List<SyncPushAcknowledgement> acknowledgements;
  final String? checkpoint;

  static _PushResponse fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      return const _PushResponse(acknowledgements: []);
    }
    final raw = json['acknowledgements'];
    return _PushResponse(
      checkpoint: json['checkpoint']?.toString(),
      acknowledgements: [
        for (final item in raw is List ? raw : const [])
          if (item is Map<String, dynamic>)
            SyncPushAcknowledgement.fromJson(item),
      ],
    );
  }
}

class _PullResponse {
  const _PullResponse({
    required this.changes,
    this.checkpoint,
    this.hasMore = false,
  });

  final List<SyncPullChange> changes;
  final String? checkpoint;
  final bool hasMore;

  static _PullResponse fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      return const _PullResponse(changes: []);
    }
    final raw = json['changes'];
    return _PullResponse(
      checkpoint: json['checkpoint']?.toString(),
      hasMore: json['has_more'] == true,
      changes: [
        for (final item in raw is List ? raw : const [])
          if (item is Map<String, dynamic>) SyncPullChange.fromJson(item),
      ],
    );
  }
}

class _PushResult {
  const _PushResult({
    required this.pushed,
    required this.acknowledged,
    required this.failed,
    required this.skipped,
  });

  final int pushed;
  final int acknowledged;
  final int failed;
  final int skipped;
}

class _PullResult {
  const _PullResult({
    required this.pulled,
    required this.applied,
    required this.skipped,
  });

  final int pulled;
  final int applied;
  final int skipped;
}

final syncRegistryProvider = Provider<SyncRegistry>((ref) {
  return SyncRegistry.core();
});

final syncQueueProvider = Provider<SyncQueue>((ref) {
  return SyncQueue();
});

final syncConflictStoreProvider = Provider<SyncConflictStore>((ref) {
  return SyncConflictStore();
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  return SyncEngine(
    apiClient: ref.watch(apiClientProvider),
    connectivity: ref.watch(connectivityServiceProvider),
    queue: ref.watch(syncQueueProvider),
    conflictStore: ref.watch(syncConflictStoreProvider),
    registry: ref.watch(syncRegistryProvider),
  );
});

const _localOnlyAttachmentPayloadKeys = {
  'local_file_path',
  'download_url',
  'file_upload_status',
  'file_upload_error',
};

int _boolToInt(Object? value) {
  if (value == true || value?.toString() == '1') {
    return 1;
  }
  if (value?.toString().toLowerCase() == 'true') {
    return 1;
  }
  return 0;
}
