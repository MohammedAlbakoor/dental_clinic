import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../shared/models/export_file_model.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../../patients/presentation/providers/patients_providers.dart'
    as patients;
import '../../data/datasources/accounting_local_data_source.dart';
import '../../data/datasources/accounting_remote_data_source.dart';
import '../../data/models/bank_account_model.dart';
import '../../data/models/cashbox_model.dart';
import '../../data/models/expense_model.dart';
import '../../data/models/finance_filters.dart';
import '../../data/models/financial_summary_model.dart';
import '../../data/models/invoice_model.dart';
import '../../data/models/payment_model.dart';
import '../../data/models/service_catalog_item_model.dart';
import '../../data/repositories/accounting_repository.dart';

final accountingRemoteDataSourceProvider = Provider<AccountingRemoteDataSource>(
  (ref) {
    return AccountingRemoteDataSource(ref.watch(apiClientProvider));
  },
);

final accountingLocalDataSourceProvider = Provider<AccountingLocalDataSource>((
  ref,
) {
  return AccountingLocalDataSource();
});

final accountingRepositoryProvider = Provider<AccountingRepository>((ref) {
  return AccountingRepository(
    remote: ref.watch(accountingRemoteDataSourceProvider),
    local: ref.watch(accountingLocalDataSourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

class FinanceFiltersNotifier extends Notifier<FinanceFilters> {
  @override
  FinanceFilters build() => FinanceFilters();

  void setFilters(FinanceFilters filters) => state = filters;
}

final financeFiltersProvider =
    NotifierProvider<FinanceFiltersNotifier, FinanceFilters>(
      FinanceFiltersNotifier.new,
    );

final invoicesProvider = FutureProvider<List<InvoiceModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.financeView)) return const [];
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  final filters = ref
      .watch(financeFiltersProvider)
      .copyWith(branchId: branchId, clearBranch: branchId == null);
  return ref.watch(accountingRepositoryProvider).invoices(filters);
});

final patientInvoicesProvider =
    FutureProvider.family<List<InvoiceModel>, String>((ref, patientUuid) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.financeView)) {
        return const [];
      }

      final branchId = await ref.watch(selectedBranchIdProvider.future);
      return ref
          .watch(accountingRepositoryProvider)
          .invoices(
            FinanceFilters(
              patientUuid: patientUuid,
              branchId: branchId,
              includeDateRange: false,
            ),
          );
    });

final visitInvoicesProvider = FutureProvider.family<List<InvoiceModel>, String>(
  (ref, visitUuid) async {
    final auth = ref.watch(authControllerProvider);
    if (!auth.hasPermission(PermissionKeys.financeView)) {
      return const [];
    }

    final branchId = await ref.watch(selectedBranchIdProvider.future);
    return ref
        .watch(accountingRepositoryProvider)
        .invoices(
          FinanceFilters(
            visitUuid: visitUuid,
            branchId: branchId,
            includeDateRange: false,
          ),
        );
  },
);

final invoiceDetailsProvider = FutureProvider.family<InvoiceModel?, String>((
  ref,
  uuid,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.financeView)) return null;
  return ref.watch(accountingRepositoryProvider).invoice(uuid);
});

final paymentsProvider = FutureProvider<List<PaymentModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.financeView)) return const [];
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  final filters = ref
      .watch(financeFiltersProvider)
      .copyWith(branchId: branchId, clearBranch: branchId == null);
  return ref.watch(accountingRepositoryProvider).payments(filters);
});

final patientPaymentsProvider =
    FutureProvider.family<List<PaymentModel>, String>((ref, patientUuid) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.financeView)) {
        return const [];
      }

      final branchId = await ref.watch(selectedBranchIdProvider.future);
      return ref
          .watch(accountingRepositoryProvider)
          .payments(
            FinanceFilters(
              patientUuid: patientUuid,
              branchId: branchId,
              includeDateRange: false,
            ),
          );
    });

final visitPaymentsProvider = FutureProvider.family<List<PaymentModel>, String>(
  (ref, visitUuid) async {
    final auth = ref.watch(authControllerProvider);
    if (!auth.hasPermission(PermissionKeys.financeView)) {
      return const [];
    }

    final branchId = await ref.watch(selectedBranchIdProvider.future);
    return ref
        .watch(accountingRepositoryProvider)
        .payments(
          FinanceFilters(
            visitUuid: visitUuid,
            branchId: branchId,
            includeDateRange: false,
          ),
        );
  },
);

final expensesProvider = FutureProvider<List<ExpenseModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.financeView)) return const [];
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  final filters = ref
      .watch(financeFiltersProvider)
      .copyWith(branchId: branchId, clearBranch: branchId == null);
  return ref.watch(accountingRepositoryProvider).expenses(filters);
});

final cashboxesProvider = FutureProvider<List<CashboxModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.financeView)) return const [];
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref.watch(accountingRepositoryProvider).cashboxes(branchId: branchId);
});

