import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/database.dart';
import '../models/dental_chart_clinical_models.dart';
import '../models/dental_chart_item_model.dart';
import '../models/dental_condition_model.dart';
import '../models/tooth_event_model.dart';

class DentalChartLocalDataSource {
  DentalChartLocalDataSource({AppDatabase? database, SyncOutboxDao? outbox})
    : _database = database ?? AppDatabase.instance,
      _outbox =
          outbox ?? SyncOutboxDao(database: database ?? AppDatabase.instance);

  final AppDatabase _database;
  final SyncOutboxDao _outbox;
  static const _uuid = Uuid();

  Future<List<DentalChartItemModel>> items(
    String patientUuid, {
    required String dentitionType,
    String? status,
    String? toothNumber,
    String? surface,
    String? conditionCode,
    String? severity,
    int? doctorId,
    bool hasAttachments = false,
    bool hasLabCases = false,
    bool hasPrescriptions = false,
    bool hasNotes = false,
    bool showHistory = false,
  }) async {
    final db = await _database.database;
    final where = <String>['patient_uuid = ?', 'deleted_at IS NULL'];
    final args = <Object?>[patientUuid];

    if (dentitionType != 'mixed') {
      where.add('dentition_type = ?');
      args.add(dentitionType);
    }

    if (status != null) {
      where.add('status = ?');
      args.add(status);
    }

    if (!showHistory) {
      where.add('status != ?');
      args.add('historical');
    }

    if (toothNumber != null && toothNumber.isNotEmpty) {
      where.add('tooth_number = ?');
      args.add(toothNumber);
    }

    if (conditionCode != null) {
      where.add('condition_code = ?');
      args.add(conditionCode);
    }

    final rows = await db.query(
      DatabaseTables.dentalChartItems,
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'tooth_number ASC, updated_at DESC',
    );

    var items = rows.map(_itemFromRow).toList();
    items = items.where((item) {
      final surfaces = item.surfaces.map((item) => item.surface).toSet();
      return (surface == null ||
              item.surface == surface ||
              surfaces.contains(surface)) &&
          (severity == null || item.severity == severity) &&
          (doctorId == null || item.doctorId == doctorId) &&
          (!hasAttachments || item.linkedCounts.attachments > 0) &&
          (!hasLabCases || item.linkedCounts.labCases > 0) &&
          (!hasPrescriptions || item.linkedCounts.prescriptions > 0) &&
          (!hasNotes || item.linkedCounts.notes > 0);
    }).toList();

    return items;
  }

