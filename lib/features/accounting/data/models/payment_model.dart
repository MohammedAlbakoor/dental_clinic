import 'finance_sync_status.dart';

class PaymentModel {
  const PaymentModel({
    required this.uuid,
    required this.patientUuid,
    required this.amount,
    required this.paymentMethod,
    required this.paymentDate,
    this.id,
    this.patientId,
    this.patientName,
    this.invoiceId,
    this.invoiceUuid,
    this.invoiceNumber,
    this.invoiceTotal,
    this.invoicePaidAmount,
    this.invoiceRemainingAmount,
    this.invoiceStatus,
    this.refundedPaymentId,
    this.refundedPaymentUuid,
    this.branchId,
    this.cashboxId,
    this.cashboxUuid,
    this.bankAccountId,
    this.bankAccountUuid,
    this.isRefund = false,
    this.referenceNumber,
    this.notes,
    this.syncVersion = 1,
    this.createdAt,
    this.updatedAt,
    this.syncStatus = FinanceSyncStatus.synced,
    this.serverConflict,
  });

  final int? id;
  final String uuid;
  final int? patientId;
  final String patientUuid;
  final String? patientName;
  final int? invoiceId;
  final String? invoiceUuid;
  final String? invoiceNumber;
  final double? invoiceTotal;
  final double? invoicePaidAmount;
  final double? invoiceRemainingAmount;
  final String? invoiceStatus;
  final int? refundedPaymentId;
  final String? refundedPaymentUuid;
  final int? branchId;
  final int? cashboxId;
  final String? cashboxUuid;
  final int? bankAccountId;
  final String? bankAccountUuid;
  final double amount;
  final String paymentMethod;
  final DateTime paymentDate;
  final bool isRefund;
  final String? referenceNumber;
  final String? notes;
  final int syncVersion;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final FinanceSyncStatus syncStatus;
  final Map<String, dynamic>? serverConflict;

  bool get hasPendingSync => syncStatus != FinanceSyncStatus.synced;

