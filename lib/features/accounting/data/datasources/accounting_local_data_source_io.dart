import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/database.dart';
import '../models/bank_account_model.dart';
import '../models/cashbox_model.dart';
import '../models/expense_model.dart';
import '../models/finance_filters.dart';
import '../models/finance_sync_status.dart';
import '../models/invoice_item_model.dart';
import '../models/invoice_model.dart';
import '../models/payment_model.dart';

class AccountingLocalDataSource {
  AccountingLocalDataSource({AppDatabase? database, SyncOutboxDao? outbox})
    : _database = database ?? AppDatabase.instance,
      _outbox =
          outbox ?? SyncOutboxDao(database: database ?? AppDatabase.instance);

  final AppDatabase _database;
  final SyncOutboxDao _outbox;
  final Map<String, ExpenseModel> _expenses = {};
  final Map<String, CashboxModel> _cashboxes = {};
  final Map<String, BankAccountModel> _bankAccounts = {};
  static const _uuid = Uuid();

  Future<List<InvoiceModel>> invoices(FinanceFilters filters) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.invoices,
      where: 'deleted_at IS NULL',
      orderBy: 'invoice_date DESC',
    );
    final invoices = <InvoiceModel>[];
    for (final row in rows) {
      invoices.add(await _invoiceFromRow(db, row));
    }
    final filtered = invoices.where((invoice) {
      final matchesPatient =
          filters.patientUuid == null ||
          invoice.patientUuid == filters.patientUuid;
      final matchesVisit =
          filters.visitUuid == null || invoice.visitUuid == filters.visitUuid;
      final matchesDoctor =
          filters.doctorId == null || invoice.doctorId == filters.doctorId;
      final matchesBranch =
          filters.branchId == null || invoice.branchId == filters.branchId;
      final matchesStatus =
          filters.status == null || invoice.status == filters.status;
      final inRange =
          !filters.includeDateRange ||
          (!invoice.invoiceDate.isBefore(filters.from) &&
              invoice.invoiceDate.isBefore(filters.to));
      return matchesPatient &&
          matchesVisit &&
          matchesDoctor &&
          matchesBranch &&
          matchesStatus &&
          inRange;
    }).toList();
    filtered.sort((a, b) => b.invoiceDate.compareTo(a.invoiceDate));
    return filtered;
  }

  Future<InvoiceModel?> invoice(String uuid) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.invoices,
      where: 'uuid = ? AND deleted_at IS NULL',
      whereArgs: [uuid],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return _invoiceFromRow(db, rows.first);
  }

  Future<void> upsertInvoices(List<InvoiceModel> invoices) async {
    if (invoices.isEmpty) {
      return;
    }
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      for (final invoice in invoices) {
        await _upsertInvoiceTxn(txn, invoice, deviceId: deviceId);
      }
    });
  }

  Future<void> upsertInvoice(InvoiceModel invoice) async {
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      await _upsertInvoiceTxn(txn, invoice, deviceId: deviceId);
    });
  }

  Future<InvoiceModel> createPendingInvoice(InvoiceModel invoice) async {
    final local = invoice.copyWith(
      syncStatus: FinanceSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    await _saveInvoice(local, operation: 'create');
    return local;
  }

  Future<InvoiceModel> updatePendingInvoice(InvoiceModel invoice) async {
    final local = invoice.copyWith(
      syncStatus: FinanceSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    await _saveInvoice(local, operation: 'update');
    return local;
  }

  Future<InvoiceModel> markInvoiceConflict(
    InvoiceModel invoice,
    Map<String, dynamic> serverItem,
  ) async {
    final local = invoice.copyWith(
      syncStatus: FinanceSyncStatus.conflict,
      serverConflict: serverItem,
      updatedAt: DateTime.now(),
    );
    await _saveInvoice(local);
    return local;
  }

  Future<void> deletePendingInvoice(InvoiceModel invoice) async {
    final local = invoice.copyWith(
      syncStatus: FinanceSyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
    await _saveInvoice(local, deletedAt: DateTime.now(), operation: 'delete');
  }

  Future<void> deleteInvoice(String uuid) async {
    final db = await _database.database;
    await db.delete(
      DatabaseTables.invoiceItems,
      where: 'invoice_uuid = ?',
      whereArgs: [uuid],
    );
    await db.delete(
      DatabaseTables.invoices,
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
  }

  Future<List<PaymentModel>> payments(FinanceFilters filters) async {
    final db = await _database.database;
    final rows = await db.query(
      DatabaseTables.payments,
      where: 'deleted_at IS NULL',
      orderBy: 'payment_date DESC',
    );
    final invoiceVisits = await _invoiceVisitMap(db);
    final payments = rows.map(_paymentFromRow).where((payment) {
      final matchesPatient =
          filters.patientUuid == null ||
          payment.patientUuid == filters.patientUuid;
      final matchesVisit =
          filters.visitUuid == null ||
          invoiceVisits[payment.invoiceUuid] == filters.visitUuid;
      final matchesMethod =
          filters.paymentMethod == null ||
          payment.paymentMethod == filters.paymentMethod;
      final matchesBranch =
          filters.branchId == null || payment.branchId == filters.branchId;
      final inRange =
          !filters.includeDateRange ||
          (!payment.paymentDate.isBefore(filters.from) &&
              payment.paymentDate.isBefore(filters.to));
      return matchesPatient &&
          matchesVisit &&
          matchesMethod &&
          matchesBranch &&
          inRange;
    }).toList();
    payments.sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
    return payments;
  }

  Future<void> upsertPayments(List<PaymentModel> payments) async {
    if (payments.isEmpty) {
      return;
    }
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      for (final payment in payments) {
        await _upsertPaymentTxn(txn, payment, deviceId: deviceId);
      }
    });
  }

  Future<void> upsertPayment(PaymentModel payment) async {
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      await _upsertPaymentTxn(txn, payment, deviceId: deviceId);
    });
  }

  Future<void> deletePayment(String uuid) async {
    final db = await _database.database;
    await db.delete(
      DatabaseTables.payments,
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
  }

  Future<PaymentModel> markPaymentConflict(
    PaymentModel payment,
    Map<String, dynamic> serverItem,
  ) async {
    final local = payment.copyWith(
      syncStatus: FinanceSyncStatus.conflict,
      serverConflict: serverItem,
      updatedAt: DateTime.now(),
    );
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      await _upsertPaymentTxn(txn, local, deviceId: deviceId, force: true);
    });
    return local;
  }

  Future<PaymentModel> createPendingPayment(PaymentModel payment) async {
    final local = payment.copyWith(
      syncStatus: FinanceSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      await _upsertPaymentTxn(txn, local, deviceId: deviceId, force: true);
      await _applyPaymentToCachedInvoice(txn, local, deviceId: deviceId);
      await _enqueuePaymentTxn(txn, local, operation: 'create');
    });
    return local;
  }

  Future<PaymentModel> updatePendingPayment(PaymentModel payment) async {
    final local = payment.copyWith(
      syncStatus: FinanceSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      final existing = await _rowByUuid(
        txn,
        DatabaseTables.payments,
        local.uuid,
      );
      final oldInvoiceUuid = existing == null
          ? null
          : _paymentFromRow(existing).invoiceUuid;
      await _upsertPaymentTxn(txn, local, deviceId: deviceId, force: true);
      await _recalculateCachedInvoicePaymentStatus(txn, oldInvoiceUuid);
      await _recalculateCachedInvoicePaymentStatus(txn, local.invoiceUuid);
      await _enqueuePaymentTxn(txn, local, operation: 'update');
    });
    return local;
  }

  Future<void> deletePendingPayment(PaymentModel payment) async {
    final local = payment.copyWith(
      syncStatus: FinanceSyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      final existing = await _rowByUuid(
        txn,
        DatabaseTables.payments,
        local.uuid,
      );
      final oldInvoiceUuid = existing == null
          ? local.invoiceUuid
          : _paymentFromRow(existing).invoiceUuid;
      await _upsertPaymentTxn(
        txn,
        local,
        deviceId: deviceId,
        deletedAt: DateTime.now(),
        force: true,
      );
      await _recalculateCachedInvoicePaymentStatus(txn, oldInvoiceUuid);
      await _recalculateCachedInvoicePaymentStatus(txn, local.invoiceUuid);
      await _enqueuePaymentTxn(txn, local, operation: 'delete');
    });
  }

  Future<List<ExpenseModel>> expenses(FinanceFilters filters) async {
    final rows = _expenses.values.where((expense) {
      final matchesMethod =
          filters.paymentMethod == null ||
          expense.paymentMethod == filters.paymentMethod;
      final matchesCategory =
          filters.category == null ||
          expense.expenseCategoryCode == filters.category;
      final matchesBranch =
          filters.branchId == null || expense.branchId == filters.branchId;
      final inRange =
          !expense.expenseDate.isBefore(filters.from) &&
          expense.expenseDate.isBefore(filters.to);
      return matchesMethod && matchesCategory && matchesBranch && inRange;
    }).toList();
    rows.sort((a, b) => b.expenseDate.compareTo(a.expenseDate));
    return rows;
  }

  Future<void> upsertExpenses(List<ExpenseModel> expenses) async {
    for (final expense in expenses) {
      _expenses[expense.uuid] = expense;
    }
  }

  Future<ExpenseModel> createPendingExpense(ExpenseModel expense) async {
    final local = expense.copyWith(
      syncStatus: FinanceSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    _expenses[local.uuid] = local;
    return local;
  }

  Future<List<CashboxModel>> cashboxes() async => _cashboxes.values.toList();

  Future<void> upsertCashboxes(List<CashboxModel> cashboxes) async {
    for (final cashbox in cashboxes) {
      _cashboxes[cashbox.uuid] = cashbox;
    }
  }

  Future<List<BankAccountModel>> bankAccounts() async =>
      _bankAccounts.values.toList();

  Future<void> upsertBankAccounts(List<BankAccountModel> accounts) async {
    for (final account in accounts) {
      _bankAccounts[account.uuid] = account;
    }
  }

  Future<void> _saveInvoice(
    InvoiceModel invoice, {
    DateTime? deletedAt,
    String? operation,
  }) async {
    final deviceId = await _database.deviceId();
    await _database.transaction((txn) async {
      await _upsertInvoiceTxn(
        txn,
        invoice,
        deviceId: deviceId,
        deletedAt: deletedAt,
        force: true,
      );
      if (operation != null) {
        await _enqueueInvoiceTxn(txn, invoice, operation: operation);
      }
    });
  }

  Future<void> _enqueueInvoiceTxn(
    DatabaseExecutor txn,
    InvoiceModel invoice, {
    required String operation,
  }) {
    return _outbox.enqueue(
      entityTable: DatabaseTables.invoices,
      entityUuid: invoice.uuid,
      operation: operation,
      payload: {
        'uuid': invoice.uuid,
        'invoice_number': invoice.invoiceNumber,
        ...invoice.toPayload(includeSyncVersion: true),
      },
      version: invoice.syncVersion,
      executor: txn,
    );
  }

  Future<void> _enqueuePaymentTxn(
    DatabaseExecutor txn,
    PaymentModel payment, {
    required String operation,
  }) {
    return _outbox.enqueue(
      entityTable: DatabaseTables.payments,
      entityUuid: payment.uuid,
      operation: operation,
      payload: {
        'uuid': payment.uuid,
        ...payment.toPayload(includeSyncVersion: true),
      },
      version: payment.syncVersion,
      executor: txn,
    );
  }

  Future<void> _upsertInvoiceTxn(
    DatabaseExecutor txn,
    InvoiceModel invoice, {
    required String deviceId,
    DateTime? deletedAt,
    bool force = false,
  }) async {
    if (invoice.uuid.isEmpty) {
      return;
    }
    final existing = await _rowByUuid(
      txn,
      DatabaseTables.invoices,
      invoice.uuid,
    );
    if (!force && _hasProtectedLocalState(existing)) {
      return;
    }
    await _ensureInvoiceEntities(txn, invoice);
    await txn.insert(
      DatabaseTables.invoices,
      _invoiceRow(invoice, deviceId: deviceId, deletedAt: deletedAt),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await txn.delete(
      DatabaseTables.invoiceItems,
      where: 'invoice_uuid = ?',
      whereArgs: [invoice.uuid],
    );
    for (var index = 0; index < invoice.items.length; index += 1) {
      await _upsertInvoiceItemTxn(
        txn,
        invoice.items[index],
        invoiceUuid: invoice.uuid,
        index: index,
        parentSyncStatus: invoice.syncStatus,
        deviceId: deviceId,
      );
    }
    if (invoice.payments.isNotEmpty) {
      for (final payment in invoice.payments) {
        await _upsertPaymentTxn(txn, payment, deviceId: deviceId);
      }
    }
  }

  Future<void> _upsertInvoiceItemTxn(
    DatabaseExecutor txn,
    InvoiceItemModel item, {
    required String invoiceUuid,
    required int index,
    required FinanceSyncStatus parentSyncStatus,
    required String deviceId,
  }) async {
    final itemUuid = _invoiceItemUuid(invoiceUuid, item, index);
    await EntityRegistryDao.ensure(
      txn,
      uuid: itemUuid,
      entityTable: DatabaseTables.invoiceItems,
    );
    await EntityRegistryDao.ensure(
      txn,
      uuid: invoiceUuid,
      entityTable: DatabaseTables.invoices,
    );
    final visitUuid = item.visitUuid;
    if (visitUuid != null && visitUuid.isNotEmpty) {
      await EntityRegistryDao.ensure(
        txn,
        uuid: visitUuid,
        entityTable: DatabaseTables.visits,
      );
    }
    final now = DateTime.now();
    await txn.insert(DatabaseTables.invoiceItems, {
      'uuid': itemUuid,
      'id': item.id,
      'invoice_uuid': invoiceUuid,
      'service_id': item.serviceId,
      'treatment_plan_item_id': item.treatmentPlanItemId,
      'visit_id': item.visitId,
      'visit_uuid': item.visitUuid,
      'clinical_lab_case_id': item.clinicalLabCaseId,
      'clinical_lab_case_uuid': item.clinicalLabCaseUuid,
      'has_lab_work': item.hasLabWork ? 1 : 0,
      'tooth_number': item.toothNumber,
      'surface': item.surface,
      'description': item.description,
      'quantity': item.quantity,
      'unit_price': item.unitPrice,
      'catalog_unit_price': item.catalogUnitPrice,
      'price_override_reason': item.priceOverrideReason,
      'discount_value': item.discountValue,
      'tax_value': item.taxValue,
      'total': item.total ?? item.calculatedTotal,
      'payload': jsonEncode(item.toJson()),
      'sync_status': parentSyncStatus.name,
      'version': 1,
      'last_synced_at': parentSyncStatus == FinanceSyncStatus.synced
          ? now.toIso8601String()
          : null,
      'deleted_at': null,
      'device_id': deviceId,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _upsertPaymentTxn(
    DatabaseExecutor txn,
    PaymentModel payment, {
    required String deviceId,
    DateTime? deletedAt,
    bool force = false,
  }) async {
    if (payment.uuid.isEmpty) {
      return;
    }
    final existing = await _rowByUuid(
      txn,
      DatabaseTables.payments,
      payment.uuid,
    );
    if (!force && _hasProtectedLocalState(existing)) {
      return;
    }
    await _ensurePaymentEntities(txn, payment);
    await txn.insert(
      DatabaseTables.payments,
      _paymentRow(payment, deviceId: deviceId, deletedAt: deletedAt),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _applyPaymentToCachedInvoice(
    DatabaseExecutor txn,
    PaymentModel payment, {
    required String deviceId,
  }) async {
    final invoiceUuid = payment.invoiceUuid;
    if (invoiceUuid == null || invoiceUuid.isEmpty) {
      return;
    }
    final row = await _rowByUuid(txn, DatabaseTables.invoices, invoiceUuid);
    if (row == null) {
      return;
    }
    final invoice = await _invoiceFromRow(txn, row);
    final paid = invoice.paidAmount + payment.amount;
    final remaining = (invoice.total - paid).clamp(0, double.infinity);
    final updated = invoice.copyWith(
      paidAmount: paid,
      remainingAmount: remaining.toDouble(),
      status: paid <= 0
          ? 'unpaid'
          : remaining <= 0
          ? 'paid'
          : 'partially_paid',
      syncStatus: invoice.syncStatus,
      updatedAt: DateTime.now(),
    );
    await _upsertInvoiceTxn(txn, updated, deviceId: deviceId, force: true);
  }

  Future<void> _recalculateCachedInvoicePaymentStatus(
    DatabaseExecutor txn,
    String? invoiceUuid,
  ) async {
    if (invoiceUuid == null || invoiceUuid.isEmpty) {
      return;
    }
    final row = await _rowByUuid(txn, DatabaseTables.invoices, invoiceUuid);
    if (row == null) {
      return;
    }
    final invoice = await _invoiceFromRow(txn, row);
    final rows = await txn.query(
      DatabaseTables.payments,
      where: 'invoice_uuid = ? AND deleted_at IS NULL',
      whereArgs: [invoiceUuid],
    );
    final paid = rows.fold<double>(0, (sum, row) {
      return sum + (double.tryParse(row['amount']?.toString() ?? '') ?? 0);
    });
    final remaining = (invoice.total - paid).clamp(0, double.infinity);
    final updated = invoice.copyWith(
      paidAmount: paid,
      remainingAmount: remaining.toDouble(),
      status: paid <= 0
          ? 'unpaid'
          : remaining <= 0
          ? 'paid'
          : 'partially_paid',
      syncStatus: invoice.syncStatus,
      updatedAt: DateTime.now(),
    );
    await _upsertInvoiceTxn(
      txn,
      updated,
      deviceId: await _database.deviceId(),
      force: true,
    );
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

  Future<void> _ensureInvoiceEntities(
    DatabaseExecutor txn,
    InvoiceModel invoice,
  ) async {
    await EntityRegistryDao.ensure(
      txn,
      uuid: invoice.uuid,
      entityTable: DatabaseTables.invoices,
    );
    await EntityRegistryDao.ensure(
      txn,
      uuid: invoice.patientUuid,
      entityTable: DatabaseTables.patients,
    );
    final visitUuid = invoice.visitUuid;
    if (visitUuid != null && visitUuid.isNotEmpty) {
      await EntityRegistryDao.ensure(
        txn,
        uuid: visitUuid,
        entityTable: DatabaseTables.visits,
      );
    }
  }

  Future<void> _ensurePaymentEntities(
    DatabaseExecutor txn,
    PaymentModel payment,
  ) async {
    await EntityRegistryDao.ensure(
      txn,
      uuid: payment.uuid,
      entityTable: DatabaseTables.payments,
    );
    await EntityRegistryDao.ensure(
      txn,
      uuid: payment.patientUuid,
      entityTable: DatabaseTables.patients,
    );
    final invoiceUuid = payment.invoiceUuid;
    if (invoiceUuid != null && invoiceUuid.isNotEmpty) {
      await EntityRegistryDao.ensure(
        txn,
        uuid: invoiceUuid,
        entityTable: DatabaseTables.invoices,
      );
    }
    final refundedPaymentUuid = payment.refundedPaymentUuid;
    if (refundedPaymentUuid != null && refundedPaymentUuid.isNotEmpty) {
      await EntityRegistryDao.ensure(
        txn,
        uuid: refundedPaymentUuid,
        entityTable: DatabaseTables.payments,
      );
    }
  }

  Map<String, Object?> _invoiceRow(
    InvoiceModel invoice, {
    required String deviceId,
    DateTime? deletedAt,
  }) {
    final now = DateTime.now();
    final isSynced = invoice.syncStatus == FinanceSyncStatus.synced;
    return {
      'uuid': invoice.uuid,
      'id': invoice.id,
      'patient_uuid': invoice.patientUuid,
      'patient_id': invoice.patientId,
      'patient_name': invoice.patientName,
      'visit_id': invoice.visitId,
      'visit_uuid': invoice.visitUuid,
      'doctor_id': invoice.doctorId,
      'branch_id': invoice.branchId,
      'invoice_number': invoice.invoiceNumber,
      'invoice_date': invoice.invoiceDate.toIso8601String(),
      'due_date': invoice.dueDate?.toIso8601String(),
      'subtotal': invoice.subtotal,
      'discount_type': invoice.discountType,
      'discount_value': invoice.discountValue,
      'tax_value': invoice.taxValue,
      'total': invoice.total,
      'paid_amount': invoice.paidAmount,
      'remaining_amount': invoice.remainingAmount,
      'status': invoice.status,
      'notes': invoice.notes,
      'payload': jsonEncode(invoice.toJson()),
      'conflict_payload': invoice.serverConflict == null
          ? null
          : jsonEncode(invoice.serverConflict),
      'sync_status': invoice.syncStatus.name,
      'version': invoice.syncVersion,
      'last_synced_at': isSynced ? now.toIso8601String() : null,
      'deleted_at': deletedAt?.toIso8601String(),
      'device_id': deviceId,
      'created_at': invoice.createdAt?.toIso8601String(),
      'updated_at': (invoice.updatedAt ?? now).toIso8601String(),
    };
  }

  Map<String, Object?> _paymentRow(
    PaymentModel payment, {
    required String deviceId,
    DateTime? deletedAt,
  }) {
    final now = DateTime.now();
    final isSynced = payment.syncStatus == FinanceSyncStatus.synced;
    return {
      'uuid': payment.uuid,
      'id': payment.id,
      'patient_uuid': payment.patientUuid,
      'patient_id': payment.patientId,
      'patient_name': payment.patientName,
      'invoice_id': payment.invoiceId,
      'invoice_uuid': payment.invoiceUuid,
      'invoice_number': payment.invoiceNumber,
      'refunded_payment_id': payment.refundedPaymentId,
      'refunded_payment_uuid': payment.refundedPaymentUuid,
      'branch_id': payment.branchId,
      'cashbox_id': payment.cashboxId,
      'cashbox_uuid': payment.cashboxUuid,
      'bank_account_id': payment.bankAccountId,
      'bank_account_uuid': payment.bankAccountUuid,
      'amount': payment.amount,
      'payment_method': payment.paymentMethod,
      'payment_date': payment.paymentDate.toIso8601String(),
      'is_refund': payment.isRefund ? 1 : 0,
      'reference_number': payment.referenceNumber,
      'notes': payment.notes,
      'payload': jsonEncode(payment.toJson()),
      'conflict_payload': payment.serverConflict == null
          ? null
          : jsonEncode(payment.serverConflict),
      'sync_status': payment.syncStatus.name,
      'version': payment.syncVersion,
      'last_synced_at': isSynced ? now.toIso8601String() : null,
      'deleted_at': deletedAt?.toIso8601String(),
      'device_id': deviceId,
      'created_at': payment.createdAt?.toIso8601String(),
      'updated_at': (payment.updatedAt ?? now).toIso8601String(),
    };
  }

  Future<InvoiceModel> _invoiceFromRow(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async {
    final payload =
        jsonDecode(row['payload']?.toString() ?? '{}') as Map<String, dynamic>;
    payload['sync_version'] =
        int.tryParse(row['version']?.toString() ?? '') ??
        payload['sync_version'];
    final conflictText = row['conflict_payload']?.toString();
    final uuid = row['uuid']?.toString() ?? payload['uuid']?.toString() ?? '';
    return InvoiceModel.fromJson(
      payload,
      syncStatus: FinanceSyncStatus.values.firstWhere(
        (status) => status.name == row['sync_status']?.toString(),
        orElse: () => FinanceSyncStatus.synced,
      ),
      serverConflict: conflictText == null || conflictText.isEmpty
          ? null
          : jsonDecode(conflictText) as Map<String, dynamic>,
    ).copyWith(
      items: await _invoiceItems(db, uuid),
      payments: await _invoicePayments(db, uuid),
    );
  }

  PaymentModel _paymentFromRow(Map<String, Object?> row) {
    final payload =
        jsonDecode(row['payload']?.toString() ?? '{}') as Map<String, dynamic>;
    payload['sync_version'] =
        int.tryParse(row['version']?.toString() ?? '') ??
        payload['sync_version'];
    final conflictText = row['conflict_payload']?.toString();
    return PaymentModel.fromJson(
      payload,
      syncStatus: FinanceSyncStatus.values.firstWhere(
        (status) => status.name == row['sync_status']?.toString(),
        orElse: () => FinanceSyncStatus.synced,
      ),
      serverConflict: conflictText == null || conflictText.isEmpty
          ? null
          : jsonDecode(conflictText) as Map<String, dynamic>,
    );
  }

  Future<List<InvoiceItemModel>> _invoiceItems(
    DatabaseExecutor db,
    String invoiceUuid,
  ) async {
    final rows = await db.query(
      DatabaseTables.invoiceItems,
      where: 'invoice_uuid = ? AND deleted_at IS NULL',
      whereArgs: [invoiceUuid],
      orderBy: 'id ASC, created_at ASC',
    );
    return [
      for (final row in rows)
        InvoiceItemModel.fromJson(
          jsonDecode(row['payload']?.toString() ?? '{}')
              as Map<String, dynamic>,
        ),
    ];
  }

  Future<List<PaymentModel>> _invoicePayments(
    DatabaseExecutor db,
    String invoiceUuid,
  ) async {
    final rows = await db.query(
      DatabaseTables.payments,
      where: 'invoice_uuid = ? AND deleted_at IS NULL',
      whereArgs: [invoiceUuid],
      orderBy: 'payment_date DESC',
    );
    return rows.map(_paymentFromRow).toList();
  }

  Future<Map<String, String?>> _invoiceVisitMap(DatabaseExecutor db) async {
    final rows = await db.query(
      DatabaseTables.invoices,
      columns: const ['uuid', 'visit_uuid'],
      where: 'deleted_at IS NULL',
    );
    return {
      for (final row in rows)
        row['uuid']?.toString() ?? '': row['visit_uuid']?.toString(),
    };
  }

  String _invoiceItemUuid(
    String invoiceUuid,
    InvoiceItemModel item,
    int index,
  ) {
    final id = item.id;
    if (id != null) {
      return '$invoiceUuid:item:$id';
    }
    final payload = item.toJson();
    final explicitUuid = payload['uuid']?.toString();
    if (explicitUuid != null && explicitUuid.isNotEmpty) {
      return explicitUuid;
    }
    if (invoiceUuid.startsWith('LOCAL-')) {
      return _uuid.v4();
    }
    return '$invoiceUuid:item:$index';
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
