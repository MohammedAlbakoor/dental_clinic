import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/database/database.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/sync/sync_conflict_store.dart';
import '../../../../shared/models/export_file_model.dart';
import '../datasources/accounting_local_data_source.dart';
import '../datasources/accounting_remote_data_source.dart';
import '../models/bank_account_model.dart';
import '../models/cashbox_model.dart';
import '../models/expense_model.dart';
import '../models/finance_filters.dart';
import '../models/financial_summary_model.dart';
import '../models/invoice_attachment_model.dart';
import '../models/invoice_model.dart';
import '../models/payment_model.dart';
import '../models/service_catalog_item_model.dart';

class AccountingRepository {
  AccountingRepository({
    required AccountingRemoteDataSource remote,
    required AccountingLocalDataSource local,
    required ConnectivityService connectivity,
    SyncConflictStore? conflictStore,
  }) : _remote = remote,
       _local = local,
       _connectivity = connectivity,
       _conflictStore = conflictStore ?? SyncConflictStore();

  final AccountingRemoteDataSource _remote;
  final AccountingLocalDataSource _local;
  final ConnectivityService _connectivity;
  final SyncConflictStore _conflictStore;
  static const _uuid = Uuid();

  Future<List<InvoiceModel>> invoices(FinanceFilters filters) async {
    if (await _isOnline()) {
      final invoices = await _remote.invoices(filters);
      await _local.upsertInvoices(invoices);
      return invoices;
    }
    return _local.invoices(filters);
  }

  Future<InvoiceModel?> invoice(String uuid) async {
    if (await _isOnline()) {
      final invoice = await _remote.invoice(uuid);
      await _local.upsertInvoice(invoice);
      return invoice;
    }
    return _local.invoice(uuid);
  }

  Future<ExportFileModel> invoicePdf(String uuid) {
    return _remote.invoicePdf(uuid);
  }

  Future<InvoiceAttachmentModel> uploadInvoiceAttachment({
    required String invoiceUuid,
    required String filePath,
    required String filename,
    String? title,
  }) {
    return _remote.uploadInvoiceAttachment(
      invoiceUuid: invoiceUuid,
      filePath: filePath,
      filename: filename,
      title: title,
    );
  }

  Future<ExportFileModel> downloadInvoiceAttachment(String uuid) {
    return _remote.downloadInvoiceAttachment(uuid);
  }

  Future<InvoiceModel> createInvoice(InvoiceModel invoice) async {
    final normalized = _normalizeInvoice(invoice);
    if (await _isOnline()) {
      final saved = await _remote.createInvoice(normalized);
      await _local.upsertInvoice(saved);
      return saved;
    }
    return _local.createPendingInvoice(normalized);
  }

  Future<InvoiceModel> updateInvoice(InvoiceModel invoice) async {
    final normalized = _normalizeInvoice(invoice);
    if (await _isOnline()) {
      try {
        final saved = await _remote.updateInvoice(normalized);
        await _local.upsertInvoice(saved);
        return saved;
      } on ApiException catch (error) {
        final conflict = _serverConflict(error);
        if (error.statusCode == 409 && conflict != null) {
          final local = await _local.markInvoiceConflict(normalized, conflict);
          await _conflictStore.recordRepositoryConflict(
            entityTable: DatabaseTables.invoices,
            entityUuid: local.uuid,
            operation: 'update',
            localPayload: local.toJson(),
            serverPayload: conflict,
            localVersion: local.syncVersion,
            note: 'Invoice update received a server sync conflict.',
          );
          return local;
        }
        rethrow;
      }
    }
    return _local.updatePendingInvoice(normalized);
  }

  Future<void> deleteInvoice(InvoiceModel invoice) async {
    if (await _isOnline()) {
      await _remote.deleteInvoice(invoice);
      await _local.deleteInvoice(invoice.uuid);
      return;
    }
    throw const ApiException(
      message: 'Invoice deletion requires a backend connection.',
    );
  }

  Future<List<PaymentModel>> payments(FinanceFilters filters) async {
    if (await _isOnline()) {
      final payments = await _remote.payments(filters);
      await _local.upsertPayments(payments);
      return payments;
    }
    return _local.payments(filters);
  }

  Future<PaymentModel> createPayment(PaymentModel payment) async {
    final normalized = _normalizePayment(payment);
    if (await _isOnline()) {
      final saved = normalized.invoiceUuid == null
          ? await _remote.createPayment(normalized)
          : await _remote.receiveInvoicePayment(
              normalized.invoiceUuid!,
              normalized,
            );
      await _local.upsertPayment(saved);
      if (saved.invoiceUuid != null) {
        final invoice = await _remote.invoice(saved.invoiceUuid!);
        await _local.upsertInvoice(invoice);
      }
      return saved;
    }
    return _local.createPendingPayment(normalized);
  }

