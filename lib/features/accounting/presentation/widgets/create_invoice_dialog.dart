import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_date_time_pickers.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_form_fields.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/providers/reference_selector_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../branches/presentation/providers/branch_context_provider.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/models/invoice_item_model.dart';
import '../../data/models/invoice_model.dart';
import '../../data/models/service_catalog_item_model.dart';
import '../providers/accounting_providers.dart';
import 'finance_widgets.dart';

Future<InvoiceModel?> showCreateInvoiceDialog({
  required BuildContext context,
  required WidgetRef ref,
  InvoiceModel? invoice,
  InvoiceModel? initialInvoice,
}) {
  return showDialog<InvoiceModel?>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        CreateInvoiceDialog(invoice: invoice, initialInvoice: initialInvoice),
  );
}

class CreateInvoiceDialog extends ConsumerStatefulWidget {
  const CreateInvoiceDialog({this.invoice, this.initialInvoice, super.key});

  final InvoiceModel? invoice;
  final InvoiceModel? initialInvoice;

  @override
  ConsumerState<CreateInvoiceDialog> createState() =>
      _CreateInvoiceDialogState();
}

class _CreateInvoiceDialogState extends ConsumerState<CreateInvoiceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _patientUuidController;
  late final TextEditingController _doctorIdController;
  late final TextEditingController _doctorUuidController;
  late final TextEditingController _branchIdController;
  late final TextEditingController _discountValueController;
  late final TextEditingController _taxValueController;
  late final TextEditingController _notesController;
  late DateTime _invoiceDate;
  String? _localErrorMessage;
  String? _discountType;
  late List<_InvoiceItemDraft> _items;
  final _pendingAttachments = <XFile>[];

  InvoiceModel? get _source => widget.invoice ?? widget.initialInvoice;

  @override
  void initState() {
    super.initState();
    final source = _source;
    _patientUuidController = TextEditingController(
      text: source?.patientUuid ?? '',
    );
    _doctorIdController = TextEditingController(
      text: source?.doctorId?.toString() ?? '',
    );
    _doctorUuidController = TextEditingController(
      text: source?.doctorUuid ?? '',
    );
    _branchIdController = TextEditingController(
      text:
          source?.branchId?.toString() ??
          selectedBranchIdValue(
            ref.read(selectedBranchIdProvider),
          )?.toString() ??
          '',
    );
    _discountType = source?.discountType;
    _discountValueController = TextEditingController(
      text: source == null || source.discountValue == 0
          ? ''
          : source.discountValue.toStringAsFixed(2),
    );
    _taxValueController = TextEditingController(
      text: source == null || source.taxValue == 0
          ? ''
          : source.taxValue.toStringAsFixed(2),
    );
    _notesController = TextEditingController(text: source?.notes ?? '');
    _invoiceDate = source?.invoiceDate.toLocal() ?? DateTime.now();
    _items = source?.items.isNotEmpty == true
        ? source!.items.map(_InvoiceItemDraft.fromModel).toList()
        : [_newItemDraft()];
  }

  @override
  void dispose() {
    _patientUuidController.dispose();
    _doctorIdController.dispose();
    _doctorUuidController.dispose();
    _branchIdController.dispose();
    _discountValueController.dispose();
    _taxValueController.dispose();
    _notesController.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(accountingActionControllerProvider);
    final auth = ref.watch(authControllerProvider);
    final patients = ref
        .watch(patientSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final doctors = ref
        .watch(doctorSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final branches = ref
        .watch(branchSelectorProvider)
        .maybeWhen(data: (items) => items, orElse: () => []);
    final referenceSearch = ref.read(referenceSelectorSearchProvider);
    final billingSettings = ref
        .watch(billingSettingsProvider)
        .maybeWhen(
          data: (settings) => settings,
          orElse: () => const BillingSettings(),
        );
    final canDiscount =
        auth.hasPermission(PermissionKeys.financeDiscountsApply) ||
        billingSettings.maxDiscountPercentWithoutManager > 0;
    final canOverridePrice = auth.hasPermission(
      PermissionKeys.financePricesOverride,
    );
    final editing = widget.invoice != null;

    return AppDialog(
      title: editing ? l10n.editInvoice : l10n.createInvoice,
      icon: FluentIcons.invoice,
      maxWidth: 960,
      content: SizedBox(
        height: 620,
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              if (state.errorMessage != null) ...[
                InfoBar(
                  title: Text(l10n.operationFailed),
                  content: Text(state.errorMessage!),
                  severity: InfoBarSeverity.error,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (_localErrorMessage != null) ...[
                InfoBar(
                  title: Text(l10n.operationFailed),
                  content: Text(_localErrorMessage!),
                  severity: InfoBarSeverity.error,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  SizedBox(
                    width: 270,
                    child: AppSelectorField(
                      label: l10n.patient,
                      value: _patientUuidController.text,
                      items: patients,
                      search: referenceSearch.patients,
                      filterLocally: false,
                      itemValue: (patient) => patient.uuid,
                      itemLabel: (patient) => patient.fullName,
                      onChanged: (value) {
                        _patientUuidController.text = value ?? '';
                      },
                      validator: _required(l10n),
                    ),
                  ),
                  SizedBox(
                    width: 140,
                    child: AppSelectorField(
                      label: l10n.doctor,
                      value: _doctorSelectorValue(doctors),
                      items: doctors,
                      search: referenceSearch.doctors,
                      filterLocally: false,
                      itemValue: (doctor) => doctor.uuid,
                      itemLabel: (doctor) => doctor.name,
                      onChanged: (value) {
                        _doctorUuidController.text = value ?? '';
                      },
                      onItemSelected: (doctor) {
                        _doctorIdController.text = doctor?.id?.toString() ?? '';
                        _doctorUuidController.text = doctor?.uuid ?? '';
                      },
                    ),
                  ),
                  SizedBox(
                    width: 140,
                    child: AppSelectorField(
                      label: l10n.branch,
                      value: _branchIdController.text,
                      items: branches,
                      search: referenceSearch.branches,
                      filterLocally: false,
                      itemValue: (branch) => branch.id.toString(),
                      itemLabel: (branch) => branch.name,
                      onChanged: (value) {
                        _branchIdController.text = value ?? '';
                      },
                    ),
                  ),
                  SizedBox(
                    width: 190,
                    child: _ReadonlyStatusField(
                      label: l10n.status,
                      status: _source?.status ?? 'unpaid',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: 260,
                child: AppDatePickerField(
                  label: l10n.invoiceDate,
                  selected: _invoiceDate,
                  onChanged: (date) => setState(() {
                    _invoiceDate = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      _invoiceDate.hour,
                      _invoiceDate.minute,
                    );
                  }),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(l10n.invoiceItems),
              const SizedBox(height: AppSpacing.sm),
              for (var index = 0; index < _items.length; index++) ...[
                _InvoiceItemRow(
                  draft: _items[index],
                  canDiscount: canDiscount,
                  canOverridePrice: canOverridePrice,
                  allowInvoicePriceEditing:
                      billingSettings.allowInvoicePriceEditing,
                  showDentalServiceQuantity:
                      billingSettings.showDentalServiceQuantity,
                  canRemove: _items.length > 1,
                  onRemove: () => setState(() {
                    _items.removeAt(index).dispose();
                  }),
                  onChanged: () => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppButton.secondary(
                label: l10n.addInvoiceItem,
                icon: FluentIcons.add,
                compact: true,
                onPressed: () => setState(() => _items.add(_newItemDraft())),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  SizedBox(
                    width: 180,
                    child: AppDropdownField<String>(
                      label: l10n.discountType,
                      value: _discountType,
                      enabled: canDiscount,
                      placeholder: l10n.select,
                      items: const ['fixed', 'percentage'],
                      itemLabel: (value) =>
                          value == 'percentage' ? l10n.percentage : l10n.fixed,
                      onChanged: (value) =>
                          setState(() => _discountType = value),
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: AppTextField(
                      label: l10n.discount,
                      controller: _discountValueController,
                      enabled: canDiscount,
                      keyboardType: TextInputType.number,
                      inputFormatters: _decimalInputFormatters,
                      validator: (value) => _nonNegativeValidator(
                        context,
                        value,
                        allowEmpty: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: AppTextField(
                      label: l10n.tax,
                      controller: _taxValueController,
                      keyboardType: TextInputType.number,
                      inputFormatters: _decimalInputFormatters,
                      validator: (value) => _nonNegativeValidator(
                        context,
                        value,
                        allowEmpty: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.xs,
                children: [
                  Text('${l10n.subtotal}: ${money(_subtotal)}'),
                  Text('${l10n.discount}: ${money(_invoiceDiscount)}'),
                  Text('${l10n.tax}: ${money(_invoiceTax)}'),
                  Text('${l10n.total}: ${money(_total)}'),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: l10n.notes,
                controller: _notesController,
                maxLines: 3,
              ),
              const SizedBox(height: AppSpacing.md),
              _InvoiceAttachmentsDraft(
                files: _pendingAttachments,
                onAdd: _pickAttachments,
                onRemove: (file) =>
                    setState(() => _pendingAttachments.remove(file)),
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
          label: l10n.save,
          icon: FluentIcons.save,
          onPressed: state.isSaving ? null : _save,
        ),
      ],
    );
  }

  double get _total {
    final lineTotal = _items.fold<double>(0, (sum, item) => sum + item.total);
    return (lineTotal - _invoiceDiscount + _invoiceTax)
        .clamp(0, double.infinity)
        .toDouble();
  }

  double get _subtotal {
    return _items.fold<double>(
      0,
      (sum, item) => sum + item.quantity * item.unitPrice,
    );
  }

  double get _invoiceDiscount {
    final subtotal = _subtotal;
    final discountValue = double.tryParse(_discountValueController.text) ?? 0;
    return _discountType == 'percentage'
        ? subtotal * discountValue.clamp(0, 100) / 100
        : _discountType == 'fixed'
        ? discountValue.clamp(0, subtotal)
        : 0;
  }

  double get _invoiceTax {
    return double.tryParse(_taxValueController.text) ?? 0;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _localErrorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final validationError = _validateFinancialRules(context);
    if (validationError != null) {
      setState(() => _localErrorMessage = validationError);
      return;
    }

    final invoice = InvoiceModel(
      id: widget.invoice?.id,
      uuid: widget.invoice?.uuid ?? _source?.uuid ?? '',
      patientId: widget.invoice?.patientId ?? _source?.patientId,
      patientUuid: _patientUuidController.text.trim(),
      patientName: widget.invoice?.patientName ?? _source?.patientName,
      doctorId: int.tryParse(_doctorIdController.text.trim()),
      doctorUuid: _doctorUuidController.text.trim().isEmpty
          ? null
          : _doctorUuidController.text.trim(),
      branchId:
          int.tryParse(_branchIdController.text.trim()) ??
          selectedBranchIdValue(ref.read(selectedBranchIdProvider)),
      invoiceNumber: widget.invoice?.invoiceNumber ?? _source?.invoiceNumber,
      invoiceDate: _invoiceDate,
      subtotal: _subtotal,
      discountType: _discountType,
      discountValue: double.tryParse(_discountValueController.text) ?? 0,
      taxValue: double.tryParse(_taxValueController.text) ?? 0,
      total: _total,
      paidAmount: widget.invoice?.paidAmount ?? _source?.paidAmount ?? 0,
      remainingAmount: widget.invoice?.remainingAmount ?? _total,
      status: widget.invoice?.status ?? _source?.status ?? 'unpaid',
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      items: _items.map((item) => item.toModel()).toList(),
      syncVersion: widget.invoice?.syncVersion ?? _source?.syncVersion ?? 1,
    );

    final saved = widget.invoice == null
        ? await ref
              .read(accountingActionControllerProvider.notifier)
              .createInvoice(invoice)
        : await ref
              .read(accountingActionControllerProvider.notifier)
              .updateInvoice(invoice);

    if (saved != null && mounted) {
      final uploaded = await _uploadPendingAttachments(saved);
      if (!uploaded || !mounted) {
        return;
      }
      await AppToast.show(
        context,
        title: l10n.invoiceSaved,
        type: AppToastType.success,
      );
      if (mounted) Navigator.of(context, rootNavigator: true).pop(saved);
    }
  }

  Future<void> _pickAttachments() async {
    final files = await openFiles();
    if (files.isEmpty || !mounted) {
      return;
    }
    setState(() => _pendingAttachments.addAll(files));
  }

  Future<bool> _uploadPendingAttachments(InvoiceModel invoice) async {
    if (_pendingAttachments.isEmpty) {
      return true;
    }
    final l10n = AppLocalizations.of(context);
    final failed = <String>[];
    for (final file in List<XFile>.from(_pendingAttachments)) {
      try {
        await ref
            .read(accountingRepositoryProvider)
            .uploadInvoiceAttachment(
              invoiceUuid: invoice.uuid,
              filePath: file.path,
              filename: file.name,
              title: file.name,
            );
        if (mounted) {
          setState(() => _pendingAttachments.remove(file));
        }
      } catch (_) {
        failed.add(file.name);
      }
    }
    if (failed.isEmpty) {
      ref.invalidate(invoiceDetailsProvider(invoice.uuid));
      return true;
    }
    if (!mounted) {
      return false;
    }
    await AppToast.show(
      context,
      title: l10n.attachmentsUploadFailed,
      message: failed.join(', '),
      type: AppToastType.error,
    );
    return false;
  }

  FormFieldValidator<String> _required(AppLocalizations l10n) {
    return (value) =>
        value == null || value.trim().isEmpty ? l10n.requiredField : null;
  }

  String _doctorSelectorValue(List<dynamic> doctors) {
    if (_doctorUuidController.text.isNotEmpty) {
      return _doctorUuidController.text;
    }
    final doctorId = int.tryParse(_doctorIdController.text.trim());
    if (doctorId == null) {
      return '';
    }
    for (final doctor in doctors) {
      if (doctor.id == doctorId) {
        return doctor.uuid;
      }
    }
    return '';
  }

  _InvoiceItemDraft _newItemDraft() {
    final source = _source;
    return _InvoiceItemDraft(
      defaultVisitId: source?.visitId,
      defaultVisitUuid: source?.visitUuid,
    );
  }

  String? _validateFinancialRules(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final subtotal = _subtotal;
    final invoiceDiscount = _invoiceDiscountInput;
    if (_discountType == 'percentage' && invoiceDiscount > 100) {
      return l10n.percentageDiscountCannotExceed100;
    }
    if (_discountType == 'fixed' && invoiceDiscount > subtotal) {
      return l10n.invoiceDiscountCannotExceedSubtotal;
    }

    for (final item in _items) {
      final lineSubtotal = item.quantity * item.unitPrice;
      if (item.serviceId != null && item.unitPrice <= 0) {
        return l10n.invoiceServiceMissingPrice;
      }
      if (item.discount > lineSubtotal) {
        return l10n.lineDiscountCannotExceedSubtotal;
      }
    }

    return null;
  }

  double get _invoiceDiscountInput =>
      double.tryParse(_discountValueController.text) ?? 0;
}

class _ReadonlyStatusField extends StatelessWidget {
  const _ReadonlyStatusField({required this.label, required this.status});

  final String label;
  final String status;

  @override
  Widget build(BuildContext context) {
    return InfoLabel(
      label: label,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 32),
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          border: Border.all(
            color: FluentTheme.of(context).resources.controlStrokeColorDefault,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: InvoiceStatusBadge(status: status),
      ),
    );
  }
}

class _InvoiceItemRow extends ConsumerWidget {
  const _InvoiceItemRow({
    required this.draft,
    required this.canDiscount,
    required this.canOverridePrice,
    required this.allowInvoicePriceEditing,
    required this.showDentalServiceQuantity,
    required this.canRemove,
    required this.onRemove,
    required this.onChanged,
  });

  final _InvoiceItemDraft draft;
  final bool canDiscount;
  final bool canOverridePrice;
  final bool allowInvoicePriceEditing;
  final bool showDentalServiceQuantity;
  final bool canRemove;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final services = ref
        .watch(serviceCatalogProvider)
        .maybeWhen(
          data: (items) => items,
          orElse: () => const <ServiceCatalogItemModel>[],
        );
    final referenceSearch = ref.read(referenceSelectorSearchProvider);
    final selectedService = _serviceById(services, draft.serviceId);
    final priceCanBeEdited =
        draft.serviceId == null ||
        (canOverridePrice && allowInvoicePriceEditing);
    final hasLabWork = selectedService?.requiresLabWork ?? draft.hasLabWork;
    final showOverrideReason =
        canOverridePrice && selectedService != null && draft.hasPriceOverride;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: draft.isDentalTreatmentItem
            ? FluentTheme.of(context).resources.subtleFillColorSecondary
            : null,
        border: Border.all(
          color: FluentTheme.of(context).resources.controlStrokeColorDefault,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              if (draft.isDentalTreatmentItem) ...[
                SizedBox(
                  width: 90,
                  child: _ReadonlyValueField(
                    label: l10n.tooth,
                    value: draft.toothLabel,
                  ),
                ),
                SizedBox(
                  width: 105,
                  child: _ReadonlyValueField(
                    label: l10n.surface,
                    value: draft.surfaceLabel,
                  ),
                ),
              ],
              SizedBox(
                width: 230,
                child: AppSelectorField<ServiceCatalogItemModel>(
                  label: l10n.service,
                  value: draft.serviceId?.toString() ?? '',
                  items: services,
                  search: referenceSearch.services,
                  filterLocally: false,
                  itemValue: (service) => service.id.toString(),
                  itemLabel: (service) => service.name,
                  onChanged: (value) {
                    draft.serviceId = int.tryParse(value ?? '');
                  },
                  onItemSelected: (service) {
                    draft.serviceId = service?.id;
                    draft.priceEditable = service?.priceEditable ?? true;
                    draft.hasLabWork = service?.requiresLabWork ?? false;
                    draft.catalogUnitPrice = service?.defaultUnitPrice;
                    if (service != null) {
                      if (draft.descriptionController.text.trim().isEmpty) {
                        draft.descriptionController.text = service.name;
                      }
                      if (!canOverridePrice ||
                          draft.unitPriceController.text.trim().isEmpty ||
                          draft.unitPrice <= 0) {
                        draft.unitPriceController.text = service
                            .defaultUnitPrice
                            .toStringAsFixed(2);
                      }
                    } else {
                      draft.catalogUnitPrice = null;
                    }
                    onChanged();
                  },
                ),
              ),
              SizedBox(
                width: 260,
                child: AppTextField(
                  label: l10n.description,
                  controller: draft.descriptionController,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? l10n.requiredField
                      : null,
                  onChanged: (_) => onChanged(),
                ),
              ),
              if (!draft.isDentalTreatmentItem || showDentalServiceQuantity)
                SizedBox(
                  width: 90,
                  child: AppTextField(
                    label: l10n.quantity,
                    controller: draft.quantityController,
                    keyboardType: TextInputType.number,
                    inputFormatters: _decimalInputFormatters,
                    validator: (value) => _positiveValidator(context, value),
                    onChanged: (_) => onChanged(),
                  ),
                ),
              SizedBox(
                width: 125,
                child: AppTextField(
                  label: l10n.unitPrice,
                  controller: draft.unitPriceController,
                  enabled: priceCanBeEdited,
                  keyboardType: TextInputType.number,
                  inputFormatters: _decimalInputFormatters,
                  validator: (value) => _nonNegativeValidator(context, value),
                  onChanged: (_) => onChanged(),
                ),
              ),
              SizedBox(
                width: 110,
                child: AppTextField(
                  label: l10n.discount,
                  controller: draft.discountController,
                  enabled: canDiscount,
                  keyboardType: TextInputType.number,
                  inputFormatters: _decimalInputFormatters,
                  validator: (value) {
                    final nonNegative = _nonNegativeValidator(
                      context,
                      value,
                      allowEmpty: true,
                    );
                    if (nonNegative != null) return nonNegative;
                    final discount = double.tryParse(value ?? '') ?? 0;
                    final lineSubtotal = draft.quantity * draft.unitPrice;
                    if (discount > lineSubtotal) {
                      return l10n.discountExceedsLineSubtotal;
                    }
                    return null;
                  },
                  onChanged: (_) => onChanged(),
                ),
              ),
              SizedBox(
                width: 95,
                child: AppTextField(
                  label: l10n.tax,
                  controller: draft.taxController,
                  keyboardType: TextInputType.number,
                  inputFormatters: _decimalInputFormatters,
                  validator: (value) =>
                      _nonNegativeValidator(context, value, allowEmpty: true),
                  onChanged: (_) => onChanged(),
                ),
              ),
              SizedBox(
                width: 115,
                child: _ReadonlyValueField(
                  label: l10n.total,
                  value: money(draft.total),
                ),
              ),
              if (hasLabWork)
                const Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Icon(FluentIcons.test_beaker, size: 16),
                ),
              IconButton(
                icon: const Icon(FluentIcons.delete),
                onPressed: canRemove ? onRemove : null,
              ),
            ],
          ),
          if (showOverrideReason) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: 420,
              child: AppTextField(
                label: l10n.priceOverrideReason,
                controller: draft.priceOverrideReasonController,
                maxLines: 2,
                onChanged: (_) => onChanged(),
              ),
            ),
          ],
          if (hasLabWork &&
              draft.clinicalLabCaseId == null &&
              (draft.clinicalLabCaseUuid == null ||
                  draft.clinicalLabCaseUuid!.trim().isEmpty)) ...[
            const SizedBox(height: AppSpacing.sm),
            InfoBar(
              title: Text(l10n.labWorks),
              content: Text(l10n.labCaseRequiredForService),
              severity: InfoBarSeverity.warning,
            ),
          ],
        ],
      ),
    );
  }
}

class _ReadonlyValueField extends StatelessWidget {
  const _ReadonlyValueField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return InfoLabel(
      label: label,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 32),
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          color: FluentTheme.of(context).resources.controlFillColorDisabled,
          border: Border.all(
            color: FluentTheme.of(context).resources.controlStrokeColorDefault,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

class _InvoiceAttachmentsDraft extends StatelessWidget {
  const _InvoiceAttachmentsDraft({
    required this.files,
    required this.onAdd,
    required this.onRemove,
  });

  final List<XFile> files;
  final VoidCallback onAdd;
  final ValueChanged<XFile> onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InfoLabel(
      label: l10n.invoiceAttachments,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppButton.secondary(
            label: l10n.addAttachments,
            icon: FluentIcons.attach,
            compact: true,
            onPressed: onAdd,
          ),
          if (files.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            for (final file in files)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  children: [
                    const Icon(FluentIcons.attach, size: 16),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        file.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(FluentIcons.delete),
                      onPressed: () => onRemove(file),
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

class _InvoiceItemDraft {
  _InvoiceItemDraft({
    InvoiceItemModel? item,
    int? defaultVisitId,
    String? defaultVisitUuid,
  }) : id = item?.id,
       serviceId = item?.serviceId,
       priceEditable = true,
       treatmentPlanItemId = item?.treatmentPlanItemId,
       visitId = item?.visitId ?? defaultVisitId,
       visitUuid = item?.visitUuid ?? defaultVisitUuid,
       clinicalLabCaseId = item?.clinicalLabCaseId,
       clinicalLabCaseUuid = item?.clinicalLabCaseUuid,
       hasLabWork = item?.hasLabWork ?? false,
       toothController = TextEditingController(text: item?.toothNumber ?? ''),
       surfaceController = TextEditingController(text: item?.surface ?? ''),
       catalogUnitPrice = item?.catalogUnitPrice,
       descriptionController = TextEditingController(
         text: item?.description ?? '',
       ),
       quantityController = TextEditingController(
         text: item?.quantity.toString() ?? '1',
       ),
       unitPriceController = TextEditingController(
         text: item?.unitPrice.toString() ?? '',
       ),
       discountController = TextEditingController(
         text: item == null || item.discountValue == 0
             ? ''
             : item.discountValue.toString(),
       ),
       taxController = TextEditingController(
         text: item == null || item.taxValue == 0
             ? ''
             : item.taxValue.toString(),
       ),
       priceOverrideReasonController = TextEditingController(
         text: item?.priceOverrideReason ?? '',
       );

  factory _InvoiceItemDraft.fromModel(InvoiceItemModel item) {
    return _InvoiceItemDraft(item: item);
  }

  final int? id;
  int? serviceId;
  bool priceEditable;
  double? catalogUnitPrice;
  final int? treatmentPlanItemId;
  final int? visitId;
  final String? visitUuid;
  final int? clinicalLabCaseId;
  final String? clinicalLabCaseUuid;
  bool hasLabWork;
  final TextEditingController toothController;
  final TextEditingController surfaceController;
  final TextEditingController descriptionController;
  final TextEditingController quantityController;
  final TextEditingController unitPriceController;
  final TextEditingController discountController;
  final TextEditingController taxController;
  final TextEditingController priceOverrideReasonController;

  double get quantity =>
      isDentalTreatmentItem ? 1 : double.tryParse(quantityController.text) ?? 1;
  double get unitPrice => double.tryParse(unitPriceController.text) ?? 0;
  double get discount => double.tryParse(discountController.text) ?? 0;
  double get tax => double.tryParse(taxController.text) ?? 0;
  bool get hasPriceOverride =>
      catalogUnitPrice != null &&
      ((unitPrice * 100).round() != (catalogUnitPrice! * 100).round());
  bool get isDentalTreatmentItem =>
      toothController.text.trim().isNotEmpty ||
      visitId != null ||
      visitUuid != null;
  String get toothLabel {
    final value = toothController.text.trim();
    return value.isEmpty ? '-' : value;
  }

  String get surfaceLabel {
    final value = surfaceController.text.trim();
    return value.isEmpty ? '-' : value;
  }

  double get total => (quantity * unitPrice - discount + tax)
      .clamp(0, double.infinity)
      .toDouble();

  InvoiceItemModel toModel() {
    return InvoiceItemModel(
      id: id,
      serviceId: serviceId,
      treatmentPlanItemId: treatmentPlanItemId,
      visitId: visitId,
      visitUuid: visitUuid,
      clinicalLabCaseId: clinicalLabCaseId,
      clinicalLabCaseUuid: clinicalLabCaseUuid,
      hasLabWork: hasLabWork,
      toothNumber: toothController.text.trim().isEmpty
          ? null
          : toothController.text.trim(),
      surface: surfaceController.text.trim().isEmpty
          ? null
          : surfaceController.text.trim(),
      description: descriptionController.text.trim(),
      quantity: quantity,
      unitPrice: unitPrice,
      catalogUnitPrice: catalogUnitPrice,
      priceOverrideReason: priceOverrideReasonController.text.trim().isEmpty
          ? null
          : priceOverrideReasonController.text.trim(),
      discountValue: discount,
      taxValue: tax,
      total: total,
    );
  }

  void dispose() {
    toothController.dispose();
    surfaceController.dispose();
    descriptionController.dispose();
    quantityController.dispose();
    unitPriceController.dispose();
    discountController.dispose();
    taxController.dispose();
    priceOverrideReasonController.dispose();
  }
}

final _decimalInputFormatters = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
];

String? _positiveValidator(BuildContext context, String? value) {
  final amount = double.tryParse(value ?? '');
  if (amount == null || amount <= 0) {
    return AppLocalizations.of(context).amountGreaterThanZeroRequired;
  }
  return null;
}

String? _nonNegativeValidator(
  BuildContext context,
  String? value, {
  bool allowEmpty = false,
}) {
  final text = value?.trim() ?? '';
  if (text.isEmpty && allowEmpty) return null;
  final amount = double.tryParse(text);
  if (amount == null || amount < 0) {
    return AppLocalizations.of(context).negativeAmountsNotAllowed;
  }
  return null;
}

ServiceCatalogItemModel? _serviceById(
  List<ServiceCatalogItemModel> services,
  int? id,
) {
  if (id == null) return null;
  for (final service in services) {
    if (service.id == id) {
      return service;
    }
  }
  return null;
}