final bankAccountsProvider = FutureProvider<List<BankAccountModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.financeView)) return const [];
  return ref.watch(accountingRepositoryProvider).bankAccounts();
});

final serviceCatalogSelectorProvider =
    FutureProvider<List<ServiceCatalogItemModel>>((ref) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.financeView)) return const [];
      return ref.watch(accountingRepositoryProvider).services(perPage: 100);
    });

class ServiceCatalogFilters {
  const ServiceCatalogFilters({this.search = '', this.category, this.active});

  final String search;
  final String? category;
  final bool? active;

  ServiceCatalogFilters copyWith({
    String? search,
    String? category,
    bool clearCategory = false,
    bool? active,
    bool clearActive = false,
  }) {
    return ServiceCatalogFilters(
      search: search ?? this.search,
      category: clearCategory ? null : category ?? this.category,
      active: clearActive ? null : active ?? this.active,
    );
  }
}

class ServiceCatalogFiltersNotifier extends Notifier<ServiceCatalogFilters> {
  @override
  ServiceCatalogFilters build() => const ServiceCatalogFilters();

  void setFilters(ServiceCatalogFilters filters) => state = filters;
}

final serviceCatalogFiltersProvider =
    NotifierProvider<ServiceCatalogFiltersNotifier, ServiceCatalogFilters>(
      ServiceCatalogFiltersNotifier.new,
    );

final serviceCatalogManagementProvider =
    FutureProvider<List<ServiceCatalogItemModel>>((ref) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.financeView)) return const [];
      final filters = ref.watch(serviceCatalogFiltersProvider);
      return ref
          .watch(accountingRepositoryProvider)
          .services(
            search: filters.search,
            category: filters.category,
            active: filters.active,
            perPage: 100,
          );
    });

final financialSummaryProvider = FutureProvider<FinancialSummaryModel>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.financeReportsView)) {
    return const FinancialSummaryModel();
  }
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref
      .watch(accountingRepositoryProvider)
      .financialSummary(branchId: branchId);
});

final profitLossProvider = FutureProvider<ProfitLossModel>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.financeProfitView)) {
    final filters = ref.watch(financeFiltersProvider);
    return ProfitLossModel(from: filters.from, to: filters.to);
  }
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  final filters = ref
      .watch(financeFiltersProvider)
      .copyWith(branchId: branchId, clearBranch: branchId == null);
  return ref.watch(accountingRepositoryProvider).profitLoss(filters);
});

final patientBalancesProvider = FutureProvider<List<PatientBalanceModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.financeReportsView)) return const [];
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref
      .watch(accountingRepositoryProvider)
      .patientBalances(branchId: branchId);
});

final doctorCommissionsProvider = FutureProvider<List<DoctorCommissionModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.financeProfitView)) {
    return const [];
  }
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  final filters = ref
      .watch(financeFiltersProvider)
      .copyWith(branchId: branchId, clearBranch: branchId == null);
  return ref.watch(accountingRepositoryProvider).doctorCommissions(filters);
});

class AccountingActionState {
  const AccountingActionState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;

  AccountingActionState copyWith({
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AccountingActionState(
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class AccountingActionController extends Notifier<AccountingActionState> {
  @override
  AccountingActionState build() => const AccountingActionState();

  Future<InvoiceModel?> createInvoice(InvoiceModel invoice) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(accountingRepositoryProvider)
          .createInvoice(invoice);
      _refreshInvoice(saved);
      state = const AccountingActionState();
      return saved;
    } catch (error) {
      state = AccountingActionState(errorMessage: _accountingError(error));
      return null;
    }
  }

  Future<InvoiceModel?> updateInvoice(InvoiceModel invoice) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(accountingRepositoryProvider)
          .updateInvoice(invoice);
      _refreshInvoice(saved);
      state = const AccountingActionState();
      return saved;
    } catch (error) {
      state = AccountingActionState(errorMessage: _accountingError(error));
      return null;
    }
  }

