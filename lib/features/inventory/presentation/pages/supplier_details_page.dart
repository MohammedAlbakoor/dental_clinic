import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_date_time_pickers.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_table.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/inventory_models.dart';
import '../providers/inventory_providers.dart';
import '../widgets/inventory_widgets.dart';
import '../widgets/supplier_dialog.dart';

class SupplierDetailsPage extends ConsumerWidget {
  const SupplierDetailsPage({required this.uuid, super.key});

  final String uuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final supplier = ref.watch(supplierDetailsProvider(uuid));
    final statement = ref.watch(supplierStatementProvider(uuid));
    final payments = ref.watch(supplierPaymentsProvider(uuid));
    final auth = ref.watch(authControllerProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: Row(
          children: [
            IconButton(
              icon: const Icon(FluentIcons.back),
              onPressed: () => context.go(RoutePaths.suppliers),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.supplierDetails)),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: supplier.when(
          loading: () => const Center(child: ProgressRing()),
          error: (error, _) => AppEmptyState(
            title: l10n.operationFailed,
            message: error.toString(),
            icon: FluentIcons.error,
          ),
          data: (supplier) {
            if (supplier == null) {
              return AppEmptyState(
                title: l10n.noDataTitle,
                message: l10n.noDataMessage,
                icon: FluentIcons.shop,
              );
            }
            return ListView(
              children: [
                _SupplierHeader(supplier: supplier, auth: auth),
                const SizedBox(height: AppSpacing.md),
                if (auth.hasPermission(PermissionKeys.suppliersLedgerView))
                  statement.when(
                    loading: () =>
                        const AppCard(child: Center(child: ProgressRing())),
                    error: (error, _) => AppCard(
                      child: AppEmptyState(
                        title: l10n.operationFailed,
                        message: error.toString(),
                        icon: FluentIcons.error,
                      ),
                    ),
                    data: (statement) => _SupplierStatementCard(
                      supplier: supplier,
                      statement: statement,
                    ),
                  ),
                if (auth.hasPermission(
                  PermissionKeys.supplierPaymentsView,
                )) ...[
                  const SizedBox(height: AppSpacing.md),
                  payments.when(
                    loading: () =>
                        const AppCard(child: Center(child: ProgressRing())),
                    error: (error, _) => AppCard(
                      child: AppEmptyState(
                        title: l10n.operationFailed,
                        message: error.toString(),
                        icon: FluentIcons.error,
                      ),
                    ),
                    data: (payments) => _SupplierPaymentsCard(
                      supplier: supplier,
                      payments: payments,
                      auth: auth,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SupplierHeader extends ConsumerWidget {
  const _SupplierHeader({required this.supplier, required this.auth});

  final SupplierModel supplier;
  final AuthState auth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: InventoryStatusChip(label: supplier.status)),
              if (auth.hasPermission(PermissionKeys.suppliersUpdate)) ...[
                AppButton.secondary(
                  label: l10n.edit,
                  icon: FluentIcons.edit,
                  compact: true,
                  onPressed: () => showSupplierDialog(
                    context: context,
                    ref: ref,
                    supplier: supplier,
                  ),
                ),
              ],
              if (auth.hasPermission(PermissionKeys.suppliersDelete)) ...[
                const SizedBox(width: AppSpacing.sm),
                AppButton.danger(
                  label: supplier.status == 'inactive'
                      ? l10n.inactive
                      : l10n.disabled,
                  icon: FluentIcons.blocked,
                  compact: true,
                  onPressed: supplier.status == 'inactive'
                      ? null
                      : () => _disable(context, ref),
                ),
              ],
              if (auth.hasPermission(
                PermissionKeys.supplierPaymentsCreate,
              )) ...[
                const SizedBox(width: AppSpacing.sm),
                AppButton.primary(
                  label: l10n.addPayment,
                  icon: FluentIcons.payment_card,
                  compact: true,
                  onPressed: () => showSupplierPaymentDialog(
                    context: context,
                    ref: ref,
                    supplier: supplier,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xl,
            runSpacing: AppSpacing.md,
            children: [
              _Detail(label: l10n.name, value: supplier.name),
              _Detail(
                label: l10n.contactName,
                value: supplier.contactName ?? '-',
              ),
              _Detail(label: l10n.phone, value: supplier.phone ?? '-'),
              _Detail(label: l10n.email, value: supplier.email ?? '-'),
              _Detail(label: l10n.address, value: supplier.address ?? '-'),
              _Detail(label: l10n.taxNumber, value: supplier.taxNumber ?? '-'),
              _Detail(
                label: l10n.openingBalance,
                value: inventoryMoney(supplier.openingBalance),
              ),
              _Detail(
                label: l10n.currentBalance,
                value: inventoryMoney(supplier.currentBalance),
              ),
              _Detail(label: l10n.notes, value: supplier.notes ?? '-'),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _disable(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Disable supplier',
      message: 'This will mark the supplier inactive without deleting history.',
      destructive: true,
    );
    if (!confirmed) return;
    final saved = await ref
        .read(inventoryActionControllerProvider.notifier)
        .disableSupplier(supplier);
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: saved == null ? l10n.operationFailed : 'Supplier disabled',
      message: saved == null
          ? ref.read(inventoryActionControllerProvider).errorMessage
          : null,
      type: saved == null ? AppToastType.error : AppToastType.success,
    );
  }
}

class _SupplierStatementCard extends StatelessWidget {
  const _SupplierStatementCard({
    required this.supplier,
    required this.statement,
  });

  final SupplierModel supplier;
  final SupplierStatementModel statement;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final totalDebit = statement.entries.fold<double>(
      0,
      (sum, entry) => sum + entry.debit,
    );
    final totalCredit = statement.entries.fold<double>(
      0,
      (sum, entry) => sum + entry.credit,
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              InventoryStatusChip(
                label: 'Purchases: ${inventoryMoney(totalDebit)}',
              ),
              InventoryStatusChip(
                label: 'Payments: ${inventoryMoney(totalCredit)}',
                warning: false,
              ),
              InventoryStatusChip(
                label:
                    '${l10n.remaining}: ${inventoryMoney(statement.currentBalance)}',
                warning: statement.currentBalance > 0,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTable<SupplierStatementEntryModel>(
            rows: statement.entries,
            columns: [
              AppTableColumn(
                label: l10n.date,
                cellBuilder: (_, row) => Text(inventoryDate(row.date)),
              ),
              AppTableColumn(
                label: l10n.type,
                cellBuilder: (_, row) => Text(row.type),
              ),
              AppTableColumn(
                label: l10n.referenceNumber,
                flex: 2,
                cellBuilder: (_, row) => Text(row.reference ?? row.uuid),
              ),
              AppTableColumn(
                label: l10n.debit,
                cellBuilder: (_, row) => Text(inventoryMoney(row.debit)),
              ),
              AppTableColumn(
                label: l10n.credit,
                cellBuilder: (_, row) => Text(inventoryMoney(row.credit)),
              ),
              AppTableColumn(
                label: l10n.balanceEffect,
                cellBuilder: (_, row) =>
                    Text(inventoryMoney(row.balanceEffect)),
              ),
              AppTableColumn(
                label: l10n.status,
                cellBuilder: (_, row) => Text(row.status ?? '-'),
              ),
            ],
            emptyState: AppEmptyState(
              title: l10n.noDataTitle,
              message: 'No backend statement entries for this supplier.',
              icon: FluentIcons.account_activity,
            ),
          ),
        ],
      ),
    );
  }
}

class _SupplierPaymentsCard extends ConsumerWidget {
  const _SupplierPaymentsCard({
    required this.supplier,
    required this.payments,
    required this.auth,
  });

  final SupplierModel supplier;
  final List<SupplierPaymentModel> payments;
  final AuthState auth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.supplierPayments,
            style: FluentTheme.of(context).typography.subtitle,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTable<SupplierPaymentModel>(
            rows: payments,
            columns: [
              AppTableColumn(
                label: l10n.date,
                cellBuilder: (_, payment) =>
                    Text(inventoryDate(payment.paymentDate)),
              ),
              AppTableColumn(
                label: l10n.referenceNumber,
                flex: 2,
                cellBuilder: (_, payment) =>
                    Text(payment.referenceNumber ?? payment.uuid),
              ),
              AppTableColumn(
                label: l10n.purchaseNumber,
                flex: 2,
                cellBuilder: (_, payment) =>
                    Text(payment.purchaseNumber ?? payment.purchaseUuid ?? '-'),
              ),
              AppTableColumn(
                label: l10n.amount,
                cellBuilder: (_, payment) =>
                    Text(inventoryMoney(payment.amount)),
              ),
              AppTableColumn(
                label: l10n.paymentMethod,
                cellBuilder: (_, payment) => Text(payment.paymentMethod),
              ),
              AppTableColumn(
                label: '',
                width: 96,
                alignment: AlignmentDirectional.centerEnd,
                cellBuilder: (context, payment) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(FluentIcons.edit),
                      onPressed:
                          auth.hasPermission(
                            PermissionKeys.supplierPaymentsUpdate,
                          )
                          ? () => showSupplierPaymentDialog(
                              context: context,
                              ref: ref,
                              supplier: supplier,
                              payment: payment,
                            )
                          : null,
                    ),
                    IconButton(
                      icon: const Icon(FluentIcons.delete),
                      onPressed:
                          auth.hasPermission(
                            PermissionKeys.supplierPaymentsVoid,
                          )
                          ? () => _voidPayment(context, ref, payment)
                          : null,
                    ),
                  ],
                ),
              ),
            ],
            emptyState: AppEmptyState(
              title: l10n.noDataTitle,
              message: l10n.noSupplierPaymentsRecorded,
              icon: FluentIcons.payment_card,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _voidPayment(
    BuildContext context,
    WidgetRef ref,
    SupplierPaymentModel payment,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: l10n.voidSupplierPayment,
      message: l10n.voidSupplierPaymentMessage,
      destructive: true,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(inventoryActionControllerProvider.notifier)
        .deleteSupplierPayment(payment, reason: l10n.voidedFromSupplierDetails);
    if (!context.mounted) return;
    await AppToast.show(
      context,
      title: ok ? l10n.supplierPaymentVoided : l10n.operationFailed,
      message: ok
          ? null
          : ref.read(inventoryActionControllerProvider).errorMessage,
      type: ok ? AppToastType.success : AppToastType.error,
    );
  }
}

Future<SupplierPaymentModel?> showSupplierPaymentDialog({
  required BuildContext context,
  required WidgetRef ref,
  required SupplierModel supplier,
  SupplierPaymentModel? payment,
}) {
  return showDialog<SupplierPaymentModel>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        _SupplierPaymentDialog(supplier: supplier, payment: payment),
  );
}

class _SupplierPaymentDialog extends ConsumerStatefulWidget {
  const _SupplierPaymentDialog({required this.supplier, this.payment});

  final SupplierModel supplier;
  final SupplierPaymentModel? payment;

  @override
  ConsumerState<_SupplierPaymentDialog> createState() =>
      _SupplierPaymentDialogState();
}

class _SupplierPaymentDialogState
    extends ConsumerState<_SupplierPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  final _notes = TextEditingController();
  final _cashboxUuid = TextEditingController();
  final _bankAccountUuid = TextEditingController();
  String _paymentMethod = 'cash';
  String? _purchaseUuid;
  DateTime _paymentDate = DateTime.now();

  bool get _isEditing => widget.payment != null;

  @override
  void initState() {
    super.initState();
    final payment = widget.payment;
    if (payment == null) return;
    _amount.text = payment.amount.toStringAsFixed(2);
    _reference.text = payment.referenceNumber ?? '';
    _notes.text = payment.notes ?? '';
    _cashboxUuid.text = payment.cashboxUuid ?? '';
    _bankAccountUuid.text = payment.bankAccountUuid ?? '';
    _paymentMethod = payment.paymentMethod;
    _purchaseUuid = payment.purchaseUuid;
    _paymentDate = payment.paymentDate;
  }

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    _notes.dispose();
    _cashboxUuid.dispose();
    _bankAccountUuid.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final action = ref.watch(inventoryActionControllerProvider);
    final purchases = ref
        .watch(supplierPurchasesProvider(widget.supplier.uuid))
        .maybeWhen(data: (rows) => rows, orElse: () => const <PurchaseModel>[])
        .where(
          (purchase) =>
              purchase.remainingAmount > 0 || purchase.uuid == _purchaseUuid,
        )
        .toList();
    final cashboxes = ref
        .watch(cashboxSelectorProvider)
        .maybeWhen(data: (rows) => rows, orElse: () => []);
    final banks = ref
        .watch(bankAccountSelectorProvider)
        .maybeWhen(data: (rows) => rows, orElse: () => []);
    final search = ref.read(referenceSelectorSearchProvider);
    final selectedPurchase = _purchaseUuid == null
        ? null
        : purchases
              .where((purchase) => purchase.uuid == _purchaseUuid)
              .firstOrNull;
    final hasSelectedPurchase =
        _purchaseUuid == null ||
        purchases.any((purchase) => purchase.uuid == _purchaseUuid);

    return AppDialog(
      title: _isEditing ? l10n.editSupplierPayment : l10n.supplierPayment,
      icon: FluentIcons.payment_card,
      maxWidth: 620,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InfoLabel(
              label: l10n.purchaseInvoice,
              child: ComboBox<String>(
                value: _purchaseUuid ?? '',
                isExpanded: true,
                items: [
                  ComboBoxItem(
                    value: '',
                    child: Text(l10n.generalSupplierAccount),
                  ),
                  if (!hasSelectedPurchase)
                    ComboBoxItem(
                      value: _purchaseUuid!,
                      child: Text(
                        widget.payment?.purchaseNumber ?? _purchaseUuid!,
                      ),
                    ),
                  for (final purchase in purchases)
                    ComboBoxItem(
                      value: purchase.uuid,
                      child: Text(
                        '${purchase.supplierInvoiceNumber ?? purchase.purchaseNumber ?? purchase.uuid} - ${inventoryMoney(purchase.remainingAmount)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _isEditing
                    ? null
                    : (value) {
                        final purchase = purchases
                            .where((item) => item.uuid == value)
                            .firstOrNull;
                        setState(() {
                          _purchaseUuid = value == null || value.isEmpty
                              ? null
                              : value;
                          if (purchase != null) {
                            _amount.text = purchase.remainingAmount
                                .toStringAsFixed(2);
                          }
                        });
                      },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppDatePickerField(
              label: l10n.date,
              selected: _paymentDate,
              onChanged: (date) => setState(() => _paymentDate = date),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: l10n.amount,
              controller: _amount,
              enabled: !_isEditing,
              keyboardType: TextInputType.number,
              inputFormatters: [_decimalFormatter],
              validator: (value) => _amountValidator(value, selectedPurchase),
            ),
            const SizedBox(height: AppSpacing.md),
            AppDropdownField<String>(
              label: l10n.paymentMethod,
              value: _paymentMethod,
              items: const ['cash', 'card', 'bank_transfer', 'wallet', 'other'],
              itemLabel: (method) => method,
              onChanged: _isEditing
                  ? null
                  : (value) => setState(() => _paymentMethod = value ?? 'cash'),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppSelectorField(
                    label: l10n.cashboxes,
                    value: _cashboxUuid.text,
                    items: cashboxes,
                    search: search.cashboxes,
                    filterLocally: false,
                    itemValue: (cashbox) => cashbox.uuid,
                    itemLabel: (cashbox) => cashbox.name,
                    enabled: !_isEditing,
                    onChanged: (value) {
                      setState(() {
                        _cashboxUuid.text = value ?? '';
                        if ((value ?? '').isNotEmpty) {
                          _bankAccountUuid.clear();
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppSelectorField(
                    label: l10n.bankAccounts,
                    value: _bankAccountUuid.text,
                    items: banks,
                    search: search.bankAccounts,
                    filterLocally: false,
                    itemValue: (bank) => bank.uuid,
                    itemLabel: (bank) =>
                        '${bank.bankName} - ${bank.accountName}',
                    enabled: !_isEditing,
                    onChanged: (value) {
                      setState(() {
                        _bankAccountUuid.text = value ?? '';
                        if ((value ?? '').isNotEmpty) {
                          _cashboxUuid.clear();
                        }
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(label: l10n.referenceNumber, controller: _reference),
            const SizedBox(height: AppSpacing.md),
            AppTextField(label: l10n.notes, controller: _notes, maxLines: 2),
          ],
        ),
      ),
      actions: [
        AppButton.secondary(
          label: l10n.cancel,
          onPressed: action.isSaving
              ? null
              : () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        AppButton.primary(
          label: l10n.save,
          onPressed: action.isSaving ? null : _save,
        ),
      ],
    );
  }

  String? _amountValidator(String? value, PurchaseModel? purchase) {
    final l10n = AppLocalizations.of(context);
    final amount = double.tryParse(value?.trim() ?? '');
    if (amount == null || amount <= 0) {
      return l10n.amountGreaterThanZeroRequired;
    }
    if (!_isEditing && purchase != null && amount > purchase.remainingAmount) {
      return l10n.supplierPaymentCannotExceedPurchaseRemaining;
    }
    if (_cashboxUuid.text.trim().isNotEmpty &&
        _bankAccountUuid.text.trim().isNotEmpty) {
      return l10n.selectCashboxOrBankAccount;
    }
    return null;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final payment = SupplierPaymentModel(
      id: widget.payment?.id,
      uuid: widget.payment?.uuid ?? '',
      supplierUuid: widget.supplier.uuid,
      supplierName: widget.supplier.name,
      purchaseUuid: _purchaseUuid,
      purchaseNumber: widget.payment?.purchaseNumber,
      branchId: widget.payment?.branchId,
      paymentDate: _paymentDate,
      paymentMethod: _paymentMethod,
      cashboxUuid: _emptyToNull(_cashboxUuid.text),
      bankAccountUuid: _emptyToNull(_bankAccountUuid.text),
      referenceNumber: _emptyToNull(_reference.text),
      amount: double.tryParse(_amount.text.trim()) ?? 0,
      notes: _emptyToNull(_notes.text),
      syncVersion: widget.payment?.syncVersion ?? 1,
    );
    final saved = _isEditing
        ? await ref
              .read(inventoryActionControllerProvider.notifier)
              .updateSupplierPayment(payment)
        : await ref
              .read(inventoryActionControllerProvider.notifier)
              .createSupplierPayment(payment);
    if (!mounted) return;
    if (saved == null) {
      await AppToast.show(
        context,
        title: l10n.operationFailed,
        message: ref.read(inventoryActionControllerProvider).errorMessage,
        type: AppToastType.error,
      );
      return;
    }
    await AppToast.show(
      context,
      title: _isEditing
          ? l10n.supplierPaymentUpdated
          : l10n.supplierPaymentRecorded,
      type: AppToastType.success,
    );
    if (mounted) Navigator.of(context, rootNavigator: true).pop(saved);
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static final _decimalFormatter = FilteringTextInputFormatter.allow(
    RegExp(r'^\d*\.?\d{0,2}'),
  );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: FluentTheme.of(context).typography.caption),
          const SizedBox(height: AppSpacing.xxs),
          Text(value),
        ],
      ),
    );
  }
}
