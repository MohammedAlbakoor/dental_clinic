import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../data/datasources/inventory_local_data_source.dart';
import '../../data/datasources/inventory_remote_data_source.dart';
import '../../data/models/inventory_models.dart';
import '../../data/repositories/inventory_repository.dart';

final inventoryRemoteDataSourceProvider = Provider<InventoryRemoteDataSource>((
  ref,
) {
  return InventoryRemoteDataSource(ref.watch(apiClientProvider));
});

final inventoryLocalDataSourceProvider = Provider<InventoryLocalDataSource>((
  ref,
) {
  return InventoryLocalDataSource();
});

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  return InventoryRepository(
    remote: ref.watch(inventoryRemoteDataSourceProvider),
    local: ref.watch(inventoryLocalDataSourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

final inventoryDashboardProvider = FutureProvider<InventoryDashboardModel>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.inventoryView)) {
    return const InventoryDashboardModel();
  }
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref.watch(inventoryRepositoryProvider).dashboard(branchId: branchId);
});

final inventoryCategoriesProvider =
    FutureProvider<List<InventoryCategoryModel>>((ref) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.inventoryView)) return const [];
      return ref.watch(inventoryRepositoryProvider).categories();
    });

final inventoryItemsProvider = FutureProvider<List<InventoryItemModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.inventoryView)) return const [];
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref.watch(inventoryRepositoryProvider).items(branchId: branchId);
});

final lowStockItemsProvider = FutureProvider<List<InventoryItemModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.inventoryView)) return const [];
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref
      .watch(inventoryRepositoryProvider)
      .items(lowStock: true, branchId: branchId);
});

final expiringItemsProvider = FutureProvider<List<InventoryItemModel>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.inventoryView)) return const [];
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  return ref
      .watch(inventoryRepositoryProvider)
      .items(expiring: true, branchId: branchId);
});

final inventoryItemDetailsProvider =
    FutureProvider.family<InventoryItemModel?, String>((ref, uuid) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.inventoryView)) return null;
      return ref.watch(inventoryRepositoryProvider).item(uuid);
    });

final inventoryMovementsProvider =
    FutureProvider.family<List<InventoryMovementModel>, String>((
      ref,
      uuid,
    ) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.inventoryView)) return const [];
      return ref
          .watch(inventoryRepositoryProvider)
          .movements(uuid, perPage: 50);
    });

final suppliersProvider = FutureProvider<List<SupplierModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.suppliersView)) return const [];
  return ref.watch(inventoryRepositoryProvider).suppliers();
});

final supplierDetailsProvider = FutureProvider.family<SupplierModel?, String>((
  ref,
  uuid,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.suppliersView)) return null;
  return ref.watch(inventoryRepositoryProvider).supplier(uuid);
});

final supplierStatementProvider =
    FutureProvider.family<SupplierStatementModel, String>((ref, supplierUuid) {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.suppliersLedgerView)) {
        return const SupplierStatementModel(supplierUuid: '', supplierName: '');
      }
      return ref
          .watch(inventoryRepositoryProvider)
          .supplierStatement(supplierUuid);
    });

final supplierPaymentsProvider =
    FutureProvider.family<List<SupplierPaymentModel>, String>((
      ref,
      supplierUuid,
    ) {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.supplierPaymentsView)) {
        return const [];
      }
      return ref
          .watch(inventoryRepositoryProvider)
          .supplierPayments(supplierUuid: supplierUuid);
    });

class PurchaseListFilters {
  const PurchaseListFilters({this.search = '', this.status});

  final String search;
  final String? status;

  PurchaseListFilters copyWith({
    String? search,
    String? status,
    bool clearStatus = false,
  }) {
    return PurchaseListFilters(
      search: search ?? this.search,
      status: clearStatus ? null : status ?? this.status,
    );
  }
}

class PurchaseListFiltersNotifier extends Notifier<PurchaseListFilters> {
  @override
  PurchaseListFilters build() => const PurchaseListFilters();

  void setSearch(String search) {
    state = state.copyWith(search: search);
  }

  void setStatus(String? status) {
    state = state.copyWith(
      status: status,
      clearStatus: status == null || status.isEmpty,
    );
  }
}

final purchaseListFiltersProvider =
    NotifierProvider<PurchaseListFiltersNotifier, PurchaseListFilters>(
      PurchaseListFiltersNotifier.new,
    );

final purchasesProvider = FutureProvider<List<PurchaseModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.purchasesView)) return const [];
  final branchId = await ref.watch(selectedBranchIdProvider.future);
  final filters = ref.watch(purchaseListFiltersProvider);
  return ref
      .watch(inventoryRepositoryProvider)
      .purchases(
        branchId: branchId,
        search: filters.search,
        status: filters.status,
        perPage: 50,
      );
});

final purchaseDetailsProvider = FutureProvider.family<PurchaseModel?, String>((
  ref,
  uuid,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.hasPermission(PermissionKeys.purchasesView)) return null;
  return ref.watch(inventoryRepositoryProvider).purchase(uuid);
});

class InventoryActionState {
  const InventoryActionState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;
}