  Future<PaymentModel> updatePayment(PaymentModel payment) async {
    final normalized = _normalizePayment(payment);
    if (await _isOnline()) {
      try {
        final saved = await _remote.updatePayment(normalized);
        await _local.upsertPayment(saved);
        if (saved.invoiceUuid != null) {
          final invoice = await _remote.invoice(saved.invoiceUuid!);
          await _local.upsertInvoice(invoice);
        }
        return saved;
      } on ApiException catch (error) {
        final conflict = _serverConflict(error);
        if (error.statusCode == 409 && conflict != null) {
          final local = await _local.markPaymentConflict(normalized, conflict);
          await _conflictStore.recordRepositoryConflict(
            entityTable: DatabaseTables.payments,
            entityUuid: local.uuid,
            operation: 'update',
            localPayload: local.toJson(),
            serverPayload: conflict,
            localVersion: local.syncVersion,
            note: 'Payment update received a server sync conflict.',
          );
          return local;
        }
        rethrow;
      }
    }
    return _local.updatePendingPayment(normalized);
  }

  Future<void> deletePayment(PaymentModel payment) async {
    if (await _isOnline()) {
      await _remote.deletePayment(payment);
      await _local.deletePayment(payment.uuid);
      return;
    }
    throw const ApiException(
      message: 'Payment deletion requires a backend connection.',
    );
  }

  Future<PaymentModel> refundPayment(
    PaymentModel payment, {
    double? amount,
    String? notes,
  }) async {
    final refundAmount = (amount ?? payment.amount).abs();
    if (await _isOnline()) {
      final saved = await _remote.refundPayment(
        payment.uuid,
        amount: refundAmount,
        paymentDate: DateTime.now(),
        notes: notes,
      );
      await _local.upsertPayment(saved);
      if (saved.invoiceUuid != null) {
        final invoice = await _remote.invoice(saved.invoiceUuid!);
        await _local.upsertInvoice(invoice);
      }
      return saved;
    }

    throw const ApiException(
      message: 'Payment refunds require a backend connection.',
    );
  }

  Future<List<ServiceCatalogItemModel>> services({
    String? search,
    String? category,
    bool? active = true,
    int? perPage,
  }) async {
    if (!await _isOnline()) {
      return const [];
    }
    return _remote.services(
      search: search,
      category: category,
      active: active,
      perPage: perPage,
    );
  }

  Future<ServiceCatalogItemModel> createService(
    ServiceCatalogItemModel service,
  ) async {
    if (!await _isOnline()) {
      throw const ApiException(
        message: 'Service catalog changes require a backend connection.',
      );
    }
    return _remote.createService(service);
  }

  Future<ServiceCatalogItemModel> updateService(
    ServiceCatalogItemModel service,
  ) async {
    if (!await _isOnline()) {
      throw const ApiException(
        message: 'Service catalog changes require a backend connection.',
      );
    }
    return _remote.updateService(service);
  }

  Future<void> deleteService(ServiceCatalogItemModel service) async {
    if (!await _isOnline()) {
      throw const ApiException(
        message: 'Service catalog changes require a backend connection.',
      );
    }
    await _remote.deleteService(service.uuid);
  }

  Future<List<ExpenseModel>> expenses(FinanceFilters filters) async {
    if (await _isOnline()) {
      final expenses = await _remote.expenses(filters);
      await _local.upsertExpenses(expenses);
      return expenses;
    }
    return _local.expenses(filters);
  }

  Future<ExpenseModel> createExpense(ExpenseModel expense) async {
    final normalized = expense.copyWith(
      uuid: expense.uuid.isEmpty ? _uuid.v4() : expense.uuid,
      updatedAt: DateTime.now(),
    );
    if (await _isOnline()) {
      final saved = await _remote.createExpense(normalized);
      await _local.upsertExpenses([saved]);
      return saved;
    }
    return _local.createPendingExpense(normalized);
  }

  Future<List<CashboxModel>> cashboxes({int? branchId, String? search}) async {
    if (await _isOnline()) {
      final cashboxes = await _remote.cashboxes(
        branchId: branchId,
        search: search,
      );
      await _local.upsertCashboxes(cashboxes);
      return cashboxes;
    }
    final cached = await _local.cashboxes();
    return cached.where((cashbox) {
      final matchesBranch = branchId == null || cashbox.branchId == branchId;
      final query = search?.trim().toLowerCase() ?? '';
      final matchesSearch =
          query.isEmpty ||
          cashbox.name.toLowerCase().contains(query) ||
          cashbox.uuid.toLowerCase().contains(query);
      return matchesBranch && matchesSearch;
    }).toList();
  }

  Future<CashboxModel> createCashbox(CashboxModel cashbox) async {
    if (!await _isOnline()) {
      throw StateError('Cashbox creation requires a connection.');
    }
    final saved = await _remote.createCashbox(cashbox);
    await _local.upsertCashboxes([saved]);
    return saved;
  }

