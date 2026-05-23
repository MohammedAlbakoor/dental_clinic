import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/models/service_catalog_item_model.dart';
import '../providers/accounting_providers.dart';
import '../widgets/finance_widgets.dart';

class ServiceCatalogPage extends ConsumerStatefulWidget {
  const ServiceCatalogPage({super.key});

  @override
  ConsumerState<ServiceCatalogPage> createState() => _ServiceCatalogPageState();
}

class _ServiceCatalogPageState extends ConsumerState<ServiceCatalogPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(serviceCatalogFiltersProvider).search,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    final services = ref.watch(serviceCatalogManagementProvider);
    final filters = ref.watch(serviceCatalogFiltersProvider);
    final canCreate = auth.hasPermission(PermissionKeys.financeCreate);
    final canUpdate = auth.hasPermission(PermissionKeys.financeUpdate);
    final canDelete = auth.hasPermission(PermissionKeys.financeDelete);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            Expanded(
              child: Text(_txt(context, 'Service catalog', 'كتالوج الخدمات')),
            ),
            SizedBox(
              width: 220,
              child: TextBox(
                controller: _searchController,
                placeholder: l10n.search,
                onChanged: (value) => ref
                    .read(serviceCatalogFiltersProvider.notifier)
                    .setFilters(filters.copyWith(search: value)),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              width: 150,
              child: ComboBox<bool?>(
                value: filters.active,
                isExpanded: true,
                items: [
                  ComboBoxItem(value: null, child: Text(l10n.all)),
                  ComboBoxItem(value: true, child: Text(l10n.active)),
                  ComboBoxItem(value: false, child: Text(l10n.inactive)),
                ],
                onChanged: (value) => ref
                    .read(serviceCatalogFiltersProvider.notifier)
                    .setFilters(
                      filters.copyWith(
                        active: value,
                        clearActive: value == null,
                      ),
                    ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppButton.secondary(
              label: l10n.refresh,
              icon: FluentIcons.refresh,
              compact: true,
              onPressed: () => ref.invalidate(serviceCatalogManagementProvider),
            ),
            if (canCreate) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.primary(
                label: _txt(context, 'Add service', 'إضافة خدمة'),
                icon: FluentIcons.add,
                compact: true,
                onPressed: () =>
                    showServiceCatalogDialog(context: context, ref: ref),
              ),
            ],
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: services.when(
          loading: () => AppTable<ServiceCatalogItemModel>(
            loading: true,
            rows: const [],
            columns: _columns(context, canUpdate, canDelete),
          ),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (rows) => AppTable<ServiceCatalogItemModel>(
            rows: rows,
            columns: _columns(context, canUpdate, canDelete),
            emptyState: AppEmptyState(
              title: _txt(context, 'No services', 'لا توجد خدمات'),
              message: _txt(
                context,
                'Create clinic services and prices from here.',
                'أضف خدمات العيادة وأسعارها من هنا.',
              ),
              icon: FluentIcons.medical,
            ),
          ),
        ),
      ),
    );
  }

  List<AppTableColumn<ServiceCatalogItemModel>> _columns(
    BuildContext context,
    bool canUpdate,
    bool canDelete,
  ) {
    final l10n = AppLocalizations.of(context);
    return [
      AppTableColumn(
        label: _txt(context, 'Code', 'الكود'),
        width: 110,
        cellBuilder: (_, service) => Text(service.code),
      ),
      AppTableColumn(
        label: l10n.name,
        flex: 2,
        cellBuilder: (_, service) => Text(service.name),
      ),
      AppTableColumn(
        label: l10n.category,
        cellBuilder: (_, service) => Text(service.category ?? '-'),
      ),
      AppTableColumn(
        label: l10n.amount,
        cellBuilder: (_, service) =>
            Text('${money(service.defaultUnitPrice)} ${service.currency}'),
      ),
      AppTableColumn(
        label: _txt(context, 'Tooth type', 'نوع السن'),
        cellBuilder: (context, service) =>
            Text(_toothTypeLabel(context, service.toothType)),
      ),
      AppTableColumn(
        label: _txt(context, 'Surfaces', 'الأسطح'),
        cellBuilder: (_, service) =>
            Text(service.surfaceCount?.toString() ?? '-'),
      ),
      AppTableColumn(
        label: _txt(context, 'Severity', 'الدرجة'),
        cellBuilder: (context, service) =>
            Text(_severityLabel(context, service.severity)),
      ),
      AppTableColumn(
        label: l10n.duration,
        cellBuilder: (_, service) => Text(
          service.defaultDurationMinutes == null
              ? '-'
              : l10n.durationMinutes(service.defaultDurationMinutes!),
        ),
      ),
      AppTableColumn(
        label: l10n.status,
        cellBuilder: (_, service) => _StatusPill(isActive: service.isActive),
      ),
      AppTableColumn(
        label: _txt(context, 'Lab', 'مخبر'),
        width: 80,
        cellBuilder: (_, service) => service.requiresLabWork
            ? const Icon(FluentIcons.test_beaker, size: 16)
            : const Text('-'),
      ),
      AppTableColumn(
        label: _txt(context, 'Actions', 'الإجراءات'),
        width: 260,
        cellBuilder: (context, service) => Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            if (canUpdate)
              AppButton.secondary(
                label: l10n.edit,
                icon: FluentIcons.edit,
                compact: true,
                onPressed: () => showServiceCatalogDialog(
                  context: context,
                  ref: ref,
                  service: service,
                ),
              ),
            if (canUpdate && service.isActive)
              AppButton.outline(
                label: l10n.inactive,
                icon: FluentIcons.blocked,
                compact: true,
                onPressed: () => _deactivate(context, service),
              ),
            if (canDelete)
              AppButton.danger(
                label: l10n.archive,
                icon: FluentIcons.blocked,
                compact: true,
                onPressed: () => _delete(context, service),
              ),
          ],
        ),
      ),
    ];
  }

  Future<void> _deactivate(
    BuildContext context,
    ServiceCatalogItemModel service,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: _txt(context, 'Deactivate service', 'تعطيل الخدمة'),
      message: _txt(
        context,
        'This service will no longer appear in new invoices or treatment plans.',
        'لن تظهر هذه الخدمة في الفواتير أو خطط العلاج الجديدة.',
      ),
      confirmLabel: AppLocalizations.of(context).inactive,
    );
    if (!confirmed) return;
    await ref
        .read(accountingActionControllerProvider.notifier)
        .updateService(service.copyWith(isActive: false));
  }

  Future<void> _delete(
    BuildContext context,
    ServiceCatalogItemModel service,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: _txt(context, 'Archive service', 'أرشفة الخدمة'),
      message: _txt(
        context,
        'This service will be archived and removed from active catalog queries. Existing invoices and treatment records keep their history.',
        'ستتم أرشفة هذه الخدمة وإزالتها من استعلامات الكتالوج النشطة، مع بقاء الفواتير وسجلات العلاج السابقة محفوظة.',
      ),
      confirmLabel: AppLocalizations.of(context).archive,
      destructive: true,
    );
    if (!confirmed) return;
    await ref
        .read(accountingActionControllerProvider.notifier)
        .deleteService(service);
  }
}

