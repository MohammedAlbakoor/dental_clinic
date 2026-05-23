import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/bank_account_model.dart';
import '../models/cashbox_model.dart';
import '../models/expense_model.dart';
import '../models/finance_filters.dart';
import '../models/finance_sync_status.dart';
import '../models/invoice_model.dart';
import '../models/payment_model.dart';

class AccountingLocalDataSource {
  static const _invoicesKey = 'dental_clinic.accounting.invoices';
  static const _paymentsKey = 'dental_clinic.accounting.payments';
  static const _expensesKey = 'dental_clinic.accounting.expenses';
  static const _cashboxesKey = 'dental_clinic.accounting.cashboxes';
  static const _bankAccountsKey = 'dental_clinic.accounting.bank_accounts';

  final Map<String, InvoiceModel> _invoices = {};
  final Map<String, PaymentModel> _payments = {};
  final Map<String, ExpenseModel> _expenses = {};
  final Map<String, CashboxModel> _cashboxes = {};
  final Map<String, BankAccountModel> _bankAccounts = {};
  bool _loaded = false;

  Future<List<InvoiceModel>> invoices(FinanceFilters filters) async {
    await _ensureLoaded();
    final rows = _invoices.values.where((invoice) {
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
    rows.sort((a, b) => b.invoiceDate.compareTo(a.invoiceDate));
    return rows;
  }

  Future<InvoiceModel?> invoice(String uuid) async {
    await _ensureLoaded();
    return _invoices[uuid];
  }

  Future<void> upsertInvoices(List<InvoiceModel> invoices) async {
    await _ensureLoaded();
    for (final invoice in invoices) {
      _invoices[invoice.uuid] = invoice;
    }
    await _saveInvoices();
  }

  Future<void> upsertInvoice(InvoiceModel invoice) async {
    await _ensureLoaded();
    _invoices[invoice.uuid] = invoice;
    await _saveInvoices();
  }

  Future<InvoiceModel> createPendingInvoice(InvoiceModel invoice) async {
    await _ensureLoaded();
    final local = invoice.copyWith(
      syncStatus: FinanceSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    _invoices[local.uuid] = local;
    await _saveInvoices();
    return local;
  }

  Future<InvoiceModel> updatePendingInvoice(InvoiceModel invoice) async {
    await _ensureLoaded();
    final local = invoice.copyWith(
      syncStatus: FinanceSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    _invoices[local.uuid] = local;
    await _saveInvoices();
    return local;
  }

  Future<InvoiceModel> markInvoiceConflict(
    InvoiceModel invoice,
    Map<String, dynamic> serverItem,
  ) async {
    await _ensureLoaded();
    final local = invoice.copyWith(
      syncStatus: FinanceSyncStatus.conflict,
      serverConflict: serverItem,
      updatedAt: DateTime.now(),
    );
    _invoices[local.uuid] = local;
    await _saveInvoices();
    return local;
  }

  Future<void> deletePendingInvoice(InvoiceModel invoice) async {
    await _ensureLoaded();
    _invoices[invoice.uuid] = invoice.copyWith(
      syncStatus: FinanceSyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
    await _saveInvoices();
  }

  Future<void> deleteInvoice(String uuid) async {
    await _ensureLoaded();
    _invoices.remove(uuid);
    await _saveInvoices();
  }

  Future<List<PaymentModel>> payments(FinanceFilters filters) async {
    await _ensureLoaded();
    final rows = _payments.values.where((payment) {
      final matchesPatient =
          filters.patientUuid == null ||
          payment.patientUuid == filters.patientUuid;
      final matchesVisit =
          filters.visitUuid == null ||
          _invoices[payment.invoiceUuid]?.visitUuid == filters.visitUuid;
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
    rows.sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
    return rows;
  }

  Future<void> upsertPayments(List<PaymentModel> payments) async {
    await _ensureLoaded();
    for (final payment in payments) {
      _payments[payment.uuid] = payment;
    }
    await _savePayments();
  }

  Future<void> upsertPayment(PaymentModel payment) async {
    await _ensureLoaded();
    _payments[payment.uuid] = payment;
    await _savePayments();
  }

  Future<void> deletePayment(String uuid) async {
    await _ensureLoaded();
    _payments.remove(uuid);
    await _savePayments();
  }

  Future<PaymentModel> markPaymentConflict(
    PaymentModel payment,
    Map<String, dynamic> serverItem,
  ) async {
    await _ensureLoaded();
    final local = payment.copyWith(
      syncStatus: FinanceSyncStatus.conflict,
      serverConflict: serverItem,
      updatedAt: DateTime.now(),
    );
    _payments[local.uuid] = local;
    await _savePayments();
    return local;
  }

  Future<PaymentModel> createPendingPayment(PaymentModel payment) async {
    await _ensureLoaded();
    final local = payment.copyWith(
      syncStatus: FinanceSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    _payments[local.uuid] = local;
    final invoiceUuid = local.invoiceUuid;
    if (invoiceUuid != null && _invoices.containsKey(invoiceUuid)) {
      final invoice = _invoices[invoiceUuid]!;
      final paid = invoice.paidAmount + local.amount;
      final remaining = (invoice.total - paid).clamp(0, double.infinity);
      _invoices[invoiceUuid] = invoice.copyWith(
        paidAmount: paid,
        remainingAmount: remaining.toDouble(),
        status: paid <= 0
            ? 'unpaid'
            : remaining <= 0
            ? 'paid'
            : 'partially_paid',
        syncStatus: invoice.syncStatus,
      );
    }
    await _saveInvoices();
    await _savePayments();
    return local;
  }

  Future<PaymentModel> updatePendingPayment(PaymentModel payment) async {
    await _ensureLoaded();
    final local = payment.copyWith(
      syncStatus: FinanceSyncStatus.pendingUpdate,
      updatedAt: DateTime.now(),
    );
    _payments[local.uuid] = local;
    _recalculateInvoice(local.invoiceUuid);
    await _saveInvoices();
    await _savePayments();
    return local;
  }

  Future<void> deletePendingPayment(PaymentModel payment) async {
    await _ensureLoaded();
    _payments[payment.uuid] = payment.copyWith(
      syncStatus: FinanceSyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
    _recalculateInvoice(payment.invoiceUuid);
    await _saveInvoices();
    await _savePayments();
  }

  Future<List<ExpenseModel>> expenses(FinanceFilters filters) async {
    await _ensureLoaded();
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
    await _ensureLoaded();
    for (final expense in expenses) {
      _expenses[expense.uuid] = expense;
    }
    await _saveExpenses();
  }

  Future<ExpenseModel> createPendingExpense(ExpenseModel expense) async {
    await _ensureLoaded();
    final local = expense.copyWith(
      syncStatus: FinanceSyncStatus.pendingCreate,
      updatedAt: DateTime.now(),
    );
    _expenses[local.uuid] = local;
    await _saveExpenses();
    return local;
  }

  Future<List<CashboxModel>> cashboxes() async {
    await _ensureLoaded();
    return _cashboxes.values.toList();
  }

  Future<void> upsertCashboxes(List<CashboxModel> cashboxes) async {
    await _ensureLoaded();
    for (final cashbox in cashboxes) {
      _cashboxes[cashbox.uuid] = cashbox;
    }
    await _saveCashboxes();
  }

  Future<List<BankAccountModel>> bankAccounts() async {
    await _ensureLoaded();
    return _bankAccounts.values.toList();
  }

  Future<void> upsertBankAccounts(List<BankAccountModel> accounts) async {
    await _ensureLoaded();
    for (final account in accounts) {
      _bankAccounts[account.uuid] = account;
    }
    await _saveBankAccounts();
  }

  void _recalculateInvoice(String? invoiceUuid) {
    if (invoiceUuid == null || !_invoices.containsKey(invoiceUuid)) {
      return;
    }
    final invoice = _invoices[invoiceUuid]!;
    final paid = _payments.values
        .where(
          (payment) =>
              payment.invoiceUuid == invoiceUuid &&
              payment.syncStatus != FinanceSyncStatus.pendingDelete,
        )
        .fold<double>(0, (sum, payment) => sum + payment.amount);
    final remaining = (invoice.total - paid).clamp(0, double.infinity);
    _invoices[invoiceUuid] = invoice.copyWith(
      paidAmount: paid,
      remainingAmount: remaining.toDouble(),
      status: paid <= 0
          ? 'unpaid'
          : remaining <= 0
          ? 'paid'
          : 'partially_paid',
    );
  }

  Future<void> _ensureLoaded() async {
    if (_loaded) {
      return;
    }
    final preferences = await SharedPreferences.getInstance();
    for (final item in _decodeList(preferences.getString(_invoicesKey))) {
      final invoice = InvoiceModel.fromJson(
        item,
        syncStatus: _syncStatus(item),
        serverConflict: _map(item['_server_conflict']),
      );
      if (invoice.uuid.isNotEmpty) {
        _invoices[invoice.uuid] = invoice;
      }
    }
    for (final item in _decodeList(preferences.getString(_paymentsKey))) {
      final payment = PaymentModel.fromJson(
        item,
        syncStatus: _syncStatus(item),
        serverConflict: _map(item['_server_conflict']),
      );
      if (payment.uuid.isNotEmpty) {
        _payments[payment.uuid] = payment;
      }
    }
    for (final item in _decodeList(preferences.getString(_expensesKey))) {
      final expense = ExpenseModel.fromJson(
        item,
        syncStatus: _syncStatus(item),
      );
      if (expense.uuid.isNotEmpty) {
        _expenses[expense.uuid] = expense;
      }
    }
    for (final item in _decodeList(preferences.getString(_cashboxesKey))) {
      final cashbox = CashboxModel.fromJson(item);
      if (cashbox.uuid.isNotEmpty) {
        _cashboxes[cashbox.uuid] = cashbox;
      }
    }
    for (final item in _decodeList(preferences.getString(_bankAccountsKey))) {
      final account = BankAccountModel.fromJson(item);
      if (account.uuid.isNotEmpty) {
        _bankAccounts[account.uuid] = account;
      }
    }
    _loaded = true;
  }

  Future<void> _saveInvoices() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _invoicesKey,
      jsonEncode(_invoices.values.map(_invoiceJson).toList()),
    );
  }

  Future<void> _savePayments() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _paymentsKey,
      jsonEncode(_payments.values.map(_paymentJson).toList()),
    );
  }

  Future<void> _saveExpenses() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _expensesKey,
      jsonEncode(_expenses.values.map(_expenseJson).toList()),
    );
  }

  Future<void> _saveCashboxes() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _cashboxesKey,
      jsonEncode(_cashboxes.values.map((item) => item.toJson()).toList()),
    );
  }

  Future<void> _saveBankAccounts() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _bankAccountsKey,
      jsonEncode(_bankAccounts.values.map((item) => item.toJson()).toList()),
    );
  }

  Map<String, Object?> _invoiceJson(InvoiceModel invoice) => {
    ...invoice.toJson(),
    '_sync_status': invoice.syncStatus.name,
    '_server_conflict': invoice.serverConflict,
  };

  Map<String, Object?> _paymentJson(PaymentModel payment) => {
    ...payment.toJson(),
    '_sync_status': payment.syncStatus.name,
    '_server_conflict': payment.serverConflict,
  };

  Map<String, Object?> _expenseJson(ExpenseModel expense) => {
    ...expense.toJson(),
    '_sync_status': expense.syncStatus.name,
  };

  List<Map<String, dynamic>> _decodeList(String? value) {
    final decoded = jsonDecode(value ?? '[]');
    if (decoded is! List) {
      return const [];
    }
    return [
      for (final item in decoded)
        if (item is Map<String, dynamic>) item,
    ];
  }

  FinanceSyncStatus _syncStatus(Map<String, dynamic> json) {
    return FinanceSyncStatus.values.firstWhere(
      (status) => status.name == json['_sync_status']?.toString(),
      orElse: () => FinanceSyncStatus.synced,
    );
  }

  Map<String, dynamic>? _map(Object? value) {
    return value is Map<String, dynamic> ? value : null;
  }
}