class InventoryActionController extends Notifier<InventoryActionState> {
  @override
  InventoryActionState build() => const InventoryActionState();

  Future<InventoryItemModel?> createItem(InventoryItemModel item) async {
    state = const InventoryActionState(isSaving: true);
    try {
      final branchId = await ref.read(selectedBranchIdProvider.future);
      final saved = await ref
          .read(inventoryRepositoryProvider)
          .createItem(_itemForBranch(item, branchId));
      _refreshItems(saved.uuid);
      state = const InventoryActionState();
      return saved;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<InventoryItemModel?> updateItem(InventoryItemModel item) async {
    state = const InventoryActionState(isSaving: true);
    try {
      final saved = await ref
          .read(inventoryRepositoryProvider)
          .updateItem(item);
      _refreshItems(saved.uuid);
      state = const InventoryActionState();
      return saved;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<bool> deleteItem(InventoryItemModel item) async {
    state = const InventoryActionState(isSaving: true);
    try {
      await ref.read(inventoryRepositoryProvider).deleteItem(item.uuid);
      _refreshItems(item.uuid);
      state = const InventoryActionState();
      return true;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return false;
    }
  }

  Future<InventoryItemModel?> adjustStock(
    String uuid, {
    required double quantityChange,
    required String reason,
    String? notes,
  }) async {
    state = const InventoryActionState(isSaving: true);
    try {
      final saved = await ref
          .read(inventoryRepositoryProvider)
          .adjustStock(
            uuid,
            quantityChange: quantityChange,
            reason: reason,
            notes: notes,
          );
      _refreshItems(saved.uuid);
      ref.invalidate(inventoryMovementsProvider(saved.uuid));
      state = const InventoryActionState();
      return saved;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<InventoryItemModel?> transferStock(
    String uuid, {
    required int fromBranchId,
    required int toBranchId,
    required double quantity,
    String? notes,
  }) async {
    state = const InventoryActionState(isSaving: true);
    try {
      final saved = await ref
          .read(inventoryRepositoryProvider)
          .transferStock(
            uuid,
            fromBranchId: fromBranchId,
            toBranchId: toBranchId,
            quantity: quantity,
            notes: notes,
          );
      _refreshItems(saved.uuid);
      ref.invalidate(inventoryMovementsProvider(saved.uuid));
      state = const InventoryActionState();
      return saved;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<SupplierModel?> createSupplier(SupplierModel supplier) async {
    state = const InventoryActionState(isSaving: true);
    try {
      final saved = await ref
          .read(inventoryRepositoryProvider)
          .createSupplier(supplier);
      ref.invalidate(suppliersProvider);
      ref.invalidate(supplierDetailsProvider(saved.uuid));
      state = const InventoryActionState();
      return saved;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<SupplierModel?> updateSupplier(SupplierModel supplier) async {
    state = const InventoryActionState(isSaving: true);
    try {
      final saved = await ref
          .read(inventoryRepositoryProvider)
          .updateSupplier(supplier);
      ref.invalidate(suppliersProvider);
      ref.invalidate(supplierDetailsProvider(saved.uuid));
      ref.invalidate(supplierStatementProvider(saved.uuid));
      state = const InventoryActionState();
      return saved;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<SupplierModel?> disableSupplier(SupplierModel supplier) async {
    state = const InventoryActionState(isSaving: true);
    try {
      final saved = await ref
          .read(inventoryRepositoryProvider)
          .disableSupplier(supplier);
      ref.invalidate(suppliersProvider);
      ref.invalidate(supplierDetailsProvider(saved.uuid));
      state = const InventoryActionState();
      return saved;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<PurchaseModel?> createPurchase(PurchaseModel purchase) async {
    state = const InventoryActionState(isSaving: true);
    try {
      final branchId = await ref.read(selectedBranchIdProvider.future);
      final saved = await ref
          .read(inventoryRepositoryProvider)
          .createPurchase(
            purchase.copyWith(branchId: purchase.branchId ?? branchId),
          );
      ref.invalidate(purchasesProvider);
      ref.invalidate(suppliersProvider);
      ref.invalidate(inventoryItemsProvider);
      ref.invalidate(inventoryDashboardProvider);
      state = const InventoryActionState();
      return saved;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<PurchaseModel?> updatePurchase(PurchaseModel purchase) async {
    state = const InventoryActionState(isSaving: true);
    try {
      final saved = await ref
          .read(inventoryRepositoryProvider)
          .updatePurchase(purchase);
      _refreshPurchase(saved);
      state = const InventoryActionState();
      return saved;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<bool> deletePurchase(PurchaseModel purchase, {String? reason}) async {
    state = const InventoryActionState(isSaving: true);
    try {
      await ref
          .read(inventoryRepositoryProvider)
          .deletePurchase(purchase, reason: reason);
      _refreshPurchase(purchase);
      state = const InventoryActionState();
      return true;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return false;
    }
  }

  Future<SupplierPaymentModel?> createSupplierPayment(
    SupplierPaymentModel payment,
  ) async {
    state = const InventoryActionState(isSaving: true);
    try {
      final saved = await ref
          .read(inventoryRepositoryProvider)
          .createSupplierPayment(payment);
      final supplierUuid = saved.supplierUuid ?? payment.supplierUuid;
      if (supplierUuid != null) {
        ref.invalidate(supplierPurchasesProvider(supplierUuid));
        ref.invalidate(supplierPaymentsProvider(supplierUuid));
        ref.invalidate(supplierStatementProvider(supplierUuid));
        ref.invalidate(supplierDetailsProvider(supplierUuid));
      }
      ref.invalidate(suppliersProvider);
      ref.invalidate(purchasesProvider);
      if (saved.purchaseUuid != null) {
        ref.invalidate(purchaseDetailsProvider(saved.purchaseUuid!));
      }
      state = const InventoryActionState();
      return saved;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<SupplierPaymentModel?> updateSupplierPayment(
    SupplierPaymentModel payment,
  ) async {
    state = const InventoryActionState(isSaving: true);
    try {
      final saved = await ref
          .read(inventoryRepositoryProvider)
          .updateSupplierPayment(payment);
      _refreshSupplierPayment(saved);
      state = const InventoryActionState();
      return saved;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return null;
    }
  }

  Future<bool> deleteSupplierPayment(
    SupplierPaymentModel payment, {
    String? reason,
  }) async {
    state = const InventoryActionState(isSaving: true);
    try {
      await ref
          .read(inventoryRepositoryProvider)
          .deleteSupplierPayment(payment, reason: reason);
      _refreshSupplierPayment(payment);
      state = const InventoryActionState();
      return true;
    } catch (error) {
      state = InventoryActionState(errorMessage: error.toString());
      return false;
    }
  }

  void _refreshItems(String uuid) {
    ref.invalidate(inventoryItemsProvider);
    ref.invalidate(lowStockItemsProvider);
    ref.invalidate(expiringItemsProvider);
    ref.invalidate(inventoryDashboardProvider);
    ref.invalidate(inventoryItemDetailsProvider(uuid));
  }

  void _refreshPurchase(PurchaseModel purchase) {
    ref.invalidate(purchasesProvider);
    ref.invalidate(purchaseDetailsProvider(purchase.uuid));
    ref.invalidate(suppliersProvider);
    ref.invalidate(inventoryItemsProvider);
    ref.invalidate(lowStockItemsProvider);
    ref.invalidate(expiringItemsProvider);
    ref.invalidate(inventoryDashboardProvider);
    if (purchase.supplierUuid != null) {
      ref.invalidate(supplierPurchasesProvider(purchase.supplierUuid!));
      ref.invalidate(supplierPaymentsProvider(purchase.supplierUuid!));
      ref.invalidate(supplierStatementProvider(purchase.supplierUuid!));
      ref.invalidate(supplierDetailsProvider(purchase.supplierUuid!));
    }
  }

  void _refreshSupplierPayment(SupplierPaymentModel payment) {
    final supplierUuid = payment.supplierUuid;
    if (supplierUuid != null) {
      ref.invalidate(supplierPurchasesProvider(supplierUuid));
      ref.invalidate(supplierPaymentsProvider(supplierUuid));
      ref.invalidate(supplierStatementProvider(supplierUuid));
      ref.invalidate(supplierDetailsProvider(supplierUuid));
    }
    ref.invalidate(suppliersProvider);
    ref.invalidate(purchasesProvider);
    if (payment.purchaseUuid != null) {
      ref.invalidate(purchaseDetailsProvider(payment.purchaseUuid!));
    }
  }

  InventoryItemModel _itemForBranch(InventoryItemModel item, int? branchId) {
    if (item.branchId != null || branchId == null) return item;
    return InventoryItemModel(
      id: item.id,
      uuid: item.uuid,
      name: item.name,
      unit: item.unit,
      categoryId: item.categoryId,
      categoryCode: item.categoryCode,
      categoryName: item.categoryName,
      sku: item.sku,
      barcode: item.barcode,
      supplierId: item.supplierId,
      supplierUuid: item.supplierUuid,
      supplierName: item.supplierName,
      quantityOnHand: item.quantityOnHand,
      minimumQuantity: item.minimumQuantity,
      expiryDate: item.expiryDate,
      purchasePrice: item.purchasePrice,
      sellingPrice: item.sellingPrice,
      storageLocation: item.storageLocation,
      branchId: branchId,
      status: item.status,
      isLowStock: item.isLowStock,
      isExpiringSoon: item.isExpiringSoon,
      stockValue: item.stockValue,
      syncVersion: item.syncVersion,
    );
  }
}

final inventoryActionControllerProvider =
    NotifierProvider<InventoryActionController, InventoryActionState>(
      InventoryActionController.new,
    );

final supplierPurchasesProvider =
    FutureProvider.family<List<PurchaseModel>, String>((ref, supplierUuid) {
      final auth = ref.watch(authControllerProvider);
      if (!auth.hasPermission(PermissionKeys.purchasesView)) return const [];
      return ref
          .watch(inventoryRepositoryProvider)
          .supplierPurchases(supplierUuid);
    });