  PaymentModel copyWith({
    int? id,
    String? uuid,
    int? patientId,
    String? patientUuid,
    String? patientName,
    int? invoiceId,
    String? invoiceUuid,
    String? invoiceNumber,
    double? invoiceTotal,
    double? invoicePaidAmount,
    double? invoiceRemainingAmount,
    String? invoiceStatus,
    int? refundedPaymentId,
    String? refundedPaymentUuid,
    int? branchId,
    int? cashboxId,
    String? cashboxUuid,
    int? bankAccountId,
    String? bankAccountUuid,
    double? amount,
    String? paymentMethod,
    DateTime? paymentDate,
    bool? isRefund,
    String? referenceNumber,
    String? notes,
    int? syncVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
    FinanceSyncStatus? syncStatus,
    Map<String, dynamic>? serverConflict,
  }) {
    return PaymentModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      patientId: patientId ?? this.patientId,
      patientUuid: patientUuid ?? this.patientUuid,
      patientName: patientName ?? this.patientName,
      invoiceId: invoiceId ?? this.invoiceId,
      invoiceUuid: invoiceUuid ?? this.invoiceUuid,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      invoiceTotal: invoiceTotal ?? this.invoiceTotal,
      invoicePaidAmount: invoicePaidAmount ?? this.invoicePaidAmount,
      invoiceRemainingAmount:
          invoiceRemainingAmount ?? this.invoiceRemainingAmount,
      invoiceStatus: invoiceStatus ?? this.invoiceStatus,
      refundedPaymentId: refundedPaymentId ?? this.refundedPaymentId,
      refundedPaymentUuid: refundedPaymentUuid ?? this.refundedPaymentUuid,
      branchId: branchId ?? this.branchId,
      cashboxId: cashboxId ?? this.cashboxId,
      cashboxUuid: cashboxUuid ?? this.cashboxUuid,
      bankAccountId: bankAccountId ?? this.bankAccountId,
      bankAccountUuid: bankAccountUuid ?? this.bankAccountUuid,
      amount: amount ?? this.amount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentDate: paymentDate ?? this.paymentDate,
      isRefund: isRefund ?? this.isRefund,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      notes: notes ?? this.notes,
      syncVersion: syncVersion ?? this.syncVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      serverConflict: serverConflict ?? this.serverConflict,
    );
  }

  factory PaymentModel.fromJson(
    Map<String, dynamic> json, {
    FinanceSyncStatus syncStatus = FinanceSyncStatus.synced,
    Map<String, dynamic>? serverConflict,
  }) {
    return PaymentModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      patientId: int.tryParse(json['patient_id']?.toString() ?? ''),
      patientUuid: json['patient_uuid']?.toString() ?? '',
      patientName: json['patient_name']?.toString(),
      invoiceId: int.tryParse(json['invoice_id']?.toString() ?? ''),
      invoiceUuid: json['invoice_uuid']?.toString(),
      invoiceNumber: json['invoice_number']?.toString(),
      invoiceTotal: double.tryParse(json['invoice_total']?.toString() ?? ''),
      invoicePaidAmount: double.tryParse(
        json['invoice_paid_amount']?.toString() ?? '',
      ),
      invoiceRemainingAmount: double.tryParse(
        json['invoice_remaining_amount']?.toString() ?? '',
      ),
      invoiceStatus: json['invoice_status']?.toString(),
      refundedPaymentId: int.tryParse(
        json['refunded_payment_id']?.toString() ?? '',
      ),
      refundedPaymentUuid: json['refunded_payment_uuid']?.toString(),
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      cashboxId: int.tryParse(json['cashbox_id']?.toString() ?? ''),
      cashboxUuid: json['cashbox_uuid']?.toString(),
      bankAccountId: int.tryParse(json['bank_account_id']?.toString() ?? ''),
      bankAccountUuid: json['bank_account_uuid']?.toString(),
      amount: double.tryParse(json['amount']?.toString() ?? '') ?? 0,
      paymentMethod: json['payment_method']?.toString() ?? 'cash',
      paymentDate:
          DateTime.tryParse(json['payment_date']?.toString() ?? '') ??
          DateTime.now(),
      isRefund:
          json['is_refund'] == true ||
          json['is_refund']?.toString() == '1' ||
          json['is_refund']?.toString() == 'true',
      referenceNumber: json['reference_number']?.toString(),
      notes: json['notes']?.toString(),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      syncStatus: syncStatus,
      serverConflict: serverConflict,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'uuid': uuid,
    'patient_id': patientId,
    'patient_uuid': patientUuid,
    'patient_name': patientName,
    'invoice_id': invoiceId,
    'invoice_uuid': invoiceUuid,
    'invoice_number': invoiceNumber,
    'invoice_total': invoiceTotal,
    'invoice_paid_amount': invoicePaidAmount,
    'invoice_remaining_amount': invoiceRemainingAmount,
    'invoice_status': invoiceStatus,
    'refunded_payment_id': refundedPaymentId,
    'refunded_payment_uuid': refundedPaymentUuid,
    'branch_id': branchId,
    'cashbox_id': cashboxId,
    'cashbox_uuid': cashboxUuid,
    'bank_account_id': bankAccountId,
    'bank_account_uuid': bankAccountUuid,
    'amount': amount,
    'is_refund': isRefund,
    'payment_method': paymentMethod,
    'payment_date': paymentDate.toIso8601String(),
    'reference_number': referenceNumber,
    'notes': notes,
    'sync_version': syncVersion,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };

  Map<String, Object?> toPayload({bool includeSyncVersion = false}) => {
    'patient_id': patientId,
    'patient_uuid': patientUuid,
    'invoice_id': invoiceId,
    'invoice_uuid': invoiceUuid,
    'refunded_payment_id': refundedPaymentId,
    'refunded_payment_uuid': refundedPaymentUuid,
    'branch_id': branchId,
    'cashbox_id': cashboxId,
    'cashbox_uuid': cashboxUuid,
    'bank_account_id': bankAccountId,
    'bank_account_uuid': bankAccountUuid,
    'amount': amount,
    'is_refund': isRefund,
    'payment_method': paymentMethod,
    'payment_date': paymentDate.toIso8601String(),
    'reference_number': referenceNumber,
    'notes': notes,
    if (includeSyncVersion) 'sync_version': syncVersion,
  };
}