  Future<bool> deleteInvoice(InvoiceModel invoice) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await ref.read(accountingRepositoryProvider).deleteInvoice(invoice);
      _refreshInvoice(invoice);
      state = const AccountingActionState();
      return true;
    } catch (error) {
      state = AccountingActionState(errorMessage: _accountingError(error));
      return false;
    }
  }

  Future<ExportFileModel?> invoicePdf(InvoiceModel invoice) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final file = await ref
          .read(accountingRepositoryProvider)
          .invoicePdf(invoice.uuid);
      state = const AccountingActionState();
      return file;
    } catch (error) {
      state = AccountingActionState(errorMessage: _accountingError(error));
      return null;
    }
  }

  Future<PaymentModel?> createPayment(PaymentModel payment) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(accountingRepositoryProvider)
          .createPayment(payment);
      ref.invalidate(paymentsProvider);
      ref.invalidate(financialSummaryProvider);
      ref.invalidate(profitLossProvider);
      ref.invalidate(patientBalancesProvider);
      if (saved.invoiceUuid != null) {
        ref.invalidate(invoiceDetailsProvider(saved.invoiceUuid!));
      }
      if (saved.patientUuid.isNotEmpty) {
        ref.invalidate(patientPaymentsProvider(saved.patientUuid));
        ref.invalidate(patientInvoicesProvider(saved.patientUuid));
        ref.invalidate(patients.patientDetailsProvider(saved.patientUuid));
      }
      state = const AccountingActionState();
      return saved;
    } catch (error) {
      state = AccountingActionState(errorMessage: _accountingError(error));
      return null;
    }
  }

  Future<PaymentModel?> refundPayment(PaymentModel payment) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(accountingRepositoryProvider)
          .refundPayment(payment);
      ref.invalidate(paymentsProvider);
      ref.invalidate(financialSummaryProvider);
      ref.invalidate(profitLossProvider);
      ref.invalidate(patientBalancesProvider);
      ref.invalidate(cashboxesProvider);
      ref.invalidate(bankAccountsProvider);
      if (saved.invoiceUuid != null) {
        ref.invalidate(invoiceDetailsProvider(saved.invoiceUuid!));
      }
      if (saved.patientUuid.isNotEmpty) {
        ref.invalidate(patientPaymentsProvider(saved.patientUuid));
        ref.invalidate(patientInvoicesProvider(saved.patientUuid));
        ref.invalidate(patients.patientDetailsProvider(saved.patientUuid));
      }
      state = const AccountingActionState();
      return saved;
    } catch (error) {
      state = AccountingActionState(errorMessage: _accountingError(error));
      return null;
    }
  }

  Future<ExpenseModel?> createExpense(ExpenseModel expense) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(accountingRepositoryProvider)
          .createExpense(expense);
      ref.invalidate(expensesProvider);
      ref.invalidate(financialSummaryProvider);
      ref.invalidate(profitLossProvider);
      ref.invalidate(cashboxesProvider);
      ref.invalidate(bankAccountsProvider);
      state = const AccountingActionState();
      return saved;
    } catch (error) {
      state = AccountingActionState(errorMessage: _accountingError(error));
      return null;
    }
  }

  Future<ServiceCatalogItemModel?> createService(
    ServiceCatalogItemModel service,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(accountingRepositoryProvider)
          .createService(service);
      _refreshServices();
      state = const AccountingActionState();
      return saved;
    } catch (error) {
      state = AccountingActionState(errorMessage: _accountingError(error));
      return null;
    }
  }

  Future<ServiceCatalogItemModel?> updateService(
    ServiceCatalogItemModel service,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(accountingRepositoryProvider)
          .updateService(service);
      _refreshServices();
      state = const AccountingActionState();
      return saved;
    } catch (error) {
      state = AccountingActionState(errorMessage: _accountingError(error));
      return null;
    }
  }

  Future<bool> deleteService(ServiceCatalogItemModel service) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await ref.read(accountingRepositoryProvider).deleteService(service);
      _refreshServices();
      state = const AccountingActionState();
      return true;
    } catch (error) {
      state = AccountingActionState(errorMessage: _accountingError(error));
      return false;
    }
  }

  Future<CashboxModel?> createCashbox(CashboxModel cashbox) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await ref
          .read(accountingRepositoryProvider)
          .createCashbox(cashbox);
      ref.invalidate(cashboxesProvider);
      ref.invalidate(financialSummaryProvider);
      state = const AccountingActionState();
      return saved;
    } catch (error) {
      state = AccountingActionState(errorMessage: _accountingError(error));
      return null;
    }
  }

  void _refreshInvoice(InvoiceModel invoice) {
    ref.invalidate(invoicesProvider);
    ref.invalidate(invoiceDetailsProvider(invoice.uuid));
    ref.invalidate(financialSummaryProvider);
    ref.invalidate(patientBalancesProvider);
    if (invoice.patientUuid.isNotEmpty) {
      ref.invalidate(patients.patientDetailsProvider(invoice.patientUuid));
    }
  }

  void _refreshServices() {
    ref.invalidate(serviceCatalogSelectorProvider);
    ref.invalidate(serviceCatalogManagementProvider);
  }
}

final accountingActionControllerProvider =
    NotifierProvider<AccountingActionController, AccountingActionState>(
      AccountingActionController.new,
    );

String _accountingError(Object error) {
  if (error is! ApiException) {
    return error.toString();
  }

  final details = _flattenApiErrors(error.errors);
  if (details.isEmpty) {
    return error.message;
  }

  return '${error.message}\n${details.join('\n')}';
}

List<String> _flattenApiErrors(Object? errors) {
  if (errors is! Map) return const [];
  final messages = <String>[];
  for (final entry in errors.entries) {
    final key = entry.key.toString();
    final value = entry.value;
    if (value is List) {
      for (final item in value) {
        messages.add('$key: $item');
      }
    } else if (value is Map) {
      for (final nested in _flattenApiErrors(value)) {
        messages.add('$key.$nested');
      }
    } else if (value != null) {
      messages.add('$key: $value');
    }
  }
  return messages;
}
