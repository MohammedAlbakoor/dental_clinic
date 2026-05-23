import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../database/database.dart';
import 'sync_operation.dart';

class SyncPullLocalApplier {
  SyncPullLocalApplier({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<void> apply(SyncPullChange change) async {
    final config = _tableConfigs[change.entityTable];
    if (config == null) {
      return;
    }

    final uuid = change.entityUuid.isNotEmpty
        ? change.entityUuid
        : change.payload['uuid']?.toString() ?? '';
    if (uuid.isEmpty) {
      return;
    }

    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      final existing = await _existing(txn, change.entityTable, uuid);
      if (_hasProtectedLocalState(existing)) {
        return;
      }

      final existingVersion = _int(existing?['version']);
      if (existingVersion != null && existingVersion > change.version) {
        return;
      }

      if (change.operation == 'delete' || change.deletedAt != null) {
        if (existing == null) {
          return;
        }
        await txn.update(
          change.entityTable,
          {
            'sync_status': 'synced',
            'version': change.version,
            'last_synced_at': DateTime.now().toIso8601String(),
            'deleted_at':
                change.deletedAt?.toIso8601String() ??
                DateTime.now().toIso8601String(),
            'updated_at': change.changedAt.toIso8601String(),
          },
          where: 'uuid = ?',
          whereArgs: [uuid],
        );
        return;
      }

      final payload = Map<String, dynamic>.from(change.payload);
      payload['uuid'] = uuid;
      payload['sync_version'] = change.version;

      await _ensureEntities(txn, config, uuid, payload);
      await txn.insert(
        change.entityTable,
        _rowFor(
          table: change.entityTable,
          config: config,
          uuid: uuid,
          payload: payload,
          version: change.version,
          changedAt: change.changedAt,
          deviceId: deviceId,
          existing: existing,
        ),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<Map<String, Object?>?> _existing(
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

  Future<void> _ensureEntities(
    DatabaseExecutor txn,
    _TableConfig config,
    String uuid,
    Map<String, dynamic> payload,
  ) async {
    await EntityRegistryDao.ensure(
      txn,
      uuid: uuid,
      entityTable: config.entityTable,
    );
    for (final entry in config.relations.entries) {
      final value = payload[entry.key]?.toString();
      if (value == null || value.isEmpty) {
        continue;
      }
      await EntityRegistryDao.ensure(
        txn,
        uuid: value,
        entityTable: entry.value,
      );
    }
  }

  Map<String, Object?> _rowFor({
    required String table,
    required _TableConfig config,
    required String uuid,
    required Map<String, dynamic> payload,
    required int version,
    required DateTime changedAt,
    required String deviceId,
    required Map<String, Object?>? existing,
  }) {
    final now = DateTime.now();
    final createdAt =
        _string(payload['created_at']) ??
        existing?['created_at']?.toString() ??
        now.toIso8601String();
    final updatedAt =
        _string(payload['updated_at']) ?? changedAt.toIso8601String();
    final row = <String, Object?>{
      'uuid': uuid,
      'payload': jsonEncode(payload),
      if (config.hasConflictPayload) 'conflict_payload': null,
      'sync_status': 'synced',
      'version': version,
      'last_synced_at': now.toIso8601String(),
      'deleted_at': _date(payload['deleted_at'])?.toIso8601String(),
      'device_id': deviceId,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };

    switch (table) {
      case DatabaseTables.enterpriseSettings:
        row.addAll({
          'category': _string(payload['category']) ?? '',
          'key': _string(payload['key']) ?? '',
          'scope_type': _string(payload['scope_type']) ?? 'clinic',
          'scope_key': _string(payload['scope_key']) ?? '',
          'clinic_id': _int(payload['clinic_id']),
          'branch_id': _int(payload['branch_id']),
          'user_uuid': _string(payload['user_uuid']),
          'value': jsonEncode(payload['value']),
          'value_type': _string(payload['value_type']) ?? 'json',
          'label': _string(payload['label']) ?? '',
          'description': _string(payload['description']),
          'is_sensitive': _bool(payload['is_sensitive']) ? 1 : 0,
          'is_overridable': _bool(payload['is_overridable'], fallback: true)
              ? 1
              : 0,
        });
      case DatabaseTables.patients:
        row.addAll({
          'file_number': _string(payload['file_number']) ?? '',
          'full_name': _string(payload['full_name']) ?? '',
          'phone': _string(payload['phone']) ?? '',
          'whatsapp': _string(payload['whatsapp']),
          'status': _string(payload['status']) ?? 'active',
          'branch_id': _int(payload['branch_id']),
        });
      case DatabaseTables.patientTags:
        row.addAll({
          'id': _int(payload['id']),
          'name': _string(payload['name']) ?? '',
          'color': _string(payload['color']) ?? '#64748b',
        });
      case DatabaseTables.appointments:
        row.addAll({
          'patient_uuid': _string(payload['patient_uuid']),
          'doctor_id': _int(payload['doctor_id']) ?? 0,
          'chair_id': _int(payload['chair_id']),
          'branch_id': _int(payload['branch_id']),
          'start_at': _string(payload['start_at']) ?? updatedAt,
          'end_at': _string(payload['end_at']) ?? updatedAt,
          'status': _string(payload['status']) ?? 'new',
          'is_waiting_list': _bool(payload['is_waiting_list']) ? 1 : 0,
        });
      case DatabaseTables.visits:
        row.addAll({
          'patient_uuid': _string(payload['patient_uuid']) ?? '',
          'appointment_uuid': _string(payload['appointment_uuid']),
          'doctor_id': _int(payload['doctor_id']) ?? 0,
          'visit_date': _string(payload['visit_date']) ?? updatedAt,
          'status': _string(payload['status']) ?? 'open',
        });
      case DatabaseTables.dentalChartItems:
        row.addAll({
          'patient_uuid': _string(payload['patient_uuid']) ?? '',
          'tooth_number': _string(payload['tooth_number']) ?? '',
          'dentition_type': _string(payload['dentition_type']) ?? 'permanent',
          'status': _string(payload['status']) ?? 'current',
          'condition_code': _string(payload['condition_code']) ?? 'healthy',
        });
      case DatabaseTables.dentalChartItemSurfaces:
        row.addAll({
          'dental_chart_item_uuid':
              _string(payload['dental_chart_item_uuid']) ?? '',
          'surface': _string(payload['surface']) ?? '',
          'condition_code': _string(payload['condition_code']),
          'status': _string(payload['status']) ?? 'current',
          'severity': _string(payload['severity']) ?? 'medium',
        });
      case DatabaseTables.toothEvents:
        row.addAll({
          'patient_uuid': _string(payload['patient_uuid']) ?? '',
          'tooth_number': _string(payload['tooth_number']) ?? '',
          'event_type': _string(payload['event_type']) ?? 'note',
        });
      case DatabaseTables.clinicalAttachments:
        row.addAll({
          'patient_uuid': _string(payload['patient_uuid']) ?? '',
          'tooth_number': _string(payload['tooth_number']),
          'surface': _string(payload['surface']),
          'type': _string(payload['type']) ?? 'image',
          'title': _string(payload['title']) ?? '',
          'local_file_path': _string(payload['local_file_path']),
        });
      case DatabaseTables.clinicalLabCases:
        row.addAll({
          'patient_uuid': _string(payload['patient_uuid']) ?? '',
          'patient_name': _string(payload['patient_name']),
          'doctor_id': _int(payload['doctor_id']),
          'doctor_name': _string(payload['doctor_name']),
          'tooth_number': _string(payload['tooth_number']),
          'tooth_numbers': jsonEncode(payload['tooth_numbers'] ?? const []),
          'surface': _string(payload['surface']),
          'service_id': _int(payload['service_id']),
          'service_name': _string(payload['service_name']),
          'lab_supplier_id': _int(payload['lab_supplier_id']),
          'lab_supplier_name': _string(payload['lab_supplier_name']),
          'lab_purchase_id': _int(payload['lab_purchase_id']),
          'lab_purchase_number': _string(payload['lab_purchase_number']),
          'lab_supplier_invoice_number': _string(
            payload['lab_supplier_invoice_number'],
          ),
          'expected_lab_cost': _double(payload['expected_lab_cost']),
          'actual_lab_cost': _double(payload['actual_lab_cost']),
          'lab_payment_status': _string(payload['lab_payment_status']),
          'lab_name': _string(payload['lab_name']),
          'work_type': _string(payload['work_type']) ?? '',
          'status': _string(payload['status']) ?? 'requested',
          'sent_at': _string(payload['sent_at']),
          'due_at': _string(payload['due_at']),
          'received_at': _string(payload['received_at']),
          'fitted_at': _string(payload['fitted_at']),
        });
      case DatabaseTables.clinicalPrescriptions:
        row.addAll({
          'patient_uuid': _string(payload['patient_uuid']) ?? '',
          'tooth_number': _string(payload['tooth_number']),
          'surface': _string(payload['surface']),
          'prescription_number': _string(payload['prescription_number']),
          'status': _string(payload['status']) ?? 'active',
          'issued_at': _string(payload['issued_at']),
        });
      case DatabaseTables.clinicalPrescriptionItems:
        row.addAll({
          'clinical_prescription_uuid':
              _string(payload['clinical_prescription_uuid']) ?? '',
          'medication_name': _string(payload['medication_name']) ?? '',
        });
      case DatabaseTables.clinicalNotes:
        row.addAll({
          'patient_uuid': _string(payload['patient_uuid']) ?? '',
          'tooth_number': _string(payload['tooth_number']),
          'surface': _string(payload['surface']),
          'note_type': _string(payload['note_type']) ?? 'clinical',
          'title': _string(payload['title']),
        });
      case DatabaseTables.consentTemplates:
        row.addAll({
          'code': _string(payload['code']) ?? '',
          'title': _string(payload['title']) ?? '',
          'version_label': _string(payload['version']) ?? '1.0',
          'is_active': _bool(payload['is_active'], fallback: true) ? 1 : 0,
        });
      case DatabaseTables.patientConsents:
        row.addAll({
          'patient_uuid': _string(payload['patient_uuid']) ?? '',
          'consent_template_uuid': _string(payload['consent_template_uuid']),
          'template_code': _string(payload['template_code']),
          'title': _string(payload['title']) ?? '',
          'status': _string(payload['status']) ?? 'draft',
          'signed_at': _string(payload['signed_at']),
          'revoked_at': _string(payload['revoked_at']),
        });
      case DatabaseTables.treatmentPlans:
        row.addAll({
          'patient_uuid': _string(payload['patient_uuid']) ?? '',
          'doctor_id': _int(payload['doctor_id']),
          'branch_id': _int(payload['branch_id']),
          'plan_number': _string(payload['plan_number']),
          'title': _string(payload['title']) ?? '',
          'status': _string(payload['status']) ?? 'draft',
          'approval_status': _string(payload['approval_status']) ?? 'draft',
          'estimated_total': _double(payload['estimated_total']),
          'progress_percent': _int(payload['progress_percent']) ?? 0,
        });
      case DatabaseTables.treatmentPlanStages:
        row.addAll({
          'treatment_plan_uuid': _string(payload['treatment_plan_uuid']) ?? '',
          'name': _string(payload['name']) ?? 'Treatment',
          'sequence': _int(payload['sequence']) ?? 1,
          'status': _string(payload['status']) ?? 'planned',
        });
      case DatabaseTables.treatmentPlanItems:
        row.addAll({
          'treatment_plan_uuid': _string(payload['treatment_plan_uuid']) ?? '',
          'stage_uuid': _string(payload['stage_uuid']),
          'patient_uuid': _string(payload['patient_uuid']) ?? '',
          'tooth_number': _string(payload['tooth_number']),
          'visit_uuid': _string(payload['visit_uuid']),
          'status': _string(payload['status']) ?? 'planned',
          'estimated_total': _double(payload['estimated_total']),
        });
      case DatabaseTables.invoices:
        row.addAll({
          'id': _int(payload['id']),
          'patient_uuid': _string(payload['patient_uuid']) ?? '',
          'patient_id': _int(payload['patient_id']),
          'patient_name': _string(payload['patient_name']),
          'visit_id': _int(payload['visit_id']),
          'visit_uuid': _string(payload['visit_uuid']),
          'doctor_id': _int(payload['doctor_id']),
          'branch_id': _int(payload['branch_id']),
          'invoice_number': _string(payload['invoice_number']),
          'invoice_date': _string(payload['invoice_date']) ?? updatedAt,
          'due_date': _string(payload['due_date']),
          'subtotal': _double(payload['subtotal']),
          'discount_type': _string(payload['discount_type']),
          'discount_value': _double(payload['discount_value']),
          'tax_value': _double(payload['tax_value']),
          'total': _double(payload['total']),
          'paid_amount': _double(payload['paid_amount']),
          'remaining_amount': _double(payload['remaining_amount']),
          'status': _string(payload['status']) ?? 'unpaid',
          'notes': _string(payload['notes']),
        });
      case DatabaseTables.invoiceItems:
        row.addAll({
          'id': _int(payload['id']),
          'invoice_uuid': _string(payload['invoice_uuid']) ?? '',
          'service_id': _int(payload['service_id']),
          'treatment_plan_item_id': _int(payload['treatment_plan_item_id']),
          'visit_id': _int(payload['visit_id']),
          'visit_uuid': _string(payload['visit_uuid']),
          'tooth_number': _string(payload['tooth_number']),
          'surface': _string(payload['surface']),
          'description': _string(payload['description']) ?? '',
          'quantity': _double(payload['quantity'], fallback: 1),
          'unit_price': _double(payload['unit_price']),
          'discount_value': _double(payload['discount_value']),
          'tax_value': _double(payload['tax_value']),
          'total': _double(payload['total']),
        });
      case DatabaseTables.payments:
        row.addAll({
          'id': _int(payload['id']),
          'patient_uuid': _string(payload['patient_uuid']) ?? '',
          'patient_id': _int(payload['patient_id']),
          'patient_name': _string(payload['patient_name']),
          'invoice_id': _int(payload['invoice_id']),
          'invoice_uuid': _string(payload['invoice_uuid']),
          'invoice_number': _string(payload['invoice_number']),
          'refunded_payment_id': _int(payload['refunded_payment_id']),
          'refunded_payment_uuid': _string(payload['refunded_payment_uuid']),
          'branch_id': _int(payload['branch_id']),
          'cashbox_id': _int(payload['cashbox_id']),
          'cashbox_uuid': _string(payload['cashbox_uuid']),
          'bank_account_id': _int(payload['bank_account_id']),
          'bank_account_uuid': _string(payload['bank_account_uuid']),
          'amount': _double(payload['amount']),
          'payment_method': _string(payload['payment_method']) ?? 'cash',
          'payment_date': _string(payload['payment_date']) ?? updatedAt,
          'is_refund': _bool(payload['is_refund']) ? 1 : 0,
          'reference_number': _string(payload['reference_number']),
          'notes': _string(payload['notes']),
        });
      case DatabaseTables.notifications:
        row.addAll({
          'type': _string(payload['type']) ?? 'system.info',
          'category': _string(payload['category']) ?? 'system',
          'priority': _string(payload['priority']) ?? 'normal',
          'status': _string(payload['status']) ?? 'delivered',
          'channel': _string(payload['channel']) ?? 'in_app',
          'title': _string(payload['title']) ?? '',
          'body': _string(payload['body']),
          'actor_name': _string(payload['actor_name']),
          'action_url': _string(payload['action_url']),
          'source_type': _string(payload['source_type']),
          'source_id': _string(payload['source_id']),
          'scheduled_for': _string(payload['scheduled_for']),
          'delivered_at': _string(payload['delivered_at']),
          'read_at': _string(payload['read_at']),
          'dismissed_at': _string(payload['dismissed_at']),
          'expires_at': _string(payload['expires_at']),
          'push_ready': _bool(payload['push_ready']) ? 1 : 0,
        });
      case DatabaseTables.suppliers:
        row.addAll({
          'id': _int(payload['id']),
          'name': _string(payload['name']) ?? '',
          'phone': _string(payload['phone']),
          'email': _string(payload['email']),
          'status': _string(payload['status']) ?? 'active',
          'current_balance': _double(payload['current_balance']),
        });
      case DatabaseTables.inventoryItems:
        row.addAll({
          'id': _int(payload['id']),
          'name': _string(payload['name']) ?? '',
          'category_id': _int(payload['category_id']),
          'supplier_uuid': _string(payload['supplier_uuid']),
          'sku': _string(payload['sku']),
          'barcode': _string(payload['barcode']),
          'unit': _string(payload['unit']) ?? 'piece',
          'quantity_on_hand': _double(payload['quantity_on_hand']),
          'minimum_quantity': _double(payload['minimum_quantity']),
          'expiry_date': _string(payload['expiry_date']),
          'branch_id': _int(payload['branch_id']),
          'status': _string(payload['status']) ?? 'active',
          'is_low_stock': _bool(payload['is_low_stock']) ? 1 : 0,
          'is_expiring_soon': _bool(payload['is_expiring_soon']) ? 1 : 0,
        });
      case DatabaseTables.inventoryMovements:
        row.addAll({
          'inventory_item_uuid': _string(payload['inventory_item_uuid']) ?? '',
          'type': _string(payload['type']) ?? '',
          'quantity': _double(payload['quantity']),
          'balance_after': _double(payload['balance_after']),
          'occurred_at': _string(payload['occurred_at']) ?? updatedAt,
        });
      case DatabaseTables.purchases:
        row.addAll({
          'supplier_uuid': _string(payload['supplier_uuid']),
          'branch_id': _int(payload['branch_id']),
          'purchase_number': _string(payload['purchase_number']),
          'purchase_date': _string(payload['purchase_date']) ?? updatedAt,
          'total': _double(payload['total']),
          'paid_amount': _double(payload['paid_amount']),
          'remaining_amount': _double(payload['remaining_amount']),
          'status': _string(payload['status']) ?? 'unpaid',
        });
      case DatabaseTables.purchaseItems:
        row.addAll({
          'purchase_uuid': _string(payload['purchase_uuid']) ?? '',
          'inventory_item_uuid': _string(payload['inventory_item_uuid']),
          'description': _string(payload['description']) ?? '',
          'quantity': _double(payload['quantity']),
          'unit_price': _double(payload['unit_price']),
          'total': _double(payload['total']),
        });
      case DatabaseTables.assets:
        row.addAll({
          'id': _int(payload['id']),
          'branch_id': _int(payload['branch_id']),
          'category_code': _string(payload['category_code']),
          'name': _string(payload['name']) ?? '',
          'serial_number': _string(payload['serial_number']),
          'supplier_uuid': _string(payload['supplier_uuid']),
          'location': _string(payload['location']),
          'status': _string(payload['status']) ?? 'active',
          'purchase_date': _string(payload['purchase_date']),
          'purchase_price': _double(payload['purchase_price']),
        });
      case DatabaseTables.assetMaintenance:
        row.addAll({
          'asset_uuid': _string(payload['asset_uuid']) ?? '',
          'scheduled_date': _string(payload['scheduled_date']) ?? updatedAt,
          'completed_date': _string(payload['completed_date']),
          'cost': _double(payload['cost']),
          'status': _string(payload['status']) ?? 'scheduled',
        });
      case DatabaseTables.doctors:
        row.addAll({
          'id': _int(payload['id']),
          'name': _string(payload['name']) ?? '',
          'specialty': _string(payload['specialty']),
          'phone': _string(payload['phone']),
          'email': _string(payload['email']),
          'status': _string(payload['status']) ?? 'active',
        });
      case DatabaseTables.employees:
        row.addAll({
          'id': _int(payload['id']),
          'name': _string(payload['name']) ?? '',
          'phone': _string(payload['phone']),
          'email': _string(payload['email']),
          'job_title': _string(payload['job_title']),
          'branch_id': _int(payload['branch_id']),
          'status': _string(payload['status']) ?? 'active',
        });
      case DatabaseTables.employeeAttendance:
        row.addAll({
          'employee_uuid': _string(payload['employee_uuid']) ?? '',
          'employee_name': _string(payload['employee_name']),
          'attendance_date': _string(payload['attendance_date']) ?? updatedAt,
          'check_in': _string(payload['check_in']),
          'check_out': _string(payload['check_out']),
          'status': _string(payload['status']) ?? 'present',
        });
      case DatabaseTables.employeeLeaves:
        row.addAll({
          'employee_uuid': _string(payload['employee_uuid']) ?? '',
          'employee_name': _string(payload['employee_name']),
          'start_date': _string(payload['start_date']) ?? updatedAt,
          'end_date': _string(payload['end_date']) ?? updatedAt,
          'type': _string(payload['type']) ?? 'annual',
          'status': _string(payload['status']) ?? 'pending',
          'notes': _string(payload['notes']),
        });
      case DatabaseTables.payrolls:
        row.addAll({
          'year': _int(payload['year']) ?? 0,
          'month': _int(payload['month']) ?? 0,
          'gross_total': _double(payload['gross_total']),
          'deductions_total': _double(payload['deductions_total']),
          'advances_total': _double(payload['advances_total']),
          'net_total': _double(payload['net_total']),
          'status': _string(payload['status']) ?? 'draft',
        });
      case DatabaseTables.doctorCommissions:
        row.addAll({
          'doctor_uuid': _string(payload['doctor_uuid']),
          'doctor_name': _string(payload['doctor_name']) ?? '',
          'revenue_amount': _double(payload['revenue_amount']),
          'commission_amount': _double(payload['commission_amount']),
          'status': _string(payload['status']) ?? 'due',
        });
      case DatabaseTables.reportExports:
        row.addAll({
          'report': _string(payload['report']) ?? '',
          'format': _string(payload['format']) ?? '',
          'status': _string(payload['status']) ?? '',
          'filename': _string(payload['filename']),
          'size_bytes': _int(payload['size_bytes']) ?? 0,
          'completed_at': _string(payload['completed_at']),
        });
      case DatabaseTables.scheduledReports:
        row.addAll({
          'name': _string(payload['name']) ?? '',
          'report': _string(payload['report']) ?? '',
          'format': _string(payload['format']) ?? 'pdf',
          'enabled': _bool(payload['enabled'], fallback: true) ? 1 : 0,
          'frequency': _string(payload['frequency']) ?? 'weekly',
          'time_of_day': _string(payload['time_of_day']) ?? '07:00',
          'timezone': _string(payload['timezone']) ?? 'UTC',
        });
      case DatabaseTables.backupRuns:
        row.addAll({
          'type': _string(payload['type']) ?? '',
          'status': _string(payload['status']) ?? '',
          'storage_disk': _string(payload['storage_disk']) ?? 'local',
          'filename': _string(payload['filename']),
          'size_bytes': _int(payload['size_bytes']) ?? 0,
          'completed_at': _string(payload['completed_at']),
        });
      case DatabaseTables.backupSchedules:
        row.addAll({
          'name': _string(payload['name']) ?? '',
          'enabled': _bool(payload['enabled'], fallback: true) ? 1 : 0,
          'frequency': _string(payload['frequency']) ?? 'daily',
          'time_of_day': _string(payload['time_of_day']) ?? '02:00',
          'timezone': _string(payload['timezone']) ?? 'UTC',
          'target_disk': _string(payload['target_disk']) ?? 'local',
        });
    }

    return row;
  }

  String? _string(Object? value) {
    if (value == null) {
      return null;
    }
    final text = value.toString();
    return text.isEmpty ? null : text;
  }

  int? _int(Object? value) {
    if (value is int) {
      return value;
    }
    return int.tryParse(value?.toString() ?? '');
  }

  double _double(Object? value, {double fallback = 0}) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  bool _bool(Object? value, {bool fallback = false}) {
    if (value is bool) {
      return value;
    }
    if (value == null) {
      return fallback;
    }
    return value.toString() == '1' || value.toString().toLowerCase() == 'true';
  }

  DateTime? _date(Object? value) {
    return DateTime.tryParse(value?.toString() ?? '');
  }
}

class _TableConfig {
  const _TableConfig({
    required this.entityTable,
    this.relations = const {},
    this.hasConflictPayload = false,
  });

  final String entityTable;
  final Map<String, String> relations;
  final bool hasConflictPayload;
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

const _tableConfigs = {
  DatabaseTables.enterpriseSettings: _TableConfig(
    entityTable: DatabaseTables.enterpriseSettings,
    relations: {'user_uuid': 'users'},
    hasConflictPayload: true,
  ),
  DatabaseTables.patients: _TableConfig(entityTable: DatabaseTables.patients),
  DatabaseTables.patientTags: _TableConfig(
    entityTable: DatabaseTables.patientTags,
  ),
  DatabaseTables.appointments: _TableConfig(
    entityTable: DatabaseTables.appointments,
    relations: {'patient_uuid': DatabaseTables.patients},
    hasConflictPayload: true,
  ),
  DatabaseTables.visits: _TableConfig(
    entityTable: DatabaseTables.visits,
    relations: {
      'patient_uuid': DatabaseTables.patients,
      'appointment_uuid': DatabaseTables.appointments,
    },
    hasConflictPayload: true,
  ),
  DatabaseTables.dentalChartItems: _TableConfig(
    entityTable: DatabaseTables.dentalChartItems,
    relations: {'patient_uuid': DatabaseTables.patients},
    hasConflictPayload: true,
  ),
  DatabaseTables.dentalChartItemSurfaces: _TableConfig(
    entityTable: DatabaseTables.dentalChartItemSurfaces,
    relations: {'dental_chart_item_uuid': DatabaseTables.dentalChartItems},
  ),
  DatabaseTables.toothEvents: _TableConfig(
    entityTable: DatabaseTables.toothEvents,
    relations: {'patient_uuid': DatabaseTables.patients},
  ),
  DatabaseTables.clinicalAttachments: _TableConfig(
    entityTable: DatabaseTables.clinicalAttachments,
    relations: {'patient_uuid': DatabaseTables.patients},
  ),
  DatabaseTables.clinicalLabCases: _TableConfig(
    entityTable: DatabaseTables.clinicalLabCases,
    relations: {'patient_uuid': DatabaseTables.patients},
  ),
  DatabaseTables.clinicalPrescriptions: _TableConfig(
    entityTable: DatabaseTables.clinicalPrescriptions,
    relations: {'patient_uuid': DatabaseTables.patients},
  ),
  DatabaseTables.clinicalPrescriptionItems: _TableConfig(
    entityTable: DatabaseTables.clinicalPrescriptionItems,
    relations: {
      'clinical_prescription_uuid': DatabaseTables.clinicalPrescriptions,
    },
  ),
  DatabaseTables.clinicalNotes: _TableConfig(
    entityTable: DatabaseTables.clinicalNotes,
    relations: {'patient_uuid': DatabaseTables.patients},
  ),
  DatabaseTables.consentTemplates: _TableConfig(
    entityTable: DatabaseTables.consentTemplates,
    hasConflictPayload: true,
  ),
  DatabaseTables.patientConsents: _TableConfig(
    entityTable: DatabaseTables.patientConsents,
    relations: {
      'patient_uuid': DatabaseTables.patients,
      'consent_template_uuid': DatabaseTables.consentTemplates,
    },
    hasConflictPayload: true,
  ),
  DatabaseTables.treatmentPlans: _TableConfig(
    entityTable: DatabaseTables.treatmentPlans,
    relations: {'patient_uuid': DatabaseTables.patients},
    hasConflictPayload: true,
  ),
  DatabaseTables.treatmentPlanStages: _TableConfig(
    entityTable: DatabaseTables.treatmentPlanStages,
    relations: {'treatment_plan_uuid': DatabaseTables.treatmentPlans},
  ),
  DatabaseTables.treatmentPlanItems: _TableConfig(
    entityTable: DatabaseTables.treatmentPlanItems,
    relations: {
      'treatment_plan_uuid': DatabaseTables.treatmentPlans,
      'stage_uuid': DatabaseTables.treatmentPlanStages,
      'patient_uuid': DatabaseTables.patients,
      'visit_uuid': DatabaseTables.visits,
    },
  ),
  DatabaseTables.invoices: _TableConfig(
    entityTable: DatabaseTables.invoices,
    relations: {
      'patient_uuid': DatabaseTables.patients,
      'visit_uuid': DatabaseTables.visits,
    },
    hasConflictPayload: true,
  ),
  DatabaseTables.invoiceItems: _TableConfig(
    entityTable: DatabaseTables.invoiceItems,
    relations: {
      'invoice_uuid': DatabaseTables.invoices,
      'visit_uuid': DatabaseTables.visits,
    },
  ),
  DatabaseTables.payments: _TableConfig(
    entityTable: DatabaseTables.payments,
    relations: {
      'patient_uuid': DatabaseTables.patients,
      'invoice_uuid': DatabaseTables.invoices,
      'refunded_payment_uuid': DatabaseTables.payments,
    },
    hasConflictPayload: true,
  ),
  DatabaseTables.notifications: _TableConfig(
    entityTable: DatabaseTables.notifications,
    hasConflictPayload: true,
  ),
  DatabaseTables.suppliers: _TableConfig(
    entityTable: DatabaseTables.suppliers,
    hasConflictPayload: true,
  ),
  DatabaseTables.inventoryItems: _TableConfig(
    entityTable: DatabaseTables.inventoryItems,
    relations: {'supplier_uuid': DatabaseTables.suppliers},
    hasConflictPayload: true,
  ),
  DatabaseTables.inventoryMovements: _TableConfig(
    entityTable: DatabaseTables.inventoryMovements,
    relations: {'inventory_item_uuid': DatabaseTables.inventoryItems},
  ),
  DatabaseTables.purchases: _TableConfig(
    entityTable: DatabaseTables.purchases,
    relations: {'supplier_uuid': DatabaseTables.suppliers},
    hasConflictPayload: true,
  ),
  DatabaseTables.purchaseItems: _TableConfig(
    entityTable: DatabaseTables.purchaseItems,
    relations: {
      'purchase_uuid': DatabaseTables.purchases,
      'inventory_item_uuid': DatabaseTables.inventoryItems,
    },
  ),
  DatabaseTables.supplierPayments: _TableConfig(
    entityTable: DatabaseTables.supplierPayments,
    relations: {
      'supplier_uuid': DatabaseTables.suppliers,
      'purchase_uuid': DatabaseTables.purchases,
    },
    hasConflictPayload: true,
  ),
  DatabaseTables.assets: _TableConfig(
    entityTable: DatabaseTables.assets,
    relations: {'supplier_uuid': DatabaseTables.suppliers},
    hasConflictPayload: true,
  ),
  DatabaseTables.assetMaintenance: _TableConfig(
    entityTable: DatabaseTables.assetMaintenance,
    relations: {'asset_uuid': DatabaseTables.assets},
  ),
  DatabaseTables.doctors: _TableConfig(
    entityTable: DatabaseTables.doctors,
    hasConflictPayload: true,
  ),
  DatabaseTables.employees: _TableConfig(
    entityTable: DatabaseTables.employees,
    hasConflictPayload: true,
  ),
  DatabaseTables.employeeAttendance: _TableConfig(
    entityTable: DatabaseTables.employeeAttendance,
    relations: {'employee_uuid': DatabaseTables.employees},
    hasConflictPayload: true,
  ),
  DatabaseTables.employeeLeaves: _TableConfig(
    entityTable: DatabaseTables.employeeLeaves,
    relations: {'employee_uuid': DatabaseTables.employees},
    hasConflictPayload: true,
  ),
  DatabaseTables.payrolls: _TableConfig(
    entityTable: DatabaseTables.payrolls,
    hasConflictPayload: true,
  ),
  DatabaseTables.doctorCommissions: _TableConfig(
    entityTable: DatabaseTables.doctorCommissions,
    relations: {'doctor_uuid': DatabaseTables.doctors},
  ),
  DatabaseTables.reportExports: _TableConfig(
    entityTable: DatabaseTables.reportExports,
  ),
  DatabaseTables.scheduledReports: _TableConfig(
    entityTable: DatabaseTables.scheduledReports,
    hasConflictPayload: true,
  ),
  DatabaseTables.backupRuns: _TableConfig(
    entityTable: DatabaseTables.backupRuns,
  ),
  DatabaseTables.backupSchedules: _TableConfig(
    entityTable: DatabaseTables.backupSchedules,
    hasConflictPayload: true,
  ),
};
