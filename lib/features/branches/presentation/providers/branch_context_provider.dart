import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/api/api_client.dart';
import '../../data/datasources/branches_remote_data_source.dart';
import '../../data/models/branch_model.dart';

const _selectedBranchIdKey = 'branch_context.selected_branch_id';

final sharedPreferencesProvider = FutureProvider<SharedPreferences>((ref) {
  return SharedPreferences.getInstance();
});

final branchesRemoteDataSourceProvider = Provider<BranchesRemoteDataSource>((
  ref,
) {
  return BranchesRemoteDataSource(ref.watch(apiClientProvider));
});

final branchesProvider = FutureProvider<List<BranchModel>>((ref) async {
  return ref.watch(branchesRemoteDataSourceProvider).branches();
});

final branchActionControllerProvider =
    NotifierProvider<BranchActionController, AsyncValue<BranchModel?>>(
      BranchActionController.new,
    );

class BranchActionController extends Notifier<AsyncValue<BranchModel?>> {
  @override
  AsyncValue<BranchModel?> build() => const AsyncData(null);

  Future<BranchModel?> createBranch(BranchModel branch) async {
    state = const AsyncLoading();
    try {
      final saved = await ref
          .read(branchesRemoteDataSourceProvider)
          .createBranch(branch);
      ref.invalidate(branchesProvider);
      state = AsyncData(saved);
      return saved;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return null;
    }
  }
}

final selectedBranchIdProvider =
    AsyncNotifierProvider<SelectedBranchIdNotifier, int?>(
      SelectedBranchIdNotifier.new,
    );

class SelectedBranchIdNotifier extends AsyncNotifier<int?> {
  @override
  Future<int?> build() async {
    final preferences = await ref.watch(sharedPreferencesProvider.future);
    final stored = preferences.getInt(_selectedBranchIdKey);

    try {
      final branches = await ref.watch(branchesProvider.future);
      if (branches.isEmpty) {
        return stored;
      }

      final selected = branches.any((branch) => branch.id == stored)
          ? stored
          : _defaultBranch(branches)?.id;
      if (selected != null) {
        await preferences.setInt(_selectedBranchIdKey, selected);
      }
      return selected;
    } catch (_) {
      return stored;
    }
  }

  Future<void> select(int branchId) async {
    state = AsyncData(branchId);
    final preferences = await ref.read(sharedPreferencesProvider.future);
    await preferences.setInt(_selectedBranchIdKey, branchId);
  }

  BranchModel? _defaultBranch(List<BranchModel> branches) {
    for (final branch in branches) {
      if (branch.isDefault) return branch;
    }
    return branches.isEmpty ? null : branches.first;
  }
}

final selectedBranchProvider = Provider<AsyncValue<BranchModel?>>((ref) {
  final branches = ref.watch(branchesProvider);
  final selectedId = ref.watch(selectedBranchIdProvider);

  if (branches.hasError) {
    return AsyncError(
      branches.error!,
      branches.stackTrace ?? StackTrace.current,
    );
  }
  if (selectedId.hasError) {
    return AsyncError(
      selectedId.error!,
      selectedId.stackTrace ?? StackTrace.current,
    );
  }
  if (branches.isLoading || selectedId.isLoading) {
    return const AsyncLoading();
  }

  final items = branches.value ?? const <BranchModel>[];
  final id = selectedId.value;
  for (final branch in items) {
    if (branch.id == id) return AsyncData(branch);
  }
  return const AsyncData(null);
});

int? selectedBranchIdValue(AsyncValue<int?> value) {
  return value.maybeWhen(data: (branchId) => branchId, orElse: () => null);
}
