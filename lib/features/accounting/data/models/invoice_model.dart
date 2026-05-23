import 'finance_sync_status.dart';
import 'invoice_attachment_model.dart';
import 'invoice_item_model.dart';
import 'payment_model.dart';

class InvoiceModel {
  const InvoiceModel({
    required this.uuid,
    required this.patientUuid,
    required this.invoiceDate,
    required this.status,
    this.id,
    this.patientId,
    this.patientName,
    this.visitId,
    this.visitUuid,
    this.doctorId,
    this.doctorUuid,
    this.branchId,
    this.invoiceNumber,
    this.dueDate,
    this.subtotal = 0,
    this.discountType,
    this.discountValue = 0,
    this.taxValue = 0,
    this.total = 0,
    this.paidAmount = 0,
    this.remainingAmount = 0,
    this.notes,
    this.items = const [],
    this.payments = const [],
    this.attachments = const [],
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
  final int? visitId;
  final String? visitUuid;
  final int? doctorId;
  final String? doctorUuid;
  final int? branchId;
  final String? invoiceNumber;
  final DateTime invoiceDate;
  final DateTime? dueDate;
  final double subtotal;
  final String? discountType;
  final double discountValue;
  final double taxValue;
  final double total;
  final double paidAmount;
  final double remainingAmount;
  final String status;
  final String? notes;
  final List<InvoiceItemModel> items;
  final List<PaymentModel> payments;
  final List<InvoiceAttachmentModel> attachments;
  final int syncVersion;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final FinanceSyncStatus syncStatus;
  final Map<String, dynamic>? serverConflict;

  bool get hasPendingSync => syncStatus != FinanceSyncStatus.synced;
  bool get hasConflict => syncStatus == FinanceSyncStatus.conflict;

  InvoiceModel copyWith({
    int? id,
    String? uuid,
    int? patientId,
    String? patientUuid,
    String? patientName,
    int? visitId,
    String? visitUuid,
    int? doctorId,
    String? doctorUuid,
    int? branchId,
    String? invoiceNumber,
    DateTime? invoiceDate,
    DateTime? dueDate,
    double? subtotal,
    String? discountType,
    double? discountValue,
    double? taxValue,
    double? total,
    double? paidAmount,
    double? remainingAmount,
    String? status,
    String? notes,
    List<InvoiceItemModel>? items,
    List<PaymentModel>? payments,
    List<InvoiceAttachmentModel>? attachments,
    int? syncVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
    FinanceSyncStatus? syncStatus,
    Map<String, dynamic>? serverConflict,
  }) {
    return InvoiceModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      patientId: patientId ?? this.patientId,
      patientUuid: patientUuid ?? this.patientUuid,
      patientName: patientName ?? this.patientName,
      visitId: visitId ?? this.visitId,
      visitUuid: visitUuid ?? this.visitUuid,
      doctorId: doctorId ?? this.doctorId,
      doctorUuid: doctorUuid ?? this.doctorUuid,
      branchId: branchId ?? this.branchId,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      dueDate: dueDate ?? this.dueDate,
      subtotal: subtotal ?? this.subtotal,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      taxValue: taxValue ?? this.taxValue,
      total: total ?? this.total,
      paidAmount: paidAmount ?? this.paidAmount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      items: items ?? this.items,
      payments: payments ?? this.payments,
      attachments: attachments ?? this.attachments,
      syncVersion: syncVersion ?? this.syncVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      serverConflict: serverConflict ?? this.serverConflict,
    );
  }

  factory InvoiceModel.fromJson(
    Map<String, dynamic> json, {
    FinanceSyncStatus syncStatus = FinanceSyncStatus.synced,
    Map<String, dynamic>? serverConflict,
  }) {
    return InvoiceModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      patientId: int.tryParse(json['patient_id']?.toString() ?? ''),
      patientUuid: json['patient_uuid']?.toString() ?? '',
      patientName: json['patient_name']?.toString(),
      visitId: int.tryParse(json['visit_id']?.toString() ?? ''),
      visitUuid: json['visit_uuid']?.toString(),
      doctorId: int.tryParse(json['doctor_id']?.toString() ?? ''),
      doctorUuid: json['doctor_uuid']?.toString(),
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      invoiceNumber: json['invoice_number']?.toString(),
      invoiceDate:
          DateTime.tryParse(json['invoice_date']?.toString() ?? '') ??
          DateTime.now(),
      dueDate: DateTime.tryParse(json['due_date']?.toString() ?? ''),
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '') ?? 0,
      discountType: json['discount_type']?.toString(),
      discountValue:
          double.tryParse(json['discount_value']?.toString() ?? '') ?? 0,
      taxValue: double.tryParse(json['tax_value']?.toString() ?? '') ?? 0,
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0,
      paidAmount: double.tryParse(json['paid_amount']?.toString() ?? '') ?? 0,
      remainingAmount:
          double.tryParse(json['remaining_amount']?.toString() ?? '') ?? 0,
      status: json['status']?.toString() ?? 'unpaid',
      notes: json['notes']?.toString(),
      items: [
        for (final item in json['items'] is List ? json['items'] as List : [])
          if (item is Map<String, dynamic>) InvoiceItemModel.fromJson(item),
      ],
      payments: [
        for (final item
            in json['payments'] is List ? json['payments'] as List : [])
          if (item is Map<String, dynamic>) PaymentModel.fromJson(item),
      ],
      attachments: [
        for (final item
            in json['attachments'] is List ? json['attachments'] as List : [])
          if (item is Map<String, dynamic>)
            InvoiceAttachmentModel.fromJson(item),
      ],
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
    'visit_id': visitId,
    'visit_uuid': visitUuid,
    'doctor_id': doctorId,
    'doctor_uuid': doctorUuid,
    'branch_id': branchId,
    'invoice_number': invoiceNumber,
    'invoice_date': invoiceDate.toIso8601String(),
    'due_date': dueDate?.toIso8601String(),
    'subtotal': subtotal,
    'discount_type': discountType,
    'discount_value': discountValue,
    'tax_value': taxValue,
    'total': total,
    'paid_amount': paidAmount,
    'remaining_amount': remainingAmount,
    'status': status,
    'notes': notes,
    'items': items.map((item) => item.toJson()).toList(),
    'payments': payments.map((payment) => payment.toJson()).toList(),
    'attachments': attachments
        .map((attachment) => attachment.toJson())
        .toList(),
    'sync_version': syncVersion,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };

  Map<String, Object?> toPayload({bool includeSyncVersion = false}) => {
    'patient_id': patientId,
    'patient_uuid': patientUuid,
    'visit_id': visitId,
    'visit_uuid': visitUuid,
    'doctor_id': doctorId,
    'doctor_uuid': doctorUuid,
    'branch_id': branchId,
    'invoice_date': invoiceDate.toIso8601String(),
    'due_date': dueDate?.toIso8601String(),
    'discount_type': discountType,
    'discount_value': discountValue,
    'tax_value': taxValue,
    'notes': notes,
    'items': items.map((item) => item.toPayload()).toList(),
    if (includeSyncVersion) 'sync_version': syncVersion,
  };
}