  Future<List<BankAccountModel>> bankAccounts({String? search}) async {
    if (await _isOnline()) {
      final accounts = await _remote.bankAccounts(search: search);
      await _local.upsertBankAccounts(accounts);
      return accounts;
    }
    final cached = await _local.bankAccounts();
    final query = search?.trim().toLowerCase() ?? '';
    if (query.isEmpty) return cached;
    return cached.where((account) {
      return account.bankName.toLowerCase().contains(query) ||
          account.accountName.toLowerCase().contains(query) ||
          (account.accountNumber ?? '').toLowerCase().contains(query) ||
          account.uuid.toLowerCase().contains(query);
    }).toList();
  }

  Future<FinancialSummaryModel> financialSummary({int? branchId}) async {
    if (await _isOnline()) {
      return _remote.financialSummary(branchId: branchId);
    }
    final invoices = await _local.invoices(
      FinanceFilters(
        branchId: branchId,
        from: DateTime(2000),
        to: DateTime(DateTime.now().year + 2),
      ),
    );
    final payments = await _local.payments(
      FinanceFilters(
        branchId: branchId,
        from: DateTime(2000),
        to: DateTime(DateTime.now().year + 2),
      ),
    );
    final expenses = await _local.expenses(
      FinanceFilters(
        branchId: branchId,
        from: DateTime(2000),
        to: DateTime(DateTime.now().year + 2),
      ),
    );
    return FinancialSummaryModel(
      todayIncome: payments.fold(0.0, (sum, item) => sum + item.amount),
      todayExpenses: expenses.fold(0.0, (sum, item) => sum + item.amount),
      netProfit:
          payments.fold(0.0, (sum, item) => sum + item.amount) -
          expenses.fold(0.0, (sum, item) => sum + item.amount),
      pendingDebts: invoices.fold(
        0.0,
        (sum, item) => sum + item.remainingAmount,
      ),
      monthlyRevenue: payments.fold(0.0, (sum, item) => sum + item.amount),
    );
  }

  Future<ProfitLossModel> profitLoss(FinanceFilters filters) async {
    if (await _isOnline()) return _remote.profitLoss(filters);
    final payments = await _local.payments(filters);
    final expenses = await _local.expenses(filters);
    final revenue = payments.fold<double>(0, (sum, item) => sum + item.amount);
    final expenseTotal = expenses.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );
    return ProfitLossModel(
      from: filters.from,
      to: filters.to,
      revenue: revenue,
      expenses: expenseTotal,
      grossProfit: revenue - expenseTotal,
      netProfit: revenue - expenseTotal,
    );
  }

  Future<List<PatientBalanceModel>> patientBalances({int? branchId}) async {
    if (await _isOnline()) return _remote.patientBalances(branchId: branchId);
    return const [];
  }

  Future<List<DoctorCommissionModel>> doctorCommissions(
    FinanceFilters filters,
  ) async {
    if (await _isOnline()) return _remote.doctorCommissions(filters);
    return const [];
  }

  InvoiceModel _normalizeInvoice(InvoiceModel invoice) {
    final subtotal = invoice.items.fold<double>(
      0,
      (sum, item) => sum + item.quantity * item.unitPrice,
    );
    final lineTotal = invoice.items.fold<double>(
      0,
      (sum, item) => sum + item.calculatedTotal,
    );
    final discount = invoice.discountType == 'percentage'
        ? subtotal * invoice.discountValue.clamp(0, 100) / 100
        : invoice.discountType == 'fixed'
        ? invoice.discountValue.clamp(0, subtotal)
        : 0.0;
    final total = (lineTotal - discount + invoice.taxValue)
        .clamp(0, double.infinity)
        .toDouble();

    final paid = invoice.paidAmount < 0 ? 0.0 : invoice.paidAmount;
    final remaining = (total - paid).clamp(0, double.infinity).toDouble();

    return invoice.copyWith(
      uuid: invoice.uuid.isEmpty ? _uuid.v4() : invoice.uuid,
      invoiceNumber:
          invoice.invoiceNumber ?? 'LOCAL-${_uuid.v4().substring(0, 8)}',
      subtotal: subtotal,
      total: total,
      paidAmount: paid,
      remainingAmount: remaining,
      status: _derivedInvoiceStatus(total: total, paid: paid),
      updatedAt: DateTime.now(),
    );
  }

  String _derivedInvoiceStatus({required double total, required double paid}) {
    if (paid <= 0) return 'unpaid';
    if (paid >= total) return 'paid';
    return 'partially_paid';
  }

  PaymentModel _normalizePayment(PaymentModel payment) {
    return payment.copyWith(
      uuid: payment.uuid.isEmpty ? _uuid.v4() : payment.uuid,
      referenceNumber:
          payment.referenceNumber ?? 'LOCAL-RCT-${_uuid.v4().substring(0, 8)}',
      updatedAt: DateTime.now(),
    );
  }

  Future<bool> _isOnline() async {
    try {
      final current = await _connectivity.current();
      return current.isOnline &&
          !current.results.contains(ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic>? _serverConflict(ApiException error) {
    final errors = error.errors;
    if (errors is Map<String, dynamic>) {
      final item = errors['server_item'];
      if (item is Map<String, dynamic>) return item;
    }
    return null;
  }
}