Future<ServiceCatalogItemModel?> showServiceCatalogDialog({
  required BuildContext context,
  required WidgetRef ref,
  ServiceCatalogItemModel? service,
}) {
  return showDialog<ServiceCatalogItemModel?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ServiceCatalogDialog(service: service),
  );
}

class _ServiceCatalogDialog extends ConsumerStatefulWidget {
  const _ServiceCatalogDialog({this.service});

  final ServiceCatalogItemModel? service;

  @override
  ConsumerState<_ServiceCatalogDialog> createState() =>
      _ServiceCatalogDialogState();
}

class _ServiceCatalogDialogState extends ConsumerState<_ServiceCatalogDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _priceController;
  late final TextEditingController _currencyController;
  late final TextEditingController _durationController;
  late final TextEditingController _surfaceCountController;
  late final TextEditingController _sortOrderController;
  late final TextEditingController _descriptionController;
  late String? _toothType;
  late String? _severity;
  late bool _priceEditable;
  late bool _requiresLabWork;
  late bool _taxable;
  late bool _isActive;
  late List<ServicePricingRuleModel> _pricingRules;

  @override
  void initState() {
    super.initState();
    final service = widget.service;
    _codeController = TextEditingController(text: service?.code);
    _nameController = TextEditingController(text: service?.name);
    _categoryController = TextEditingController(text: service?.category);
    _priceController = TextEditingController(
      text: service == null ? '' : service.defaultUnitPrice.toStringAsFixed(2),
    );
    _currencyController = TextEditingController(
      text: service?.currency ?? 'SAR',
    );
    _durationController = TextEditingController(
      text: service?.defaultDurationMinutes?.toString() ?? '',
    );
    _surfaceCountController = TextEditingController(
      text: service?.surfaceCount?.toString() ?? '',
    );
    _sortOrderController = TextEditingController(
      text: (service?.sortOrder ?? 0).toString(),
    );
    _descriptionController = TextEditingController(text: service?.description);
    _toothType = service?.toothType;
    _severity = service?.severity;
    _priceEditable = service?.priceEditable ?? true;
    _requiresLabWork = service?.requiresLabWork ?? false;
    _taxable = service?.taxable ?? false;
    _isActive = service?.isActive ?? true;
    _pricingRules = [...?service?.pricingRules];
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    _currencyController.dispose();
    _durationController.dispose();
    _surfaceCountController.dispose();
    _sortOrderController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(accountingActionControllerProvider);
    final billingSettings = ref
        .watch(billingSettingsProvider)
        .maybeWhen(
          data: (settings) => settings,
          orElse: () => const BillingSettings(),
        );
    if (widget.service == null &&
        _currencyController.text == 'SAR' &&
        billingSettings.defaultCurrency != 'SAR') {
      _currencyController.text = billingSettings.defaultCurrency;
    }
    return AppDialog(
      title: widget.service == null
          ? _txt(context, 'Add service', 'إضافة خدمة')
          : _txt(context, 'Edit service', 'تعديل خدمة'),
      icon: FluentIcons.medical,
      maxWidth: 620,
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state.errorMessage != null) ...[
                InfoBar(
                  title: Text(l10n.operationFailed),
                  content: Text(state.errorMessage!),
                  severity: InfoBarSeverity.error,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: _txt(context, 'Code', 'الكود'),
                      controller: _codeController,
                      enabled: !state.isSaving,
                      validator: _required(l10n),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    flex: 2,
                    child: AppTextField(
                      label: l10n.name,
                      controller: _nameController,
                      enabled: !state.isSaving,
                      validator: _required(l10n),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: l10n.category,
                      controller: _categoryController,
                      enabled: !state.isSaving,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppTextField(
                      label: l10n.amount,
                      controller: _priceController,
                      enabled: !state.isSaving,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      validator: _nonNegativeNumber(l10n),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  SizedBox(
                    width: 100,
                    child: AppTextField(
                      label: _txt(context, 'Currency', 'العملة'),
                      controller: _currencyController,
                      enabled: !state.isSaving,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(3),
                        FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z]')),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: AppDropdownField<String>(
                      label: _txt(context, 'Tooth type', 'نوع السن'),
                      value: _toothType,
                      placeholder: _txt(context, 'General', 'عام'),
                      items: const ['general', 'anterior', 'premolar', 'molar'],
                      itemLabel: (value) => _toothTypeLabel(context, value),
                      enabled: !state.isSaving,
                      onChanged: (value) => setState(() => _toothType = value),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppTextField(
                      label: _txt(context, 'Surface count', 'عدد الأسطح'),
                      controller: _surfaceCountController,
                      enabled: !state.isSaving,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: AppDropdownField<String>(
                      label: _txt(context, 'Severity', 'الدرجة'),
                      value: _severity,
                      placeholder: _txt(context, 'Optional', 'اختياري'),
                      items: const ['low', 'medium', 'high', 'urgent'],
                      itemLabel: (value) => _severityLabel(context, value),
                      enabled: !state.isSaving,
                      onChanged: (value) => setState(() => _severity = value),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppTextField(
                      label: l10n.duration,
                      controller: _durationController,
                      enabled: !state.isSaving,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppTextField(
                      label: _txt(context, 'Sort order', 'ترتيب العرض'),
                      controller: _sortOrderController,
                      enabled: !state.isSaving,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppCheckboxField(
                label: _txt(
                  context,
                  'Allow price edit on invoices',
                  'السماح بتعديل السعر في الفاتورة',
                ),
                checked: _priceEditable,
                onChanged: state.isSaving
                    ? null
                    : (value) => setState(() => _priceEditable = value),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCheckboxField(
                label: _txt(
                  context,
                  'Requires lab work',
                  'يتطلب عملاً مخبرياً',
                ),
                checked: _requiresLabWork,
                onChanged: state.isSaving
                    ? null
                    : (value) => setState(() => _requiresLabWork = value),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCheckboxField(
                label: _txt(context, 'Taxable', 'خاضعة للضريبة'),
                checked: _taxable,
                onChanged: state.isSaving
                    ? null
                    : (value) => setState(() => _taxable = value),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCheckboxField(
                label: l10n.active,
                checked: _isActive,
                onChanged: state.isSaving
                    ? null
                    : (value) => setState(() => _isActive = value),
              ),
              const SizedBox(height: AppSpacing.md),
              _PricingRulesEditor(
                rules: _pricingRules,
                onAdd: state.isSaving
                    ? null
                    : () async {
                        final rule = await showServicePricingRuleDialog(
                          context: context,
                          currency: _currencyController.text.trim().isEmpty
                              ? 'SAR'
                              : _currencyController.text.trim().toUpperCase(),
                        );
                        if (rule != null && mounted) {
                          setState(
                            () => _pricingRules = [..._pricingRules, rule],
                          );
                        }
                      },
                onEdit: state.isSaving
                    ? null
                    : (index) async {
                        final rule = await showServicePricingRuleDialog(
                          context: context,
                          currency: _currencyController.text.trim().isEmpty
                              ? 'SAR'
                              : _currencyController.text.trim().toUpperCase(),
                          rule: _pricingRules[index],
                        );
                        if (rule != null && mounted) {
                          setState(() {
                            _pricingRules = [..._pricingRules]..[index] = rule;
                          });
                        }
                      },
                onRemove: state.isSaving
                    ? null
                    : (index) => setState(() {
                        _pricingRules = [..._pricingRules]..removeAt(index);
                      }),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: l10n.description,
                controller: _descriptionController,
                enabled: !state.isSaving,
                maxLines: 3,
              ),
            ],
          ),
        ),
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: state.isSaving
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(
          label: state.isSaving ? l10n.loading : l10n.save,
          icon: FluentIcons.save,
          onPressed: state.isSaving ? null : _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final service = ServiceCatalogItemModel(
      id: widget.service?.id ?? 0,
      uuid: widget.service?.uuid ?? '',
      code: _codeController.text.trim(),
      name: _nameController.text.trim(),
      category: _blankToNull(_categoryController.text),
      description: _blankToNull(_descriptionController.text),
      defaultUnitPrice: double.tryParse(_priceController.text.trim()) ?? 0,
      currency: _currencyController.text.trim().isEmpty
          ? 'SAR'
          : _currencyController.text.trim().toUpperCase(),
      defaultDurationMinutes: _blankToNull(_durationController.text) == null
          ? null
          : int.tryParse(_durationController.text.trim()),
      toothType: _toothType,
      surfaceCount: _blankToNull(_surfaceCountController.text) == null
          ? null
          : int.tryParse(_surfaceCountController.text.trim()),
      severity: _severity,
      priceEditable: _priceEditable,
      requiresLabWork: _requiresLabWork,
      taxable: _taxable,
      isActive: _isActive,
      sortOrder: int.tryParse(_sortOrderController.text.trim()) ?? 0,
      pricingRules: _pricingRules,
      syncVersion: widget.service?.syncVersion ?? 1,
    );

    final controller = ref.read(accountingActionControllerProvider.notifier);
    final saved = widget.service == null
        ? await controller.createService(service)
        : await controller.updateService(service);
    if (saved != null && mounted) {
      Navigator.of(context, rootNavigator: true).pop(saved);
    }
  }

  String? _blankToNull(String value) {
    final clean = value.trim();
    return clean.isEmpty ? null : clean;
  }

  FormFieldValidator<String> _required(AppLocalizations l10n) {
    return (value) =>
        value == null || value.trim().isEmpty ? l10n.requiredField : null;
  }

  FormFieldValidator<String> _nonNegativeNumber(AppLocalizations l10n) {
    return (value) {
      final parsed = double.tryParse(value?.trim() ?? '');
      if (parsed == null || parsed < 0) return l10n.requiredField;
      return null;
    };
  }
}

class _PricingRulesEditor extends StatelessWidget {
  const _PricingRulesEditor({
    required this.rules,
    required this.onAdd,
    required this.onEdit,
    required this.onRemove,
  });

  final List<ServicePricingRuleModel> rules;
  final VoidCallback? onAdd;
  final ValueChanged<int>? onEdit;
  final ValueChanged<int>? onRemove;

  @override
  Widget build(BuildContext context) {
    return InfoLabel(
      label: _txt(context, 'Pricing rules', 'قواعد التسعير'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppButton.secondary(
            label: _txt(context, 'Add pricing rule', 'إضافة قاعدة سعر'),
            icon: FluentIcons.add,
            compact: true,
            onPressed: onAdd,
          ),
          if (rules.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            for (var index = 0; index < rules.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(child: Text(_ruleSummary(context, rules[index]))),
                    IconButton(
                      icon: const Icon(FluentIcons.edit),
                      onPressed: onEdit == null ? null : () => onEdit!(index),
                    ),
                    IconButton(
                      icon: const Icon(FluentIcons.delete),
                      onPressed: onRemove == null
                          ? null
                          : () => onRemove!(index),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

Future<ServicePricingRuleModel?> showServicePricingRuleDialog({
  required BuildContext context,
  required String currency,
  ServicePricingRuleModel? rule,
}) {
  return showDialog<ServicePricingRuleModel?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ServicePricingRuleDialog(currency: currency, rule: rule),
  );
}

class _ServicePricingRuleDialog extends StatefulWidget {
  const _ServicePricingRuleDialog({required this.currency, this.rule});

  final String currency;
  final ServicePricingRuleModel? rule;

  @override
  State<_ServicePricingRuleDialog> createState() =>
      _ServicePricingRuleDialogState();
}

class _ServicePricingRuleDialogState extends State<_ServicePricingRuleDialog> {
  late final TextEditingController _surfaceCount;
  late final TextEditingController _doctorId;
  late final TextEditingController _branchId;
  late final TextEditingController _material;
  late final TextEditingController _unitPrice;
  late final TextEditingController _priority;
  late String? _toothType;
  late String? _severity;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    final rule = widget.rule;
    _toothType = rule?.toothType;
    _severity = rule?.severity;
    _surfaceCount = TextEditingController(
      text: rule?.surfaceCount?.toString() ?? '',
    );
    _doctorId = TextEditingController(text: rule?.doctorId?.toString() ?? '');
    _branchId = TextEditingController(text: rule?.branchId?.toString() ?? '');
    _material = TextEditingController(text: rule?.materialType ?? '');
    _unitPrice = TextEditingController(
      text: rule == null ? '' : rule.unitPrice.toStringAsFixed(2),
    );
    _priority = TextEditingController(text: (rule?.priority ?? 0).toString());
    _isActive = rule?.isActive ?? true;
  }

  @override
  void dispose() {
    _surfaceCount.dispose();
    _doctorId.dispose();
    _branchId.dispose();
    _material.dispose();
    _unitPrice.dispose();
    _priority.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppDialog(
      title: _txt(context, 'Pricing rule', 'قاعدة تسعير'),
      icon: FluentIcons.money,
      maxWidth: 520,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: AppDropdownField<String>(
                  label: _txt(context, 'Tooth type', 'نوع السن'),
                  value: _toothType,
                  placeholder: _txt(context, 'Any', 'أي نوع'),
                  items: const ['general', 'anterior', 'premolar', 'molar'],
                  itemLabel: (value) => _toothTypeLabel(context, value),
                  onChanged: (value) => setState(() => _toothType = value),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppDropdownField<String>(
                  label: l10n.severity,
                  value: _severity,
                  placeholder: _txt(context, 'Any', 'أي درجة'),
                  items: const ['low', 'medium', 'high', 'urgent'],
                  itemLabel: (value) => _severityLabel(context, value),
                  onChanged: (value) => setState(() => _severity = value),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: _txt(context, 'Surface count', 'عدد الأسطح'),
                  controller: _surfaceCount,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(
                  label: _txt(context, 'Material', 'المادة'),
                  controller: _material,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppTextField(label: l10n.doctor, controller: _doctorId),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(label: l10n.branch, controller: _branchId),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: l10n.unitPrice,
                  controller: _unitPrice,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppTextField(
                  label: _txt(context, 'Priority', 'الأولوية'),
                  controller: _priority,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppCheckboxField(
            label: l10n.active,
            checked: _isActive,
            onChanged: (value) => setState(() => _isActive = value),
          ),
        ],
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(
          label: l10n.save,
          icon: FluentIcons.save,
          onPressed: () {
            Navigator.of(context, rootNavigator: true).pop(
              ServicePricingRuleModel(
                id: widget.rule?.id ?? 0,
                uuid: widget.rule?.uuid ?? '',
                toothType: _blankToNull(_toothType),
                surfaceCount: int.tryParse(_surfaceCount.text.trim()),
                severity: _blankToNull(_severity),
                doctorId: int.tryParse(_doctorId.text.trim()),
                branchId: int.tryParse(_branchId.text.trim()),
                materialType: _blankToNull(_material.text),
                unitPrice: double.tryParse(_unitPrice.text.trim()) ?? 0,
                currency: widget.currency,
                priority: int.tryParse(_priority.text.trim()) ?? 0,
                isActive: _isActive,
              ),
            );
          },
        ),
      ],
    );
  }

  String? _blankToNull(String? value) {
    final clean = value?.trim();
    return clean == null || clean.isEmpty ? null : clean;
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = FluentTheme.of(context);
    final color = isActive ? Colors.green : Colors.grey;
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.34)),
      ),
      child: Text(
        isActive ? l10n.active : l10n.inactive,
        style: theme.typography.caption?.copyWith(color: color),
      ),
    );
  }
}

String _txt(BuildContext context, String en, String ar) {
  final code = Localizations.localeOf(context).languageCode.toLowerCase();
  return code.startsWith('ar') ? ar : en;
}

String _ruleSummary(BuildContext context, ServicePricingRuleModel rule) {
  final parts = [
    _toothTypeLabel(context, rule.toothType),
    if (rule.surfaceCount != null)
      '${_txt(context, 'Surfaces', 'الأسطح')}: ${rule.surfaceCount}',
    if (rule.severity != null) _severityLabel(context, rule.severity),
    if (rule.materialType?.isNotEmpty ?? false) rule.materialType!,
    if (rule.doctorId != null)
      '${_txt(context, 'Doctor', 'الطبيب')}: ${rule.doctorId}',
    if (rule.branchId != null)
      '${_txt(context, 'Branch', 'الفرع')}: ${rule.branchId}',
    '${rule.unitPrice.toStringAsFixed(2)} ${rule.currency}',
  ];
  return parts
      .where((part) => part.trim().isNotEmpty && part != '-')
      .join(' - ');
}

String _toothTypeLabel(BuildContext context, String? value) {
  if (value == null || value.isEmpty) return '-';
  final ar = Localizations.localeOf(context).languageCode.startsWith('ar');
  return switch (value) {
    'general' => ar ? 'عام' : 'General',
    'anterior' => ar ? 'أمامي' : 'Anterior',
    'premolar' => ar ? 'ضاحك' : 'Premolar',
    'molar' => ar ? 'رحى' : 'Molar',
    _ => value,
  };
}

String _severityLabel(BuildContext context, String? value) {
  if (value == null || value.isEmpty) return '-';
  final ar = Localizations.localeOf(context).languageCode.startsWith('ar');
  return switch (value) {
    'low' => ar ? 'خفيفة' : 'Low',
    'medium' => ar ? 'متوسطة' : 'Medium',
    'high' => ar ? 'شديدة' : 'High',
    'urgent' => ar ? 'عاجلة' : 'Urgent',
    _ => value,
  };
}
