import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/providers/app_locale_provider.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../data/datasources/settings_local_cache.dart';
import '../../data/datasources/settings_remote_data_source.dart';
import '../../data/models/settings_models.dart';
import '../../data/repositories/settings_repository.dart';

class SettingsQuery {
  const SettingsQuery({this.category, this.scopeType, this.branchId = 1});

  final String? category;
  final String? scopeType;
  final int branchId;

  SettingsQuery copyWith({
    String? category,
    String? scopeType,
    int? branchId,
    bool clearCategory = false,
    bool clearScopeType = false,
  }) {
    return SettingsQuery(
      category: clearCategory ? null : category ?? this.category,
      scopeType: clearScopeType ? null : scopeType ?? this.scopeType,
      branchId: branchId ?? this.branchId,
    );
  }
}

class SettingsQueryNotifier extends Notifier<SettingsQuery> {
  @override
  SettingsQuery build() => const SettingsQuery();

  void setCategory(String? category) {
    state = state.copyWith(category: category, clearCategory: category == null);
  }

  void setBranchId(int branchId) {
    state = state.copyWith(branchId: branchId);
  }
}

final settingsQueryProvider =
    NotifierProvider<SettingsQueryNotifier, SettingsQuery>(
      SettingsQueryNotifier.new,
    );

final settingsRemoteDataSourceProvider = Provider<SettingsRemoteDataSource>((
  ref,
) {
  return SettingsRemoteDataSource(ref.watch(apiClientProvider));
});

final settingsLocalCacheProvider = Provider<SettingsLocalCache>((ref) {
  return SettingsLocalCache();
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(
    remote: ref.watch(settingsRemoteDataSourceProvider),
    local: ref.watch(settingsLocalCacheProvider),
  );
});

final settingsBundleProvider = FutureProvider<SettingsBundleModel>((ref) async {
  final query = ref.watch(settingsQueryProvider);
  final selectedBranchId = await ref.watch(selectedBranchIdProvider.future);
  return ref
      .watch(settingsRepositoryProvider)
      .settings(
        category: query.category,
        scopeType: query.scopeType,
        branchId: selectedBranchId ?? query.branchId,
      );
});

class BillingSettings {
  const BillingSettings({
    this.defaultCurrency = 'SAR',
    this.allowInvoicePriceEditing = true,
    this.maxDiscountPercentWithoutManager = 0,
    this.priceRoundingMethod = 'standard',
    this.showDentalServiceQuantity = false,
  });

  final String defaultCurrency;
  final bool allowInvoicePriceEditing;
  final double maxDiscountPercentWithoutManager;
  final String priceRoundingMethod;
  final bool showDentalServiceQuantity;

  factory BillingSettings.fromEffective(Map<String, Object?> values) {
    return BillingSettings(
      defaultCurrency: values['default_currency']?.toString() ?? 'SAR',
      allowInvoicePriceEditing: _boolSetting(
        values['allow_invoice_price_editing'],
        true,
      ),
      maxDiscountPercentWithoutManager:
          double.tryParse(
            values['max_discount_percent_without_manager']?.toString() ?? '',
          ) ??
          0,
      priceRoundingMethod:
          values['price_rounding_method']?.toString() ?? 'standard',
      showDentalServiceQuantity: _boolSetting(
        values['show_dental_service_quantity'],
        false,
      ),
    );
  }
}

final billingSettingsProvider = FutureProvider<BillingSettings>((ref) async {
  final selectedBranchId = await ref.watch(selectedBranchIdProvider.future);
  final bundle = await ref
      .watch(settingsRepositoryProvider)
      .settings(category: 'billing', branchId: selectedBranchId ?? 1);
  return BillingSettings.fromEffective(bundle.effective['billing'] ?? const {});
});

final themeAccentColorProvider = FutureProvider<AccentColor>((ref) async {
  final settings = await ref
      .watch(settingsLocalCacheProvider)
      .settings(category: 'theme');
  final accent = settings
      .where((setting) => setting.key == 'accent_color')
      .firstOrNull
      ?.value
      ?.toString();
  return AppTheme.accentFromHex(accent);
});

class SettingsActionState {
  const SettingsActionState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;

  SettingsActionState copyWith({
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SettingsActionState(
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class SettingsActionController extends Notifier<SettingsActionState> {
  @override
  SettingsActionState build() => const SettingsActionState();

  Future<List<EnterpriseSettingModel>> save(
    List<EnterpriseSettingModel> settings,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final updated = await ref
          .read(settingsRepositoryProvider)
          .updateSettings(settings);
      ref.invalidate(settingsBundleProvider);
      if (settings.any((setting) => setting.category == 'billing')) {
        ref.invalidate(billingSettingsProvider);
      }
      if (settings.any(
        (setting) =>
            setting.category == 'theme' && setting.key == 'accent_color',
      )) {
        ref.invalidate(themeAccentColorProvider);
      }
      final localeSetting = settings
          .where(
            (setting) =>
                setting.category == 'localization' && setting.key == 'locale',
          )
          .firstOrNull;
      if (localeSetting != null) {
        ref.invalidate(settingsAppLocaleProvider);
        final value = localeSetting.value?.toString();
        if (value == 'ar' || value == 'en') {
          ref.read(appLocaleProvider.notifier).setLocale(Locale(value!));
        }
      }
      state = const SettingsActionState();
      return updated;
    } catch (error) {
      state = SettingsActionState(errorMessage: error.toString());
      return const [];
    }
  }
}

final settingsActionControllerProvider =
    NotifierProvider<SettingsActionController, SettingsActionState>(
      SettingsActionController.new,
    );

bool _boolSetting(Object? value, bool fallback) {
  if (value is bool) return value;
  if (value == null) return fallback;
  final text = value.toString().toLowerCase();
  if (text == '1' || text == 'true') return true;
  if (text == '0' || text == 'false') return false;
  return fallback;
}
