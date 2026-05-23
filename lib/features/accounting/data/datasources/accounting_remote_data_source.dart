import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../shared/models/export_file_model.dart';
import '../models/bank_account_model.dart';
import '../models/cashbox_model.dart';
import '../models/expense_model.dart';
import '../models/finance_filters.dart';
import '../models/financial_summary_model.dart';
import '../models/invoice_attachment_model.dart';
import '../models/invoice_model.dart';
import '../models/payment_model.dart';
import '../models/service_catalog_item_model.dart';

class AccountingRemoteDataSource {
  const AccountingRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<InvoiceModel>> invoices(FinanceFilters filters) async {
    final response = await _apiClient.get<List<InvoiceModel>>(
      ApiEndpoints.invoices,
      queryParameters: filters.toQueryParameters(),
      decoder: (json) => _decodeList(json, InvoiceModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<InvoiceModel> invoice(String uuid) async {
    final response = await _apiClient.get<InvoiceModel>(
      ApiEndpoints.invoice(uuid),
      decoder: (json) => InvoiceModel.fromJson(_asMap(json)),
    );
    return response.data ??
        (throw const ApiException(message: 'Invoice not found.'));
  }

  Future<ExportFileModel> invoicePdf(String uuid) async {
    final response = await _apiClient.get<ExportFileModel>(
      ApiEndpoints.invoicePdf(uuid),
      decoder: (json) => ExportFileModel.fromJson(_asMap(json)),
    );
    return response.data ??
        (throw const ApiException(message: 'Invoice PDF not found.'));
  }

  Future<InvoiceModel> createInvoice(InvoiceModel invoice) async {
    final response = await _apiClient.post<InvoiceModel>(
      ApiEndpoints.invoices,
      data: invoice.toPayload(),
      decoder: (json) => InvoiceModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<InvoiceModel> updateInvoice(InvoiceModel invoice) async {
    final response = await _apiClient.put<InvoiceModel>(
      ApiEndpoints.invoice(invoice.uuid),
      data: invoice.toPayload(includeSyncVersion: true),
      decoder: (json) => InvoiceModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<void> deleteInvoice(InvoiceModel invoice) async {
    await _apiClient.delete<void>(
      ApiEndpoints.invoice(invoice.uuid),
      decoder: (_) {},
    );
  }

  Future<InvoiceAttachmentModel> uploadInvoiceAttachment({
    required String invoiceUuid,
    required String filePath,
    required String filename,
    String? title,
  }) async {
    final form = FormData.fromMap({
      if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
      'file': await MultipartFile.fromFile(filePath, filename: filename),
    });
    final response = await _apiClient.post<InvoiceAttachmentModel>(
      ApiEndpoints.invoiceAttachments(invoiceUuid),
      data: form,
      decoder: (json) => InvoiceAttachmentModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<ExportFileModel> downloadInvoiceAttachment(String uuid) {
    return _apiClient.download(ApiEndpoints.invoiceAttachmentDownload(uuid));
  }

  Future<PaymentModel> receiveInvoicePayment(
    String invoiceUuid,
    PaymentModel payment,
  ) async {
    final response = await _apiClient.post<PaymentModel>(
      ApiEndpoints.invoicePayments(invoiceUuid),
      data: payment.toPayload(),
      decoder: (json) => PaymentModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<List<PaymentModel>> payments(FinanceFilters filters) async {
    final response = await _apiClient.get<List<PaymentModel>>(
      ApiEndpoints.payments,
      queryParameters: filters.toQueryParameters(),
      decoder: (json) => _decodeList(json, PaymentModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<PaymentModel> createPayment(PaymentModel payment) async {
    final response = await _apiClient.post<PaymentModel>(
      ApiEndpoints.payments,
      data: payment.toPayload(),
      decoder: (json) => PaymentModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<PaymentModel> updatePayment(PaymentModel payment) async {
    final response = await _apiClient.put<PaymentModel>(
      ApiEndpoints.payment(payment.uuid),
      data: payment.toPayload(includeSyncVersion: true),
      decoder: (json) => PaymentModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<void> deletePayment(PaymentModel payment) async {
    await _apiClient.delete<void>(
      ApiEndpoints.payment(payment.uuid),
      decoder: (_) {},
    );
  }

  Future<PaymentModel> refundPayment(
    String paymentUuid, {
    double? amount,
    DateTime? paymentDate,
    String? notes,
  }) async {
    final data = <String, Object?>{
      'amount': amount,
      'payment_date': paymentDate?.toIso8601String(),
      'notes': notes,
    }..removeWhere((_, value) => value == null);
    final response = await _apiClient.post<PaymentModel>(
      ApiEndpoints.paymentRefund(paymentUuid),
      data: data,
      decoder: (json) => PaymentModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<List<ServiceCatalogItemModel>> services({
    String? search,
    String? category,
    bool? active = true,
    int? perPage,
  }) async {
    final queryParameters = <String, Object?>{
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (category != null && category.trim().isNotEmpty)
        'category': category.trim(),
    };
    if (perPage != null) {
      queryParameters['per_page'] = perPage;
    }
    if (active != null) {
      queryParameters['active'] = active;
    }

    final response = await _apiClient.get<List<ServiceCatalogItemModel>>(
      ApiEndpoints.services,
      queryParameters: queryParameters,
      decoder: (json) => _decodeList(json, ServiceCatalogItemModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<ServiceCatalogItemModel> createService(
    ServiceCatalogItemModel service,
  ) async {
    final response = await _apiClient.post<ServiceCatalogItemModel>(
      ApiEndpoints.services,
      data: service.toPayload(),
      decoder: (json) => ServiceCatalogItemModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<ServiceCatalogItemModel> updateService(
    ServiceCatalogItemModel service,
  ) async {
    final response = await _apiClient.put<ServiceCatalogItemModel>(
      ApiEndpoints.service(service.uuid),
      data: service.toPayload(includeSyncVersion: true),
      decoder: (json) => ServiceCatalogItemModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<void> deleteService(String uuid) async {
    await _apiClient.delete<void>(ApiEndpoints.service(uuid), decoder: (_) {});
  }

  Future<List<ExpenseModel>> expenses(FinanceFilters filters) async {
    final response = await _apiClient.get<List<ExpenseModel>>(
      ApiEndpoints.expenses,
      queryParameters: filters.toQueryParameters(),
      decoder: (json) => _decodeList(json, ExpenseModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<ExpenseModel> createExpense(ExpenseModel expense) async {
    final response = await _apiClient.post<ExpenseModel>(
      ApiEndpoints.expenses,
      data: expense.toPayload(),
      decoder: (json) => ExpenseModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<List<CashboxModel>> cashboxes({int? branchId, String? search}) async {
    final response = await _apiClient.get<List<CashboxModel>>(
      ApiEndpoints.cashboxes,
      queryParameters: {
        ..._branchQuery(branchId),
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      decoder: (json) => _decodeList(json, CashboxModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<CashboxModel> createCashbox(CashboxModel cashbox) async {
    final response = await _apiClient.post<CashboxModel>(
      ApiEndpoints.cashboxes,
      data: cashbox.toPayload(),
      decoder: (json) => CashboxModel.fromJson(_asMap(json)),
    );
    return response.data!;
  }

  Future<List<BankAccountModel>> bankAccounts({String? search}) async {
    final response = await _apiClient.get<List<BankAccountModel>>(
      ApiEndpoints.bankAccounts,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      decoder: (json) => _decodeList(json, BankAccountModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<FinancialSummaryModel> financialSummary({int? branchId}) async {
    final response = await _apiClient.get<FinancialSummaryModel>(
      ApiEndpoints.financialSummary,
      queryParameters: _branchQuery(branchId),
      decoder: (json) => FinancialSummaryModel.fromJson(_asMap(json)),
    );
    return response.data ?? const FinancialSummaryModel();
  }

  Future<ProfitLossModel> profitLoss(FinanceFilters filters) async {
    final response = await _apiClient.get<ProfitLossModel>(
      ApiEndpoints.profitLoss,
      queryParameters: filters.toQueryParameters(),
      decoder: (json) => ProfitLossModel.fromJson(_asMap(json)),
    );
    return response.data ?? ProfitLossModel(from: filters.from, to: filters.to);
  }

  Future<List<PatientBalanceModel>> patientBalances({int? branchId}) async {
    final response = await _apiClient.get<List<PatientBalanceModel>>(
      ApiEndpoints.patientBalances,
      queryParameters: _branchQuery(branchId),
      decoder: (json) => _decodeList(json, PatientBalanceModel.fromJson),
    );
    return response.data ?? const [];
  }

  Future<List<DoctorCommissionModel>> doctorCommissions(
    FinanceFilters filters,
  ) async {
    final response = await _apiClient.get<List<DoctorCommissionModel>>(
      ApiEndpoints.doctorCommissions,
      queryParameters: filters.toQueryParameters(),
      decoder: (json) => _decodeList(json, DoctorCommissionModel.fromJson),
    );
    return response.data ?? const [];
  }

  static Map<String, dynamic> _asMap(Object? json) {
    if (json is Map<String, dynamic>) return json;
    return const {};
  }

  static Map<String, dynamic> _branchQuery(int? branchId) {
    final query = <String, dynamic>{};
    if (branchId != null) query['branch_id'] = branchId;
    return query;
  }

  static List<T> _decodeList<T>(
    Object? json,
    T Function(Map<String, dynamic> item) decoder,
  ) {
    if (json is! List) return const [];
    return [
      for (final item in json)
        if (item is Map<String, dynamic>) decoder(item),
    ];
  }
}