  Future<void> upsertItems(List<DentalChartItemModel> items) async {
    final rows = <Map<String, Object?>>[];
    for (final item in items) {
      rows.add(await _itemRow(item));
    }

    await _database.transaction((txn) async {
      final batch = txn.batch();
      for (var index = 0; index < rows.length; index += 1) {
        final item = items[index];
        final row = rows[index];
        await _ensureItemEntities(txn, item);
        batch.insert(
          DatabaseTables.dentalChartItems,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        for (final surface in item.surfaces) {
          await EntityRegistryDao.ensure(
            txn,
            uuid: surface.uuid,
            entityTable: DatabaseTables.dentalChartItemSurfaces,
          );
          batch.insert(
            DatabaseTables.dentalChartItemSurfaces,
            await _surfaceRow(item.uuid, surface),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
      await batch.commit(noResult: true);
    });
  }

  Future<DentalChartItemModel> createPending(DentalChartItemModel item) async {
    final local = item.copyWith(
      uuid: item.uuid.isEmpty ? _uuid.v4() : item.uuid,
      syncStatus: DentalChartSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'create');
    return local;
  }

  Future<DentalChartItemModel> updatePending(DentalChartItemModel item) async {
    final local = item.copyWith(
      syncStatus: DentalChartSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'update');
    return local;
  }

  Future<DentalChartItemModel> markConflict(
    DentalChartItemModel item,
    Map<String, dynamic> serverItem,
  ) async {
    final local = item.copyWith(
      syncStatus: DentalChartSyncStatus.conflict,
      serverConflict: serverItem,
      updatedAt: DateTime.now(),
    );
    final row = await _itemRow(local);
    await _database.transaction((txn) async {
      await _ensureItemEntities(txn, local);
      await txn.insert(
        DatabaseTables.dentalChartItems,
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    return local;
  }

  Future<void> deletePending(DentalChartItemModel item) async {
    final local = item.copyWith(
      syncStatus: DentalChartSyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
    await _upsertQueued(local, 'delete');
  }

  Future<void> delete(String uuid) async {
    final db = await _database.database;
    await db.delete(
      DatabaseTables.dentalChartItems,
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
  }

  Future<void> upsertConditions(List<DentalConditionModel> conditions) async {
    final now = DateTime.now().toIso8601String();
    await _database.transaction((txn) async {
      final batch = txn.batch();
      for (final condition in conditions) {
        batch.insert(
          DatabaseTables.dentalConditions,
          {
            'code': condition.code,
            'payload': jsonEncode(condition.toJson()),
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<DentalConditionModel>> conditions() async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.dentalConditions,
      orderBy: 'code ASC',
    );
    return [
      for (final row in rows)
        DentalConditionModel.fromJson(
          jsonDecode(row['payload']?.toString() ?? '{}')
              as Map<String, dynamic>,
        ),
    ];
  }

  Future<List<ToothEventModel>> toothTimeline(
    String patientUuid,
    String toothNumber,
  ) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.toothEvents,
      where: 'patient_uuid = ? AND tooth_number = ? AND deleted_at IS NULL',
      whereArgs: [patientUuid, toothNumber],
      orderBy: 'created_at DESC',
    );
    return rows.map(_eventFromRow).toList();
  }

  Future<ToothEventModel> createLocalEvent({
    required String patientUuid,
    required String toothNumber,
    required String eventType,
    String? notes,
  }) async {
    final event = ToothEventModel(
      uuid: _uuid.v4(),
      toothNumber: toothNumber,
      eventType: eventType,
      notes: notes,
      createdAt: DateTime.now(),
    );
    final row = await _eventRow(patientUuid, event);
    final deviceId = row['device_id']?.toString();
    await _database.transaction((txn) async {
      await EntityRegistryDao.ensure(
        txn,
        uuid: event.uuid,
        entityTable: DatabaseTables.toothEvents,
      );
      await EntityRegistryDao.ensure(
        txn,
        uuid: patientUuid,
        entityTable: DatabaseTables.patients,
      );
      await txn.insert(DatabaseTables.toothEvents, row);
      await _outbox.enqueue(
        entityTable: DatabaseTables.toothEvents,
        entityUuid: event.uuid,
        operation: 'event',
        payload: {
          'patient_uuid': patientUuid,
          'tooth_number': toothNumber,
          'event_type': eventType,
          'notes': notes,
        },
        deviceId: deviceId,
        executor: txn,
      );
    });
    return event;
  }

  Future<void> upsertClinicalContext(
    String patientUuid,
    ToothClinicalContextModel context,
  ) async {
    await _database.transaction((txn) async {
      await EntityRegistryDao.ensure(
        txn,
        uuid: patientUuid,
        entityTable: DatabaseTables.patients,
      );
      for (final item in context.attachments) {
        await _upsertClinicalRow(
          txn,
          DatabaseTables.clinicalAttachments,
          item.uuid,
          patientUuid,
          item.toothNumber,
          item.surface,
          item.type,
          item.title,
          item.toJson(),
        );
      }
      for (final item in context.labCases) {
        await _upsertClinicalRow(
          txn,
          DatabaseTables.clinicalLabCases,
          item.uuid,
          patientUuid,
          item.toothNumber,
          item.surface,
          item.workType,
          item.status,
          item.toJson(),
        );
      }
      for (final item in context.prescriptions) {
        await _upsertClinicalRow(
          txn,
          DatabaseTables.clinicalPrescriptions,
          item.uuid,
          patientUuid,
          item.toothNumber,
          item.surface,
          item.prescriptionNumber ?? '',
          item.status,
          item.toJson(),
        );
        await _upsertPrescriptionItems(txn, item, syncStatus: 'synced');
      }
      for (final item in context.notes) {
        await _upsertClinicalRow(
          txn,
          DatabaseTables.clinicalNotes,
          item.uuid,
          patientUuid,
          item.toothNumber,
          item.surface,
          item.noteType,
          item.title,
          item.toJson(),
        );
      }
    });
  }

  Future<ToothClinicalContextModel> clinicalContext(
    String patientUuid,
    String toothNumber,
  ) async {
    final db = await _database.database;
    final attachments = await _clinicalRows(
      db,
      DatabaseTables.clinicalAttachments,
      patientUuid,
      toothNumber,
    );
    final labCases = await _clinicalRows(
      db,
      DatabaseTables.clinicalLabCases,
      patientUuid,
      toothNumber,
    );
    final prescriptions = await _clinicalRows(
      db,
      DatabaseTables.clinicalPrescriptions,
      patientUuid,
      toothNumber,
    );
    final notes = await _clinicalRows(
      db,
      DatabaseTables.clinicalNotes,
      patientUuid,
      toothNumber,
    );

    final context = ToothClinicalContextModel(
      attachments: attachments
          .map((row) => ClinicalAttachmentModel.fromJson(_payload(row)))
          .toList(),
      labCases: labCases
          .map((row) => ClinicalLabCaseModel.fromJson(_payload(row)))
          .toList(),
      prescriptions: prescriptions
          .map((row) => ClinicalPrescriptionModel.fromJson(_payload(row)))
          .toList(),
      notes: notes
          .map((row) => ClinicalNoteModel.fromJson(_payload(row)))
          .toList(),
      history: [
        ...attachments.map((row) {
          final item = ClinicalAttachmentModel.fromJson(_payload(row));
          return ToothHistoryEntryModel(
            type: 'attachment',
            title: item.title,
            uuid: item.uuid,
            description: item.notes,
            occurredAt: item.takenAt ?? item.createdAt,
          );
        }),
        ...labCases.map((row) {
          final item = ClinicalLabCaseModel.fromJson(_payload(row));
          return ToothHistoryEntryModel(
            type: 'lab',
            title: item.workType,
            uuid: item.uuid,
            description: item.status,
            occurredAt: item.createdAt,
          );
        }),
        ...prescriptions.map((row) {
          final item = ClinicalPrescriptionModel.fromJson(_payload(row));
          return ToothHistoryEntryModel(
            type: 'prescription',
            title: item.prescriptionNumber ?? 'Prescription',
            uuid: item.uuid,
            description: item.diagnosis,
            occurredAt: item.issuedAt,
          );
        }),
        ...notes.map((row) {
          final item = ClinicalNoteModel.fromJson(_payload(row));
          return ToothHistoryEntryModel(
            type: 'clinical_note',
            title: item.title ?? item.noteType,
            uuid: item.uuid,
            description: item.body,
            occurredAt: item.createdAt,
          );
        }),
      ],
    );

    return context;
  }

  Future<ClinicalAttachmentModel> createPendingAttachment(
    ClinicalAttachmentModel attachment,
  ) async {
    final local = ClinicalAttachmentModel(
      uuid: attachment.uuid.isEmpty ? _uuid.v4() : attachment.uuid,
      patientUuid: attachment.patientUuid,
      type: attachment.type,
      title: attachment.title,
      toothNumber: attachment.toothNumber,
      dentitionType: attachment.dentitionType,
      surface: attachment.surface,
      visitId: attachment.visitId,
      visitUuid: attachment.visitUuid,
      dentalChartItemUuid: attachment.dentalChartItemUuid,
      treatmentPlanUuid: attachment.treatmentPlanUuid,
      treatmentPlanItemUuid: attachment.treatmentPlanItemUuid,
      category: attachment.category,
      notes: attachment.notes,
      originalFilename: attachment.originalFilename,
      mimeType: attachment.mimeType,
      fileSize: attachment.fileSize,
      localFilePath: attachment.localFilePath,
      fileUploadStatus: 'pending',
      fileUploadError: null,
      takenAt: attachment.takenAt,
      createdAt: DateTime.now(),
    );
    await _saveClinicalPending(
      DatabaseTables.clinicalAttachments,
      local.uuid,
      local.patientUuid,
      local.toothNumber,
      local.surface,
      local.type,
      local.title,
      local.toJson(),
    );
    return local;
  }

  Future<List<ClinicalAttachmentModel>> attachments(
    String patientUuid, {
    String? toothNumber,
    String? type,
    int? visitId,
    String? visitUuid,
  }) async {
    final db = await _database.database;
    final rows = await _clinicalRows(
      db,
      DatabaseTables.clinicalAttachments,
      patientUuid,
      toothNumber,
      type: type,
      visitId: visitId,
      visitUuid: visitUuid,
    );
    return rows
        .map((row) => ClinicalAttachmentModel.fromJson(_payload(row)))
        .toList();
  }

  Future<void> deleteAttachment(
    ClinicalAttachmentModel attachment, {
    bool enqueue = true,
  }) async {
    final db = await _database.database;
    final deviceId = await _database.deviceId();
    final now = DateTime.now().toIso8601String();
    await _database.transaction((txn) async {
      await txn.update(
        DatabaseTables.clinicalAttachments,
        {'sync_status': 'pendingDelete', 'deleted_at': now, 'updated_at': now},
        where: 'uuid = ?',
        whereArgs: [attachment.uuid],
      );
      if (enqueue) {
        await _outbox.enqueue(
          entityTable: DatabaseTables.clinicalAttachments,
          entityUuid: attachment.uuid,
          operation: 'delete',
          payload: attachment.toJson(),
          deviceId: deviceId,
          executor: txn,
        );
      }
    });
    await db.delete(
      DatabaseTables.clinicalAttachments,
      where: 'uuid = ? AND sync_status = ?',
      whereArgs: [attachment.uuid, 'pendingDelete'],
    );
  }

  Future<ClinicalLabCaseModel> createPendingLabCase(
    ClinicalLabCaseModel labCase,
  ) async {
    final local = ClinicalLabCaseModel(
      uuid: labCase.uuid.isEmpty ? _uuid.v4() : labCase.uuid,
      patientUuid: labCase.patientUuid,
      patientName: labCase.patientName,
      workType: labCase.workType,
      doctorId: labCase.doctorId,
      doctorName: labCase.doctorName,
      toothNumber: labCase.toothNumber,
      toothNumbers: labCase.toothNumbers,
      dentitionType: labCase.dentitionType,
      surface: labCase.surface,
      dentalChartItemId: labCase.dentalChartItemId,
      dentalChartItemUuid: labCase.dentalChartItemUuid,
      visitId: labCase.visitId,
      visitUuid: labCase.visitUuid,
      treatmentPlanId: labCase.treatmentPlanId,
      treatmentPlanUuid: labCase.treatmentPlanUuid,
      treatmentPlanItemId: labCase.treatmentPlanItemId,
      treatmentPlanItemUuid: labCase.treatmentPlanItemUuid,
      serviceId: labCase.serviceId,
      serviceUuid: labCase.serviceUuid,
      serviceName: labCase.serviceName,
      serviceCode: labCase.serviceCode,
      labSupplierId: labCase.labSupplierId,
      labSupplierUuid: labCase.labSupplierUuid,
      labSupplierName: labCase.labSupplierName,
      labPurchaseId: labCase.labPurchaseId,
      labPurchaseUuid: labCase.labPurchaseUuid,
      labPurchaseNumber: labCase.labPurchaseNumber,
      labSupplierInvoiceNumber: labCase.labSupplierInvoiceNumber,
      expectedLabCost: labCase.expectedLabCost,
      actualLabCost: labCase.actualLabCost,
      labPaidAmount: labCase.labPaidAmount,
      labRemainingAmount: labCase.labRemainingAmount,
      labPaymentStatus: labCase.labPaymentStatus,
      patientSaleAmount: labCase.patientSaleAmount,
      labProfitMargin: labCase.labProfitMargin,
      labName: labCase.labName,
      shade: labCase.shade,
      measurements: labCase.measurements,
      status: labCase.status,
      cost: labCase.cost,
      sentAt: labCase.sentAt,
      dueAt: labCase.dueAt,
      deliveredAt: labCase.deliveredAt,
      receivedAt: labCase.receivedAt,
      fittedAt: labCase.fittedAt,
      doctorNotes: labCase.doctorNotes,
      labNotes: labCase.labNotes,
      notes: labCase.notes,
      createdAt: DateTime.now(),
    );
    await _saveClinicalPending(
      DatabaseTables.clinicalLabCases,
      local.uuid,
      local.patientUuid,
      local.toothNumber,
      local.surface,
      local.workType,
      local.status,
      local.toJson(),
    );
    return local;
  }

  Future<List<ClinicalLabCaseModel>> labCases(
    String patientUuid, {
    String? toothNumber,
    String? status,
    int? visitId,
    String? visitUuid,
  }) async {
    final db = await _database.database;
    final rows = await _clinicalRows(
      db,
      DatabaseTables.clinicalLabCases,
      patientUuid,
      toothNumber,
      status: status,
      visitId: visitId,
      visitUuid: visitUuid,
    );
    return rows
        .map((row) => ClinicalLabCaseModel.fromJson(_payload(row)))
        .toList();
  }

  Future<void> deleteLabCase(ClinicalLabCaseModel labCase) async {
    final db = await _database.database;
    await db.delete(
      DatabaseTables.clinicalLabCases,
      where: 'uuid = ?',
      whereArgs: [labCase.uuid],
    );
  }

  Future<ClinicalPrescriptionModel> createPendingPrescription(
    ClinicalPrescriptionModel prescription,
  ) async {
    final prescriptionUuid = prescription.uuid.isEmpty
        ? _uuid.v4()
        : prescription.uuid;
    final now = DateTime.now();
    final local = ClinicalPrescriptionModel(
      uuid: prescriptionUuid,
      patientUuid: prescription.patientUuid,
      prescriptionNumber: prescription.prescriptionNumber,
      toothNumber: prescription.toothNumber,
      dentitionType: prescription.dentitionType,
      surface: prescription.surface,
      visitId: prescription.visitId,
      visitUuid: prescription.visitUuid,
      doctorId: prescription.doctorId,
      diagnosis: prescription.diagnosis,
      instructions: prescription.instructions,
      status: prescription.status,
      issuedAt: prescription.issuedAt ?? DateTime.now(),
      expiresAt: prescription.expiresAt,
      notes: prescription.notes,
      items: [
        for (final item in prescription.items)
          item.copyWith(
            uuid: item.uuid.isEmpty ? _uuid.v4() : item.uuid,
            clinicalPrescriptionUuid: prescriptionUuid,
            createdAt: item.createdAt ?? now,
            updatedAt: item.updatedAt ?? now,
          ),
      ],
      createdAt: now,
    );
    await _saveClinicalPending(
      DatabaseTables.clinicalPrescriptions,
      local.uuid,
      local.patientUuid,
      local.toothNumber,
      local.surface,
      local.prescriptionNumber ?? '',
      local.status,
      local.toJson(),
    );
    return local;
  }

  Future<List<ClinicalPrescriptionModel>> prescriptions(
    String patientUuid, {
    String? toothNumber,
    String? status,
    int? visitId,
    String? visitUuid,
  }) async {
    final db = await _database.database;
    final rows = await _clinicalRows(
      db,
      DatabaseTables.clinicalPrescriptions,
      patientUuid,
      toothNumber,
      status: status,
      visitId: visitId,
      visitUuid: visitUuid,
    );
    return rows
        .map((row) => ClinicalPrescriptionModel.fromJson(_payload(row)))
        .toList();
  }

  Future<void> deletePrescription(
    ClinicalPrescriptionModel prescription,
  ) async {
    final db = await _database.database;
    await db.delete(
      DatabaseTables.clinicalPrescriptionItems,
      where: 'clinical_prescription_uuid = ?',
      whereArgs: [prescription.uuid],
    );
    await db.delete(
      DatabaseTables.clinicalPrescriptions,
      where: 'uuid = ?',
      whereArgs: [prescription.uuid],
    );
  }

  Future<ClinicalNoteModel> createPendingClinicalNote(
    ClinicalNoteModel note,
  ) async {
    final local = ClinicalNoteModel(
      uuid: note.uuid.isEmpty ? _uuid.v4() : note.uuid,
      patientUuid: note.patientUuid,
      body: note.body,
      toothNumber: note.toothNumber,
      dentitionType: note.dentitionType,
      surface: note.surface,
      visitId: note.visitId,
      visitUuid: note.visitUuid,
      noteType: note.noteType,
      title: note.title,
      visibility: note.visibility,
      createdAt: DateTime.now(),
    );
    await _saveClinicalPending(
      DatabaseTables.clinicalNotes,
      local.uuid,
      local.patientUuid,
      local.toothNumber,
      local.surface,
      local.noteType,
      local.title,
      local.toJson(),
    );
    return local;
  }

  Future<List<ClinicalNoteModel>> clinicalNotes(
    String patientUuid, {
    String? toothNumber,
    String? noteType,
    int? visitId,
    String? visitUuid,
  }) async {
    final db = await _database.database;
    final rows = await _clinicalRows(
      db,
      DatabaseTables.clinicalNotes,
      patientUuid,
      toothNumber,
      type: noteType,
      visitId: visitId,
      visitUuid: visitUuid,
    );
    return rows
        .map((row) => ClinicalNoteModel.fromJson(_payload(row)))
        .toList();
  }

  Future<List<ConsentTemplateModel>> consentTemplates({
    bool includeInactive = false,
  }) async {
    final db = await _database.database;
    final where = <String>['deleted_at IS NULL'];
    final args = <Object?>[];
    if (!includeInactive) {
      where.add('is_active = ?');
      args.add(1);
    }
    final rows = await db.query(
      DatabaseTables.consentTemplates,
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'title ASC',
    );
    return rows.map(_consentTemplateFromRow).toList();
  }

  Future<void> upsertConsentTemplates(
    List<ConsentTemplateModel> templates,
  ) async {
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      for (final template in templates) {
        await _upsertConsentTemplateTxn(txn, template, deviceId: deviceId);
      }
    });
  }

  Future<ConsentTemplateModel> createPendingConsentTemplate(
    ConsentTemplateModel template,
  ) async {
    final now = DateTime.now();
    final local = template.copyWith(
      uuid: template.uuid.isEmpty ? _uuid.v4() : template.uuid,
      createdAt: template.createdAt ?? now,
      updatedAt: now,
    );
    await _saveConsentTemplateQueued(local, 'create', 'pendingCreate');
    return local;
  }

  Future<ConsentTemplateModel> updatePendingConsentTemplate(
    ConsentTemplateModel template,
  ) async {
    final local = template.copyWith(updatedAt: DateTime.now());
    await _saveConsentTemplateQueued(local, 'update', 'pendingUpdate');
    return local;
  }

  Future<List<PatientConsentModel>> patientConsents(String patientUuid) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.patientConsents,
      where: 'patient_uuid = ? AND deleted_at IS NULL',
      whereArgs: [patientUuid],
      orderBy: 'updated_at DESC',
    );
    return rows.map(_patientConsentFromRow).toList();
  }

  Future<void> upsertPatientConsents(List<PatientConsentModel> consents) async {
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      for (final consent in consents) {
        await _upsertPatientConsentTxn(txn, consent, deviceId: deviceId);
      }
    });
  }

  Future<PatientConsentModel> createPendingPatientConsent({
    required String patientUuid,
    required ConsentTemplateModel template,
    String? notes,
  }) async {
    final now = DateTime.now();
    final local = PatientConsentModel(
      uuid: _uuid.v4(),
      patientUuid: patientUuid,
      consentTemplateUuid: template.uuid,
      templateCode: template.code,
      templateVersion: template.version,
      title: template.title,
      body: template.body,
      status: 'draft',
      notes: notes,
      pdfReady: false,
      createdAt: now,
      updatedAt: now,
    );
    await _savePatientConsentQueued(local, 'create', 'pendingCreate');
    return local;
  }

  Future<PatientConsentModel> updatePendingPatientConsent(
    PatientConsentModel consent, {
    String operation = 'update',
  }) async {
    final local = consent.copyWith(updatedAt: DateTime.now());
    await _savePatientConsentQueued(local, operation, 'pendingUpdate');
    return local;
  }

  Future<void> _upsertQueued(
    DentalChartItemModel item,
    String operation,
  ) async {
    final row = await _itemRow(item);
    final deviceId = row['device_id']?.toString();
    await _database.transaction((txn) async {
      await _ensureItemEntities(txn, item);
      await txn.insert(
        DatabaseTables.dentalChartItems,
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      for (final surface in item.surfaces) {
        final surfaceUuid = surface.uuid.isEmpty ? _uuid.v4() : surface.uuid;
        await EntityRegistryDao.ensure(
          txn,
          uuid: surfaceUuid,
          entityTable: DatabaseTables.dentalChartItemSurfaces,
        );
        await txn.insert(
          DatabaseTables.dentalChartItemSurfaces,
          await _surfaceRow(
            item.uuid,
            DentalChartSurfaceModel(
              uuid: surfaceUuid,
              surface: surface.surface,
              conditionCode: surface.conditionCode,
              conditionLabel: surface.conditionLabel,
              status: surface.status,
              severity: surface.severity,
              notes: surface.notes,
              syncVersion: surface.syncVersion,
              createdAt: surface.createdAt,
              updatedAt: surface.updatedAt,
            ),
          ),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await _outbox.enqueue(
        entityTable: DatabaseTables.dentalChartItems,
        entityUuid: item.uuid,
        operation: operation,
        payload: item.toJson(),
        deviceId: deviceId,
        executor: txn,
      );
    });
  }

  Future<Map<String, Object?>> _surfaceRow(
    String itemUuid,
    DentalChartSurfaceModel surface,
  ) async {
    final now = DateTime.now();
    return {
      'uuid': surface.uuid,
      'dental_chart_item_uuid': itemUuid,
      'surface': surface.surface,
      'condition_code': surface.conditionCode,
      'status': surface.status,
      'severity': surface.severity,
      'payload': jsonEncode(surface.toJson()),
      ...await _database.syncMetadata(
        syncStatus: 'synced',
        version: surface.syncVersion,
        lastSyncedAt: now,
      ),
      'created_at': surface.createdAt?.toIso8601String(),
      'updated_at': (surface.updatedAt ?? now).toIso8601String(),
    };
  }

  Future<void> _upsertClinicalRow(
    DatabaseExecutor txn,
    String table,
    String uuid,
    String patientUuid,
    String? toothNumber,
    String? surface,
    String primary,
    String? secondary,
    Map<String, Object?> payload,
  ) async {
    final now = DateTime.now();
    await EntityRegistryDao.ensure(txn, uuid: uuid, entityTable: table);
    await txn.insert(table, {
      'uuid': uuid,
      'patient_uuid': patientUuid,
      'tooth_number': toothNumber,
      'surface': surface,
      if (table == DatabaseTables.clinicalAttachments) ...{
        'type': primary,
        'title': secondary ?? primary,
        'local_file_path': payload['local_file_path'],
      },
      if (table == DatabaseTables.clinicalLabCases) ...{
        'patient_name': payload['patient_name'],
        'doctor_id': payload['doctor_id'],
        'doctor_name': payload['doctor_name'],
        'tooth_numbers': jsonEncode(payload['tooth_numbers'] ?? const []),
        'service_id': payload['service_id'],
        'service_name': payload['service_name'],
        'lab_supplier_id': payload['lab_supplier_id'],
        'lab_supplier_name': payload['lab_supplier_name'],
        'lab_purchase_id': payload['lab_purchase_id'],
        'lab_purchase_number': payload['lab_purchase_number'],
        'lab_supplier_invoice_number': payload['lab_supplier_invoice_number'],
        'expected_lab_cost': payload['expected_lab_cost'],
        'actual_lab_cost': payload['actual_lab_cost'],
        'lab_payment_status': payload['lab_payment_status'],
        'lab_name': payload['lab_name'],
        'work_type': primary,
        'status': secondary ?? 'requested',
        'sent_at': payload['sent_at'],
        'due_at': payload['due_at'],
        'received_at': payload['received_at'],
        'fitted_at': payload['fitted_at'],
      },
      if (table == DatabaseTables.clinicalPrescriptions) ...{
        'prescription_number': primary,
        'status': secondary ?? 'active',
        'issued_at': payload['issued_at'],
      },
      if (table == DatabaseTables.clinicalNotes) ...{
        'note_type': primary,
        'title': secondary,
      },
      'payload': jsonEncode(payload),
      ...await _database.syncMetadata(syncStatus: 'synced', version: 1),
      'created_at': payload['created_at']?.toString() ?? now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _upsertPrescriptionItems(
    DatabaseExecutor txn,
    ClinicalPrescriptionModel prescription, {
    required String syncStatus,
  }) async {
    if (prescription.uuid.isEmpty) {
      return;
    }

    final now = DateTime.now();
    await EntityRegistryDao.ensure(
      txn,
      uuid: prescription.uuid,
      entityTable: DatabaseTables.clinicalPrescriptions,
    );

    for (final item in prescription.items) {
      if (item.medicationName.trim().isEmpty) {
        continue;
      }
      final itemUuid = item.uuid.isEmpty ? _uuid.v4() : item.uuid;
      final normalized = item.copyWith(
        uuid: itemUuid,
        clinicalPrescriptionUuid: prescription.uuid,
        createdAt: item.createdAt ?? now,
        updatedAt: item.updatedAt ?? now,
      );
      await EntityRegistryDao.ensure(
        txn,
        uuid: itemUuid,
        entityTable: DatabaseTables.clinicalPrescriptionItems,
      );
      await txn.insert(
        DatabaseTables.clinicalPrescriptionItems,
        {
          'uuid': normalized.uuid,
          'clinical_prescription_uuid': prescription.uuid,
          'medication_name': normalized.medicationName,
          'payload': jsonEncode(normalized.toJson()),
          ...await _database.syncMetadata(
            syncStatus: syncStatus,
            version: normalized.syncVersion,
            lastSyncedAt: syncStatus == 'synced' ? now : null,
          ),
          'created_at': normalized.createdAt?.toIso8601String(),
          'updated_at': normalized.updatedAt?.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<void> _upsertConsentTemplateTxn(
    DatabaseExecutor txn,
    ConsentTemplateModel template, {
    required String deviceId,
    bool force = false,
  }) async {
    final existing = await _rowByUuid(
      txn,
      DatabaseTables.consentTemplates,
      template.uuid,
    );
    if (!force && _hasProtectedLocalState(existing)) {
      return;
    }

    await EntityRegistryDao.ensure(
      txn,
      uuid: template.uuid,
      entityTable: DatabaseTables.consentTemplates,
    );
    await txn.insert(
      DatabaseTables.consentTemplates,
      _consentTemplateRow(template, deviceId: deviceId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _upsertPatientConsentTxn(
    DatabaseExecutor txn,
    PatientConsentModel consent, {
    required String deviceId,
    bool force = false,
  }) async {
    final existing = await _rowByUuid(
      txn,
      DatabaseTables.patientConsents,
      consent.uuid,
    );
    if (!force && _hasProtectedLocalState(existing)) {
      return;
    }

    await _ensurePatientConsentEntities(txn, consent);
    await txn.insert(
      DatabaseTables.patientConsents,
      _patientConsentRow(consent, deviceId: deviceId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _saveConsentTemplateQueued(
    ConsentTemplateModel template,
    String operation,
    String syncStatus,
  ) async {
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      await _upsertConsentTemplateTxn(
        txn,
        template,
        deviceId: deviceId,
        force: true,
      );
      await txn.update(
        DatabaseTables.consentTemplates,
        {
          'sync_status': syncStatus,
          'last_synced_at': null,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'uuid = ?',
        whereArgs: [template.uuid],
      );
      await _outbox.enqueue(
        entityTable: DatabaseTables.consentTemplates,
        entityUuid: template.uuid,
        operation: operation,
        payload: template.toPayload(),
        version: template.syncVersion,
        deviceId: deviceId,
        executor: txn,
      );
    });
  }

  Future<void> _savePatientConsentQueued(
    PatientConsentModel consent,
    String operation,
    String syncStatus,
  ) async {
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      await _upsertPatientConsentTxn(
        txn,
        consent,
        deviceId: deviceId,
        force: true,
      );
      await txn.update(
        DatabaseTables.patientConsents,
        {
          'sync_status': syncStatus,
          'last_synced_at': null,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'uuid = ?',
        whereArgs: [consent.uuid],
      );
      await _outbox.enqueue(
        entityTable: DatabaseTables.patientConsents,
        entityUuid: consent.uuid,
        operation: operation,
        payload: consent.toPayload(includeSyncVersion: true),
        version: consent.syncVersion,
        deviceId: deviceId,
        executor: txn,
      );
    });
  }

  Future<Map<String, Object?>?> _rowByUuid(
    DatabaseExecutor txn,
    String table,
    String uuid,
  ) async {
    final rows = await txn.query(
      table,
      where: 'uuid = ?',
      whereArgs: [uuid],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  bool _hasProtectedLocalState(Map<String, Object?>? row) {
    final status = row?['sync_status']?.toString();
    return _protectedSyncStatuses.contains(status);
  }

  Future<void> _ensurePatientConsentEntities(
    DatabaseExecutor txn,
    PatientConsentModel consent,
  ) async {
    await EntityRegistryDao.ensure(
      txn,
      uuid: consent.uuid,
      entityTable: DatabaseTables.patientConsents,
    );
    await EntityRegistryDao.ensure(
      txn,
      uuid: consent.patientUuid,
      entityTable: DatabaseTables.patients,
    );
    final templateUuid = consent.consentTemplateUuid;
    if (templateUuid != null && templateUuid.isNotEmpty) {
      await EntityRegistryDao.ensure(
        txn,
        uuid: templateUuid,
        entityTable: DatabaseTables.consentTemplates,
      );
    }
  }

  Future<List<Map<String, Object?>>> _clinicalRows(
    Database db,
    String table,
    String patientUuid,
    String? toothNumber, {
    String? type,
    String? status,
    int? visitId,
    String? visitUuid,
  }) {
    final where = <String>['patient_uuid = ?', 'deleted_at IS NULL'];
    final args = <Object?>[patientUuid];

    if (toothNumber != null && toothNumber.isNotEmpty) {
      where.add('tooth_number = ?');
      args.add(toothNumber);
    }
    if (type != null && type.isNotEmpty) {
      where.add('type = ?');
      args.add(type);
    }
    if (status != null && status.isNotEmpty) {
      where.add('status = ?');
      args.add(status);
    }
    if (visitId != null) {
      where.add("json_extract(payload, '\$.visit_id') = ?");
      args.add(visitId);
    }
    if (visitUuid != null && visitUuid.isNotEmpty) {
      where.add("json_extract(payload, '\$.visit_uuid') = ?");
      args.add(visitUuid);
    }

    return db.query(
      table,
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'updated_at DESC',
    );
  }

  Future<void> _saveClinicalPending(
    String table,
    String uuid,
    String patientUuid,
    String? toothNumber,
    String? surface,
    String primary,
    String? secondary,
    Map<String, Object?> payload, {
    bool enqueue = true,
  }) async {
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      await EntityRegistryDao.ensure(txn, uuid: uuid, entityTable: table);
      await EntityRegistryDao.ensure(
        txn,
        uuid: patientUuid,
        entityTable: DatabaseTables.patients,
      );
      await _upsertClinicalRow(
        txn,
        table,
        uuid,
        patientUuid,
        toothNumber,
        surface,
        primary,
        secondary,
        payload,
      );
      if (table == DatabaseTables.clinicalPrescriptions) {
        await _upsertPrescriptionItems(
          txn,
          ClinicalPrescriptionModel.fromJson(payload.cast<String, dynamic>()),
          syncStatus: 'pendingCreate',
        );
      }
      await txn.update(
        table,
        {
          'sync_status': 'pendingCreate',
          'last_synced_at': null,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'uuid = ?',
        whereArgs: [uuid],
      );
      if (enqueue) {
        await _outbox.enqueue(
          entityTable: table,
          entityUuid: uuid,
          operation: 'create',
          payload: payload,
          deviceId: deviceId,
          executor: txn,
        );
      }
    });
  }

  Map<String, dynamic> _payload(Map<String, Object?> row) {
    return jsonDecode(row['payload']?.toString() ?? '{}')
        as Map<String, dynamic>;
  }

  Map<String, Object?> _consentTemplateRow(
    ConsentTemplateModel template, {
    required String deviceId,
  }) {
    final now = DateTime.now();
    return {
      'uuid': template.uuid,
      'code': template.code,
      'title': template.title,
      'version_label': template.version,
      'is_active': template.isActive ? 1 : 0,
      'payload': jsonEncode(template.toJson()),
      'conflict_payload': null,
      'sync_status': 'synced',
      'version': template.syncVersion,
      'last_synced_at': now.toIso8601String(),
      'deleted_at': null,
      'device_id': deviceId,
      'created_at': template.createdAt?.toIso8601String(),
      'updated_at': (template.updatedAt ?? now).toIso8601String(),
    };
  }

  Map<String, Object?> _patientConsentRow(
    PatientConsentModel consent, {
    required String deviceId,
  }) {
    final now = DateTime.now();
    return {
      'uuid': consent.uuid,
      'patient_uuid': consent.patientUuid,
      'consent_template_uuid': consent.consentTemplateUuid,
      'template_code': consent.templateCode,
      'title': consent.title,
      'status': consent.status,
      'signed_at': consent.signedAt?.toIso8601String(),
      'revoked_at': consent.revokedAt?.toIso8601String(),
      'payload': jsonEncode(consent.toJson()),
      'conflict_payload': null,
      'sync_status': 'synced',
      'version': consent.syncVersion,
      'last_synced_at': now.toIso8601String(),
      'deleted_at': null,
      'device_id': deviceId,
      'created_at': consent.createdAt?.toIso8601String(),
      'updated_at': (consent.updatedAt ?? now).toIso8601String(),
    };
  }

  ConsentTemplateModel _consentTemplateFromRow(Map<String, Object?> row) {
    final payload = _payload(row);
    payload['sync_version'] =
        int.tryParse(row['version']?.toString() ?? '') ??
        payload['sync_version'];
    return ConsentTemplateModel.fromJson(payload);
  }

  PatientConsentModel _patientConsentFromRow(Map<String, Object?> row) {
    final payload = _payload(row);
    payload['sync_version'] =
        int.tryParse(row['version']?.toString() ?? '') ??
        payload['sync_version'];
    return PatientConsentModel.fromJson(payload);
  }

  Future<Map<String, Object?>> _itemRow(DentalChartItemModel item) async {
    final now = DateTime.now();
    final isSynced = item.syncStatus == DentalChartSyncStatus.synced;
    return {
      'uuid': item.uuid,
      'patient_uuid': item.patientUuid,
      'tooth_number': item.toothNumber,
      'dentition_type': item.dentitionType,
      'status': item.status,
      'condition_code': item.conditionCode,
      'payload': jsonEncode(item.toJson()),
      'conflict_payload': item.serverConflict == null
          ? null
          : jsonEncode(item.serverConflict),
      ...await _database.syncMetadata(
        syncStatus: item.syncStatus.name,
        version: item.syncVersion,
        lastSyncedAt: isSynced ? now : null,
        deletedAt: item.syncStatus == DentalChartSyncStatus.pendingDelete
            ? now
            : null,
      ),
      'created_at': item.createdAt?.toIso8601String(),
      'updated_at': (item.updatedAt ?? now).toIso8601String(),
    };
  }

  Future<void> _ensureItemEntities(
    DatabaseExecutor db,
    DentalChartItemModel item,
  ) async {
    await EntityRegistryDao.ensure(
      db,
      uuid: item.uuid,
      entityTable: DatabaseTables.dentalChartItems,
    );
    await EntityRegistryDao.ensure(
      db,
      uuid: item.patientUuid,
      entityTable: DatabaseTables.patients,
    );
  }

  DentalChartItemModel _itemFromRow(Map<String, Object?> row) {
    final payload =
        jsonDecode(row['payload']?.toString() ?? '{}') as Map<String, dynamic>;
    payload['sync_version'] =
        int.tryParse(row['version']?.toString() ?? '') ??
        payload['sync_version'];
    final conflictText = row['conflict_payload']?.toString();
    return DentalChartItemModel.fromJson(
      payload,
      syncStatus: DentalChartSyncStatus.values.firstWhere(
        (status) => status.name == row['sync_status']?.toString(),
        orElse: () => DentalChartSyncStatus.synced,
      ),
      serverConflict: conflictText == null || conflictText.isEmpty
          ? null
          : jsonDecode(conflictText) as Map<String, dynamic>,
    );
  }

  Future<Map<String, Object?>> _eventRow(
    String patientUuid,
    ToothEventModel event,
  ) async {
    final now = DateTime.now();
    return {
      'uuid': event.uuid,
      'patient_uuid': patientUuid,
      'tooth_number': event.toothNumber,
      'event_type': event.eventType,
      'payload': jsonEncode({
        'uuid': event.uuid,
        'tooth_number': event.toothNumber,
        'event_type': event.eventType,
        'notes': event.notes,
        'created_at': event.createdAt?.toIso8601String(),
      }),
      ...await _database.syncMetadata(syncStatus: 'pendingCreate', version: 1),
      'created_at': (event.createdAt ?? now).toIso8601String(),
      'updated_at': now.toIso8601String(),
    };
  }

  ToothEventModel _eventFromRow(Map<String, Object?> row) {
    return ToothEventModel.fromJson(
      jsonDecode(row['payload']?.toString() ?? '{}') as Map<String, dynamic>,
    );
  }
}

const _protectedSyncStatuses = {
  'pending',
  'pending_create',
  'pending_update',
  'pending_delete',
  'pendingCreate',
  'pendingUpdate',
  'pendingDelete',
  'conflict',
  'failed',
};
