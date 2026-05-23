import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permission_keys.dart';
import '../../features/accounting/data/models/bank_account_model.dart';
import '../../features/accounting/data/models/cashbox_model.dart';
import '../../features/accounting/data/models/service_catalog_item_model.dart';
import '../../features/accounting/presentation/providers/accounting_providers.dart';
import '../../features/appointments/data/models/appointment_model.dart';
import '../../features/appointments/presentation/providers/appointments_providers.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/branches/data/models/branch_model.dart';
import '../../features/branches/presentation/providers/branch_context_provider.dart';
import '../../features/hr/data/models/hr_models.dart';
import '../../features/hr/presentation/providers/hr_providers.dart';
import '../../features/inventory/data/models/inventory_models.dart';
import '../../features/inventory/presentation/providers/inventory_providers.dart';
import '../../features/patients/data/models/patient_list_query.dart';
import '../../features/patients/data/models/patient_model.dart';
import '../../features/patients/presentation/providers/patients_providers.dart';
import '../../features/visits/data/models/visit_model.dart';
import '../../features/visits/presentation/providers/visits_providers.dart';

final patientSelectorProvider = FutureProvider<List<PatientModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.patientsView)) return const [];
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref
      .watch(patientsRepositoryProvider)
      .list(PatientListQuery(branchId: branchId, sort: 'name'));
});

final doctorSelectorProvider = FutureProvider<List<DoctorModel>>((ref) {
  return ref.watch(doctorsProvider.future);
});

final branchSelectorProvider = FutureProvider<List<BranchModel>>((ref) {
  final auth = ref.watch(authControllerProvider);
  if (!auth.isAuthenticated) return Future.value(const []);
  return ref.watch(branchesProvider.future);
});

final supplierSelectorProvider = FutureProvider<List<SupplierModel>>((ref) {
  return ref.watch(suppliersProvider.future);
});

final inventoryItemSelectorProvider = FutureProvider<List<InventoryItemModel>>((
  ref,
) {
  return ref.watch(inventoryItemsProvider.future);
});

final cashboxSelectorProvider = FutureProvider<List<CashboxModel>>((ref) {
  return ref.watch(cashboxesProvider.future);
});

final bankAccountSelectorProvider = FutureProvider<List<BankAccountModel>>((
  ref,
) {
  return ref.watch(bankAccountsProvider.future);
});

final serviceCatalogProvider = FutureProvider<List<ServiceCatalogItemModel>>((
  ref,
) {
  return ref.watch(serviceCatalogSelectorProvider.future);
});

final patientVisitSelectorProvider =
    FutureProvider.family<List<VisitModel>, String>((ref, patientUuid) {
      if (patientUuid.trim().isEmpty) return Future.value(const []);
      return ref.watch(patientVisitsProvider(patientUuid).future);
    });

final patientAppointmentSelectorProvider =
    FutureProvider.family<List<AppointmentModel>, String>((ref, patientUuid) {
      if (patientUuid.trim().isEmpty) return Future.value(const []);
      return ref.watch(patientAppointmentsProvider(patientUuid).future);
    });

final referenceSelectorSearchProvider = Provider<ReferenceSelectorSearch>((
  ref,
) {
  return ReferenceSelectorSearch(ref);
});

class ReferenceSelectorSearch {
  const ReferenceSelectorSearch(this._ref);

  final Ref _ref;

  Future<List<PatientModel>> patients(String query) async {
    final auth = _ref.read(authControllerProvider);
    if (!auth.hasPermission(PermissionKeys.patientsView)) return const [];
    final branchId = await _ref.read(selectedBranchIdProvider.future);
    return _ref
        .read(patientsRepositoryProvider)
        .list(
          PatientListQuery(search: query, branchId: branchId, sort: 'name'),
        );
  }

  Future<List<DoctorModel>> doctors(String query) {
    final auth = _ref.read(authControllerProvider);
    if (!auth.hasPermission(PermissionKeys.doctorsView)) {
      return Future.value(const []);
    }
    return _ref.read(hrRemoteDataSourceProvider).doctors(search: query);
  }

  Future<List<BranchModel>> branches(String query) {
    final auth = _ref.read(authControllerProvider);
    if (!auth.isAuthenticated) return Future.value(const []);
    return _ref.read(branchesRemoteDataSourceProvider).branches(search: query);
  }

  Future<List<SupplierModel>> suppliers(String query) {
    final auth = _ref.read(authControllerProvider);
    if (!auth.hasPermission(PermissionKeys.suppliersView)) {
      return Future.value(const []);
    }
    return _ref.read(inventoryRepositoryProvider).suppliers(search: query);
  }

  Future<List<InventoryItemModel>> inventoryItems(String query) async {
    final auth = _ref.read(authControllerProvider);
    if (!auth.hasPermission(PermissionKeys.inventoryView)) return const [];
    final branchId = await _ref.read(selectedBranchIdProvider.future);
    return _ref
        .read(inventoryRepositoryProvider)
        .items(branchId: branchId, search: query);
  }

  Future<List<CashboxModel>> cashboxes(String query) async {
    final auth = _ref.read(authControllerProvider);
    if (!auth.hasPermission(PermissionKeys.financeView)) return const [];
    final branchId = await _ref.read(selectedBranchIdProvider.future);
    return _ref
        .read(accountingRepositoryProvider)
        .cashboxes(branchId: branchId, search: query);
  }

  Future<List<BankAccountModel>> bankAccounts(String query) {
    final auth = _ref.read(authControllerProvider);
    if (!auth.hasPermission(PermissionKeys.financeView)) {
      return Future.value(const []);
    }
    return _ref.read(accountingRepositoryProvider).bankAccounts(search: query);
  }

  Future<List<ServiceCatalogItemModel>> services(String query) {
    final auth = _ref.read(authControllerProvider);
    if (!auth.hasPermission(PermissionKeys.financeView)) {
      return Future.value(const []);
    }
    return _ref.read(accountingRepositoryProvider).services(search: query);
  }
}
