import 'dart:convert';

class DentalChartSurfaceModel {
  const DentalChartSurfaceModel({
    required this.uuid,
    required this.surface,
    this.conditionCode,
    this.conditionLabel,
    this.status = 'current',
    this.severity = 'medium',
    this.notes,
    this.syncVersion = 1,
    this.createdAt,
    this.updatedAt,
  });

  final String uuid;
  final String surface;
  final String? conditionCode;
  final String? conditionLabel;
  final String status;
  final String severity;
  final String? notes;
  final int syncVersion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory DentalChartSurfaceModel.fromJson(Map<String, dynamic> json) {
    return DentalChartSurfaceModel(
      uuid: json['uuid']?.toString() ?? '',
      surface: json['surface']?.toString() ?? '',
      conditionCode: json['condition_code']?.toString(),
      conditionLabel: json['condition_label']?.toString(),
      status: json['status']?.toString() ?? 'current',
      severity: json['severity']?.toString() ?? 'medium',
      notes: json['notes']?.toString(),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  Map<String, Object?> toJson() => {
    'uuid': uuid,
    'surface': surface,
    'condition_code': conditionCode,
    'condition_label': conditionLabel,
    'status': status,
    'severity': severity,
    'notes': notes,
    'sync_version': syncVersion,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };
}

class DentalChartLinkedCounts {
  const DentalChartLinkedCounts({
    this.attachments = 0,
    this.labCases = 0,
    this.prescriptions = 0,
    this.notes = 0,
  });

  final int attachments;
  final int labCases;
  final int prescriptions;
  final int notes;

  int get total => attachments + labCases + prescriptions + notes;

  factory DentalChartLinkedCounts.fromJson(Map<String, dynamic>? json) {
    return DentalChartLinkedCounts(
      attachments: int.tryParse(json?['attachments']?.toString() ?? '') ?? 0,
      labCases: int.tryParse(json?['lab_cases']?.toString() ?? '') ?? 0,
      prescriptions:
          int.tryParse(json?['prescriptions']?.toString() ?? '') ?? 0,
      notes: int.tryParse(json?['notes']?.toString() ?? '') ?? 0,
    );
  }
}

class ClinicalAttachmentModel {
  const ClinicalAttachmentModel({
    required this.uuid,
    required this.patientUuid,
    required this.type,
    required this.title,
    this.toothNumber,
    this.dentitionType,
    this.surface,
    this.visitId,
    this.visitUuid,
    this.dentalChartItemUuid,
    this.treatmentPlanUuid,
    this.treatmentPlanItemUuid,
    this.category,
    this.notes,
    this.originalFilename,
    this.mimeType,
    this.fileSize = 0,
    this.downloadUrl,
    this.localFilePath,
    this.fileUploadStatus = 'synced',
    this.fileUploadError,
    this.takenAt,
    this.createdAt,
    this.syncVersion = 1,
  });

  final String uuid;
  final String patientUuid;
  final String type;
  final String title;
  final String? toothNumber;
  final String? dentitionType;
  final String? surface;
  final int? visitId;
  final String? visitUuid;
  final String? dentalChartItemUuid;
  final String? treatmentPlanUuid;
  final String? treatmentPlanItemUuid;
  final String? category;
  final String? notes;
  final String? originalFilename;
  final String? mimeType;
  final int fileSize;
  final String? downloadUrl;
  final String? localFilePath;
  final String fileUploadStatus;
  final String? fileUploadError;
  final DateTime? takenAt;
  final DateTime? createdAt;
  final int syncVersion;

  factory ClinicalAttachmentModel.fromJson(Map<String, dynamic> json) {
    return ClinicalAttachmentModel(
      uuid: json['uuid']?.toString() ?? '',
      patientUuid: json['patient_uuid']?.toString() ?? '',
      type: json['type']?.toString() ?? 'image',
      title: json['title']?.toString() ?? '',
      toothNumber: json['tooth_number']?.toString(),
      dentitionType: json['dentition_type']?.toString(),
      surface: json['surface']?.toString(),
      visitId: int.tryParse(json['visit_id']?.toString() ?? ''),
      visitUuid: json['visit_uuid']?.toString(),
      dentalChartItemUuid: json['dental_chart_item_uuid']?.toString(),
      treatmentPlanUuid: json['treatment_plan_uuid']?.toString(),
      treatmentPlanItemUuid: json['treatment_plan_item_uuid']?.toString(),
      category: json['category']?.toString(),
      notes: json['notes']?.toString(),
      originalFilename: json['original_filename']?.toString(),
      mimeType: json['mime_type']?.toString(),
      fileSize: int.tryParse(json['file_size']?.toString() ?? '') ?? 0,
      downloadUrl: json['download_url']?.toString(),
      localFilePath: json['local_file_path']?.toString(),
      fileUploadStatus: json['file_upload_status']?.toString() ?? 'synced',
      fileUploadError: json['file_upload_error']?.toString(),
      takenAt: DateTime.tryParse(json['taken_at']?.toString() ?? ''),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
    );
  }

  Map<String, Object?> toJson() => {
    'uuid': uuid,
    'patient_uuid': patientUuid,
    'type': type,
    'title': title,
    'tooth_number': toothNumber,
    'dentition_type': dentitionType,
    'surface': surface,
    'visit_id': visitId,
    'visit_uuid': visitUuid,
    'dental_chart_item_uuid': dentalChartItemUuid,
    'treatment_plan_uuid': treatmentPlanUuid,
    'treatment_plan_item_uuid': treatmentPlanItemUuid,
    'category': category,
    'notes': notes,
    'original_filename': originalFilename,
    'mime_type': mimeType,
    'file_size': fileSize,
    'download_url': downloadUrl,
    'local_file_path': localFilePath,
    'file_upload_status': fileUploadStatus,
    'file_upload_error': fileUploadError,
    'taken_at': takenAt?.toIso8601String(),
    'created_at': createdAt?.toIso8601String(),
    'sync_version': syncVersion,
  };

  Map<String, Object?> toPayload() => {
    'uuid': uuid,
    'type': type,
    'title': title,
    'tooth_number': toothNumber,
    'dentition_type': dentitionType,
    'surface': surface,
    'visit_id': visitId,
    'visit_uuid': visitUuid,
    'dental_chart_item_uuid': dentalChartItemUuid,
    'treatment_plan_uuid': treatmentPlanUuid,
    'treatment_plan_item_uuid': treatmentPlanItemUuid,
    'category': category,
    'notes': notes,
    'taken_at': takenAt?.toIso8601String(),
    'sync_version': syncVersion,
  };
}

class ClinicalLabCaseModel {
  const ClinicalLabCaseModel({
    required this.uuid,
    required this.patientUuid,
    required this.workType,
    this.patientName,
    this.doctorId,
    this.doctorName,
    this.toothNumber,
    this.toothNumbers = const [],
    this.dentitionType,
    this.surface,
    this.dentalChartItemId,
    this.dentalChartItemUuid,
    this.visitId,
    this.visitUuid,
    this.treatmentPlanId,
    this.treatmentPlanUuid,
    this.treatmentPlanItemId,
    this.treatmentPlanItemUuid,
    this.serviceId,
    this.serviceUuid,
    this.serviceName,
    this.serviceCode,
    this.labSupplierId,
    this.labSupplierUuid,
    this.labSupplierName,
    this.labPurchaseId,
    this.labPurchaseUuid,
    this.labPurchaseNumber,
    this.labSupplierInvoiceNumber,
    this.expectedLabCost = 0,
    this.actualLabCost = 0,
    this.labPaidAmount = 0,
    this.labRemainingAmount = 0,
    this.labPaymentStatus = 'not_invoiced',
    this.patientSaleAmount = 0,
    this.labProfitMargin = 0,
    this.labInvoicePaidAmount = 0,
    this.labInvoicePaymentMethod,
    this.labName,
    this.shade,
    this.measurements,
    this.status = 'requested',
    this.cost = 0,
    this.sentAt,
    this.dueAt,
    this.deliveredAt,
    this.receivedAt,
    this.fittedAt,
    this.doctorNotes,
    this.labNotes,
    this.notes,
    this.syncVersion = 1,
    this.createdAt,
  });

  final String uuid;
  final String patientUuid;
  final String workType;
  final String? patientName;
  final int? doctorId;
  final String? doctorName;
  final String? toothNumber;
  final List<String> toothNumbers;
  final String? dentitionType;
  final String? surface;
  final int? dentalChartItemId;
  final String? dentalChartItemUuid;
  final int? visitId;
  final String? visitUuid;
  final int? treatmentPlanId;
  final String? treatmentPlanUuid;
  final int? treatmentPlanItemId;
  final String? treatmentPlanItemUuid;
  final int? serviceId;
  final String? serviceUuid;
  final String? serviceName;
  final String? serviceCode;
  final int? labSupplierId;
  final String? labSupplierUuid;
  final String? labSupplierName;
  final int? labPurchaseId;
  final String? labPurchaseUuid;
  final String? labPurchaseNumber;
  final String? labSupplierInvoiceNumber;
  final double expectedLabCost;
  final double actualLabCost;
  final double labPaidAmount;
  final double labRemainingAmount;
  final String labPaymentStatus;
  final double patientSaleAmount;
  final double labProfitMargin;
  final double labInvoicePaidAmount;
  final String? labInvoicePaymentMethod;
  final String? labName;
  final String? shade;
  final String? measurements;
  final String status;
  final double cost;
  final DateTime? sentAt;
  final DateTime? dueAt;
  final DateTime? deliveredAt;
  final DateTime? receivedAt;
  final DateTime? fittedAt;
  final String? doctorNotes;
  final String? labNotes;
  final String? notes;
  final int syncVersion;
  final DateTime? createdAt;

  factory ClinicalLabCaseModel.fromJson(Map<String, dynamic> json) {
    return ClinicalLabCaseModel(
      uuid: json['uuid']?.toString() ?? '',
      patientUuid: json['patient_uuid']?.toString() ?? '',
      patientName: json['patient_name']?.toString(),
      workType: json['work_type']?.toString() ?? '',
      doctorId: int.tryParse(json['doctor_id']?.toString() ?? ''),
      doctorName: json['doctor_name']?.toString(),
      toothNumber: json['tooth_number']?.toString(),
      toothNumbers: _stringList(json['tooth_numbers']),
      dentitionType: json['dentition_type']?.toString(),
      surface: json['surface']?.toString(),
      dentalChartItemId: int.tryParse(
        json['dental_chart_item_id']?.toString() ?? '',
      ),
      dentalChartItemUuid: json['dental_chart_item_uuid']?.toString(),
      visitId: int.tryParse(json['visit_id']?.toString() ?? ''),
      visitUuid: json['visit_uuid']?.toString(),
      treatmentPlanId: int.tryParse(
        json['treatment_plan_id']?.toString() ?? '',
      ),
      treatmentPlanUuid: json['treatment_plan_uuid']?.toString(),
      treatmentPlanItemId: int.tryParse(
        json['treatment_plan_item_id']?.toString() ?? '',
      ),
      treatmentPlanItemUuid: json['treatment_plan_item_uuid']?.toString(),
      serviceId: int.tryParse(json['service_id']?.toString() ?? ''),
      serviceUuid: json['service_uuid']?.toString(),
      serviceName: json['service_name']?.toString(),
      serviceCode: json['service_code']?.toString(),
      labSupplierId: int.tryParse(json['lab_supplier_id']?.toString() ?? ''),
      labSupplierUuid: json['lab_supplier_uuid']?.toString(),
      labSupplierName: json['lab_supplier_name']?.toString(),
      labPurchaseId: int.tryParse(json['lab_purchase_id']?.toString() ?? ''),
      labPurchaseUuid: json['lab_purchase_uuid']?.toString(),
      labPurchaseNumber: json['lab_purchase_number']?.toString(),
      labSupplierInvoiceNumber: json['lab_supplier_invoice_number']?.toString(),
      expectedLabCost:
          double.tryParse(json['expected_lab_cost']?.toString() ?? '') ?? 0,
      actualLabCost:
          double.tryParse(json['actual_lab_cost']?.toString() ?? '') ?? 0,
      labPaidAmount:
          double.tryParse(json['lab_paid_amount']?.toString() ?? '') ?? 0,
      labRemainingAmount:
          double.tryParse(json['lab_remaining_amount']?.toString() ?? '') ?? 0,
      labPaymentStatus:
          json['lab_payment_status']?.toString() ?? 'not_invoiced',
      patientSaleAmount:
          double.tryParse(json['patient_sale_amount']?.toString() ?? '') ?? 0,
      labProfitMargin:
          double.tryParse(json['lab_profit_margin']?.toString() ?? '') ?? 0,
      labName: json['lab_name']?.toString(),
      shade: json['shade']?.toString(),
      measurements: json['measurements']?.toString(),
      status: json['status']?.toString() ?? 'requested',
      cost: double.tryParse(json['cost']?.toString() ?? '') ?? 0,
      sentAt: DateTime.tryParse(json['sent_at']?.toString() ?? ''),
      dueAt: DateTime.tryParse(json['due_at']?.toString() ?? ''),
      deliveredAt: DateTime.tryParse(json['delivered_at']?.toString() ?? ''),
      receivedAt: DateTime.tryParse(json['received_at']?.toString() ?? ''),
      fittedAt: DateTime.tryParse(json['fitted_at']?.toString() ?? ''),
      doctorNotes: json['doctor_notes']?.toString(),
      labNotes: json['lab_notes']?.toString(),
      notes: json['notes']?.toString(),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  Map<String, Object?> toJson() => {
    'uuid': uuid,
    'patient_uuid': patientUuid,
    'patient_name': patientName,
    'doctor_id': doctorId,
    'doctor_name': doctorName,
    'work_type': workType,
    'tooth_number': toothNumber,
    'tooth_numbers': toothNumbers,
    'dentition_type': dentitionType,
    'surface': surface,
    'dental_chart_item_id': dentalChartItemId,
    'dental_chart_item_uuid': dentalChartItemUuid,
    'visit_id': visitId,
    'visit_uuid': visitUuid,
    'treatment_plan_id': treatmentPlanId,
    'treatment_plan_uuid': treatmentPlanUuid,
    'treatment_plan_item_id': treatmentPlanItemId,
    'treatment_plan_item_uuid': treatmentPlanItemUuid,
    'service_id': serviceId,
    'service_uuid': serviceUuid,
    'service_name': serviceName,
    'service_code': serviceCode,
    'lab_supplier_id': labSupplierId,
    'lab_supplier_uuid': labSupplierUuid,
    'lab_supplier_name': labSupplierName,
    'lab_purchase_id': labPurchaseId,
    'lab_purchase_uuid': labPurchaseUuid,
    'lab_purchase_number': labPurchaseNumber,
    'lab_supplier_invoice_number': labSupplierInvoiceNumber,
    'expected_lab_cost': expectedLabCost,
    'actual_lab_cost': actualLabCost,
    'lab_paid_amount': labPaidAmount,
    'lab_remaining_amount': labRemainingAmount,
    'lab_payment_status': labPaymentStatus,
    'patient_sale_amount': patientSaleAmount,
    'lab_profit_margin': labProfitMargin,
    'lab_invoice_paid_amount': labInvoicePaidAmount,
    'lab_invoice_payment_method': labInvoicePaymentMethod,
    'lab_name': labName,
    'shade': shade,
    'measurements': measurements,
    'status': status,
    'cost': cost,
    'sent_at': sentAt?.toIso8601String(),
    'due_at': dueAt?.toIso8601String(),
    'delivered_at': deliveredAt?.toIso8601String(),
    'received_at': receivedAt?.toIso8601String(),
    'fitted_at': fittedAt?.toIso8601String(),
    'doctor_notes': doctorNotes,
    'lab_notes': labNotes,
    'notes': notes,
    'sync_version': syncVersion,
    'created_at': createdAt?.toIso8601String(),
  };

  Map<String, Object?> toPayload() => {
    'work_type': workType,
    'tooth_number': toothNumber,
    'tooth_numbers': toothNumbers,
    'dentition_type': dentitionType,
    'surface': surface,
    'dental_chart_item_id': dentalChartItemId,
    'dental_chart_item_uuid': dentalChartItemUuid,
    'visit_id': visitId,
    'visit_uuid': visitUuid,
    'treatment_plan_id': treatmentPlanId,
    'treatment_plan_uuid': treatmentPlanUuid,
    'treatment_plan_item_id': treatmentPlanItemId,
    'treatment_plan_item_uuid': treatmentPlanItemUuid,
    'doctor_id': doctorId,
    'service_id': serviceId,
    'lab_supplier_id': labSupplierId,
    'lab_supplier_uuid': labSupplierUuid,
    'lab_supplier_invoice_number': labSupplierInvoiceNumber,
    'expected_lab_cost': expectedLabCost,
    'actual_lab_cost': actualLabCost,
    'lab_invoice_paid_amount': labInvoicePaidAmount,
    'lab_invoice_payment_method': labInvoicePaymentMethod,
    'lab_name': labName,
    'shade': shade,
    'measurements': measurements,
    'status': status,
    'cost': cost,
    'sent_at': sentAt?.toIso8601String(),
    'due_at': dueAt?.toIso8601String(),
    'delivered_at': deliveredAt?.toIso8601String(),
    'received_at': receivedAt?.toIso8601String(),
    'fitted_at': fittedAt?.toIso8601String(),
    'doctor_notes': doctorNotes,
    'lab_notes': labNotes,
    'notes': notes,
  };
}

List<String> _stringList(Object? value) {
  if (value is List) {
    return value
        .map((item) => item.toString())
        .where((item) => item.isNotEmpty)
        .toList();
  }
  return const [];
}

class ClinicalPrescriptionItemModel {
  const ClinicalPrescriptionItemModel({
    required this.medicationName,
    this.uuid = '',
    this.clinicalPrescriptionUuid,
    this.dosage,
    this.frequency,
    this.duration,
    this.quantity,
    this.instructions,
    this.syncVersion = 1,
    this.createdAt,
    this.updatedAt,
  });

  final String uuid;
  final String? clinicalPrescriptionUuid;
  final String medicationName;
  final String? dosage;
  final String? frequency;
  final String? duration;
  final String? quantity;
  final String? instructions;
  final int syncVersion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  ClinicalPrescriptionItemModel copyWith({
    String? uuid,
    String? clinicalPrescriptionUuid,
    String? medicationName,
    String? dosage,
    String? frequency,
    String? duration,
    String? quantity,
    String? instructions,
    int? syncVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ClinicalPrescriptionItemModel(
      uuid: uuid ?? this.uuid,
      clinicalPrescriptionUuid:
          clinicalPrescriptionUuid ?? this.clinicalPrescriptionUuid,
      medicationName: medicationName ?? this.medicationName,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      duration: duration ?? this.duration,
      quantity: quantity ?? this.quantity,
      instructions: instructions ?? this.instructions,
      syncVersion: syncVersion ?? this.syncVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory ClinicalPrescriptionItemModel.fromJson(Map<String, dynamic> json) {
    return ClinicalPrescriptionItemModel(
      uuid: json['uuid']?.toString() ?? '',
      clinicalPrescriptionUuid: json['clinical_prescription_uuid']?.toString(),
      medicationName: json['medication_name']?.toString() ?? '',
      dosage: json['dosage']?.toString(),
      frequency: json['frequency']?.toString(),
      duration: json['duration']?.toString(),
      quantity: json['quantity']?.toString(),
      instructions: json['instructions']?.toString(),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  Map<String, Object?> toJson() => {
    'uuid': uuid,
    'clinical_prescription_uuid': clinicalPrescriptionUuid,
    'medication_name': medicationName,
    'dosage': dosage,
    'frequency': frequency,
    'duration': duration,
    'quantity': quantity,
    'instructions': instructions,
    'sync_version': syncVersion,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };
}

class ClinicalPrescriptionModel {
  const ClinicalPrescriptionModel({
    required this.uuid,
    required this.patientUuid,
    this.prescriptionNumber,
    this.toothNumber,
    this.dentitionType,
    this.surface,
    this.visitId,
    this.visitUuid,
    this.doctorId,
    this.doctorName,
    this.diagnosis,
    this.instructions,
    this.status = 'active',
    this.issuedAt,
    this.expiresAt,
    this.notes,
    this.items = const [],
    this.syncVersion = 1,
    this.createdAt,
  });

  final String uuid;
  final String patientUuid;
  final String? prescriptionNumber;
  final String? toothNumber;
  final String? dentitionType;
  final String? surface;
  final int? visitId;
  final String? visitUuid;
  final int? doctorId;
  final String? doctorName;
  final String? diagnosis;
  final String? instructions;
  final String status;
  final DateTime? issuedAt;
  final DateTime? expiresAt;
  final String? notes;
  final List<ClinicalPrescriptionItemModel> items;
  final int syncVersion;
  final DateTime? createdAt;

  factory ClinicalPrescriptionModel.fromJson(Map<String, dynamic> json) {
    return ClinicalPrescriptionModel(
      uuid: json['uuid']?.toString() ?? '',
      patientUuid: json['patient_uuid']?.toString() ?? '',
      prescriptionNumber: json['prescription_number']?.toString(),
      toothNumber: json['tooth_number']?.toString(),
      dentitionType: json['dentition_type']?.toString(),
      surface: json['surface']?.toString(),
      visitId: int.tryParse(json['visit_id']?.toString() ?? ''),
      visitUuid: json['visit_uuid']?.toString(),
      doctorId: int.tryParse(json['doctor_id']?.toString() ?? ''),
      doctorName: json['doctor_name']?.toString(),
      diagnosis: json['diagnosis']?.toString(),
      instructions: json['instructions']?.toString(),
      status: json['status']?.toString() ?? 'active',
      issuedAt: DateTime.tryParse(json['issued_at']?.toString() ?? ''),
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? ''),
      notes: json['notes']?.toString(),
      items: decodeList(json['items'], ClinicalPrescriptionItemModel.fromJson),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  Map<String, Object?> toJson() => {
    'uuid': uuid,
    'patient_uuid': patientUuid,
    'prescription_number': prescriptionNumber,
    'tooth_number': toothNumber,
    'dentition_type': dentitionType,
    'surface': surface,
    'visit_id': visitId,
    'visit_uuid': visitUuid,
    'doctor_id': doctorId,
    'doctor_name': doctorName,
    'diagnosis': diagnosis,
    'instructions': instructions,
    'status': status,
    'issued_at': issuedAt?.toIso8601String(),
    'expires_at': expiresAt?.toIso8601String(),
    'notes': notes,
    'items': items.map((item) => item.toJson()).toList(),
    'sync_version': syncVersion,
    'created_at': createdAt?.toIso8601String(),
  };

  Map<String, Object?> toPayload() => {
    'tooth_number': toothNumber,
    'dentition_type': dentitionType,
    'surface': surface,
    'visit_id': visitId,
    'visit_uuid': visitUuid,
    'doctor_id': doctorId,
    'diagnosis': diagnosis,
    'instructions': instructions,
    'status': status,
    'issued_at': issuedAt?.toIso8601String(),
    'expires_at': expiresAt?.toIso8601String(),
    'notes': notes,
    'items': items.map((item) => item.toJson()).toList(),
  };
}

class ClinicalNoteModel {
  const ClinicalNoteModel({
    required this.uuid,
    required this.patientUuid,
    required this.body,
    this.toothNumber,
    this.dentitionType,
    this.surface,
    this.visitId,
    this.visitUuid,
    this.noteType = 'clinical',
    this.title,
    this.visibility = 'clinical',
    this.syncVersion = 1,
    this.createdAt,
  });

  final String uuid;
  final String patientUuid;
  final String body;
  final String? toothNumber;
  final String? dentitionType;
  final String? surface;
  final int? visitId;
  final String? visitUuid;
  final String noteType;
  final String? title;
  final String visibility;
  final int syncVersion;
  final DateTime? createdAt;

  factory ClinicalNoteModel.fromJson(Map<String, dynamic> json) {
    return ClinicalNoteModel(
      uuid: json['uuid']?.toString() ?? '',
      patientUuid: json['patient_uuid']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      toothNumber: json['tooth_number']?.toString(),
      dentitionType: json['dentition_type']?.toString(),
      surface: json['surface']?.toString(),
      visitId: int.tryParse(json['visit_id']?.toString() ?? ''),
      visitUuid: json['visit_uuid']?.toString(),
      noteType: json['note_type']?.toString() ?? 'clinical',
      title: json['title']?.toString(),
      visibility: json['visibility']?.toString() ?? 'clinical',
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  Map<String, Object?> toJson() => {
    'uuid': uuid,
    'patient_uuid': patientUuid,
    'body': body,
    'tooth_number': toothNumber,
    'dentition_type': dentitionType,
    'surface': surface,
    'visit_id': visitId,
    'visit_uuid': visitUuid,
    'note_type': noteType,
    'title': title,
    'visibility': visibility,
    'sync_version': syncVersion,
    'created_at': createdAt?.toIso8601String(),
  };

  Map<String, Object?> toPayload() => {
    'body': body,
    'tooth_number': toothNumber,
    'dentition_type': dentitionType,
    'surface': surface,
    'visit_id': visitId,
    'visit_uuid': visitUuid,
    'note_type': noteType,
    'title': title,
    'visibility': visibility,
  };
}

class ConsentTemplateModel {
  const ConsentTemplateModel({
    required this.uuid,
    required this.code,
    required this.title,
    required this.body,
    this.description,
    this.version = '1.0',
    this.isActive = true,
    this.syncVersion = 1,
    this.createdAt,
    this.updatedAt,
  });

  final String uuid;
  final String code;
  final String title;
  final String? description;
  final String body;
  final String version;
  final bool isActive;
  final int syncVersion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ConsentTemplateModel.fromJson(Map<String, dynamic> json) {
    return ConsentTemplateModel(
      uuid: json['uuid']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      body: json['body']?.toString() ?? '',
      version: json['version']?.toString() ?? '1.0',
      isActive:
          json['is_active'] == true || json['is_active']?.toString() == '1',
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  ConsentTemplateModel copyWith({
    String? uuid,
    String? code,
    String? title,
    String? description,
    String? body,
    String? version,
    bool? isActive,
    int? syncVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ConsentTemplateModel(
      uuid: uuid ?? this.uuid,
      code: code ?? this.code,
      title: title ?? this.title,
      description: description ?? this.description,
      body: body ?? this.body,
      version: version ?? this.version,
      isActive: isActive ?? this.isActive,
      syncVersion: syncVersion ?? this.syncVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => {
    'uuid': uuid,
    'code': code,
    'title': title,
    'description': description,
    'body': body,
    'version': version,
    'is_active': isActive,
    'sync_version': syncVersion,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };

  Map<String, Object?> toPayload() => {
    'uuid': uuid,
    'code': code,
    'title': title,
    'description': description,
    'body': body,
    'version': version,
    'is_active': isActive,
    'sync_version': syncVersion,
  };
}

class PatientConsentModel {
  const PatientConsentModel({
    required this.uuid,
    required this.patientUuid,
    required this.title,
    required this.body,
    required this.status,
    this.consentTemplateUuid,
    this.templateCode,
    this.templateVersion,
    this.signedAt,
    this.revokedAt,
    this.signatureMethod,
    this.signerName,
    this.signaturePayload,
    this.notes,
    this.pdfReady = false,
    this.syncVersion = 1,
    this.createdAt,
    this.updatedAt,
  });

  final String uuid;
  final String patientUuid;
  final String? consentTemplateUuid;
  final String? templateCode;
  final String? templateVersion;
  final String title;
  final String body;
  final String status;
  final DateTime? signedAt;
  final DateTime? revokedAt;
  final String? signatureMethod;
  final String? signerName;
  final Map<String, Object?>? signaturePayload;
  final String? notes;
  final bool pdfReady;
  final int syncVersion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isSigned => status == 'signed';
  bool get isRevoked => status == 'revoked';

  factory PatientConsentModel.fromJson(Map<String, dynamic> json) {
    return PatientConsentModel(
      uuid: json['uuid']?.toString() ?? '',
      patientUuid: json['patient_uuid']?.toString() ?? '',
      consentTemplateUuid: json['consent_template_uuid']?.toString(),
      templateCode: json['template_code']?.toString(),
      templateVersion: json['template_version']?.toString(),
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      status: json['status']?.toString() ?? 'draft',
      signedAt: DateTime.tryParse(json['signed_at']?.toString() ?? ''),
      revokedAt: DateTime.tryParse(json['revoked_at']?.toString() ?? ''),
      signatureMethod: json['signature_method']?.toString(),
      signerName: json['signer_name']?.toString(),
      signaturePayload: _mapOrNull(json['signature_payload']),
      notes: json['notes']?.toString(),
      pdfReady:
          json['pdf_ready'] == true || json['pdf_ready']?.toString() == '1',
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  PatientConsentModel copyWith({
    String? uuid,
    String? patientUuid,
    String? consentTemplateUuid,
    String? templateCode,
    String? templateVersion,
    String? title,
    String? body,
    String? status,
    DateTime? signedAt,
    DateTime? revokedAt,
    String? signatureMethod,
    String? signerName,
    Map<String, Object?>? signaturePayload,
    String? notes,
    bool? pdfReady,
    int? syncVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PatientConsentModel(
      uuid: uuid ?? this.uuid,
      patientUuid: patientUuid ?? this.patientUuid,
      consentTemplateUuid: consentTemplateUuid ?? this.consentTemplateUuid,
      templateCode: templateCode ?? this.templateCode,
      templateVersion: templateVersion ?? this.templateVersion,
      title: title ?? this.title,
      body: body ?? this.body,
      status: status ?? this.status,
      signedAt: signedAt ?? this.signedAt,
      revokedAt: revokedAt ?? this.revokedAt,
      signatureMethod: signatureMethod ?? this.signatureMethod,
      signerName: signerName ?? this.signerName,
      signaturePayload: signaturePayload ?? this.signaturePayload,
      notes: notes ?? this.notes,
      pdfReady: pdfReady ?? this.pdfReady,
      syncVersion: syncVersion ?? this.syncVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => {
    'uuid': uuid,
    'patient_uuid': patientUuid,
    'consent_template_uuid': consentTemplateUuid,
    'template_code': templateCode,
    'template_version': templateVersion,
    'title': title,
    'body': body,
    'status': status,
    'signed_at': signedAt?.toIso8601String(),
    'revoked_at': revokedAt?.toIso8601String(),
    'signature_method': signatureMethod,
    'signer_name': signerName,
    'signature_payload': signaturePayload,
    'notes': notes,
    'pdf_ready': pdfReady,
    'sync_version': syncVersion,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };

  Map<String, Object?> toPayload({bool includeSyncVersion = false}) => {
    'uuid': uuid,
    'patient_uuid': patientUuid,
    'consent_template_uuid': consentTemplateUuid,
    'template_code': templateCode,
    'template_version': templateVersion,
    'title': title,
    'body': body,
    'status': status,
    'signed_at': signedAt?.toIso8601String(),
    'revoked_at': revokedAt?.toIso8601String(),
    'signature_method': signatureMethod,
    'signer_name': signerName,
    'signature_payload': signaturePayload,
    'notes': notes,
    if (includeSyncVersion) 'sync_version': syncVersion,
  };
}

class ToothFinancialSummaryModel {
  const ToothFinancialSummaryModel({
    this.estimatedTotal = 0,
    this.paidTotal = 0,
    this.remainingTotal = 0,
    this.invoiceCount = 0,
    this.invoiceItems = const [],
  });

  final double estimatedTotal;
  final double paidTotal;
  final double remainingTotal;
  final int invoiceCount;
  final List<ToothInvoiceItemModel> invoiceItems;

  factory ToothFinancialSummaryModel.fromJson(Map<String, dynamic>? json) {
    return ToothFinancialSummaryModel(
      estimatedTotal:
          double.tryParse(json?['estimated_total']?.toString() ?? '') ?? 0,
      paidTotal: double.tryParse(json?['paid_total']?.toString() ?? '') ?? 0,
      remainingTotal:
          double.tryParse(json?['remaining_total']?.toString() ?? '') ?? 0,
      invoiceCount: int.tryParse(json?['invoice_count']?.toString() ?? '') ?? 0,
      invoiceItems: decodeList(
        json?['invoice_items'],
        ToothInvoiceItemModel.fromJson,
      ),
    );
  }
}

class ToothInvoiceItemModel {
  const ToothInvoiceItemModel({
    required this.description,
    this.invoiceUuid,
    this.invoiceNumber,
    this.serviceName,
    this.serviceCode,
    this.clinicalLabCaseUuid,
    this.toothNumber,
    this.surface,
    this.total = 0,
    this.paidAmount = 0,
    this.remainingAmount = 0,
    this.status,
  });

  final String description;
  final String? invoiceUuid;
  final String? invoiceNumber;
  final String? serviceName;
  final String? serviceCode;
  final String? clinicalLabCaseUuid;
  final String? toothNumber;
  final String? surface;
  final double total;
  final double paidAmount;
  final double remainingAmount;
  final String? status;

  factory ToothInvoiceItemModel.fromJson(Map<String, dynamic> json) {
    return ToothInvoiceItemModel(
      description: json['description']?.toString() ?? '',
      invoiceUuid: json['invoice_uuid']?.toString(),
      invoiceNumber: json['invoice_number']?.toString(),
      serviceName: json['service_name']?.toString(),
      serviceCode: json['service_code']?.toString(),
      clinicalLabCaseUuid: json['clinical_lab_case_uuid']?.toString(),
      toothNumber: json['tooth_number']?.toString(),
      surface: json['surface']?.toString(),
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0,
      paidAmount:
          double.tryParse(json['paid_amount']?.toString() ?? '') ?? 0,
      remainingAmount:
          double.tryParse(json['remaining_amount']?.toString() ?? '') ?? 0,
      status: json['status']?.toString(),
    );
  }
}

class ToothDiagnosisSummaryModel {
  const ToothDiagnosisSummaryModel({
    required this.uuid,
    this.toothNumber,
    this.surface,
    this.conditionCode,
    this.conditionLabel,
    this.status,
    this.severity,
    this.doctorName,
    this.notes,
    this.updatedAt,
    this.surfaces = const [],
  });

  final String uuid;
  final String? toothNumber;
  final String? surface;
  final String? conditionCode;
  final String? conditionLabel;
  final String? status;
  final String? severity;
  final String? doctorName;
  final String? notes;
  final DateTime? updatedAt;
  final List<DentalChartSurfaceModel> surfaces;

  factory ToothDiagnosisSummaryModel.fromJson(Map<String, dynamic> json) {
    return ToothDiagnosisSummaryModel(
      uuid: json['uuid']?.toString() ?? '',
      toothNumber: json['tooth_number']?.toString(),
      surface: json['surface']?.toString(),
      conditionCode: json['condition_code']?.toString(),
      conditionLabel: json['condition_label']?.toString(),
      status: json['status']?.toString(),
      severity: json['severity']?.toString(),
      doctorName: json['doctor_name']?.toString(),
      notes: json['notes']?.toString(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      surfaces: decodeList(json['surfaces'], DentalChartSurfaceModel.fromJson),
    );
  }
}

class ToothProcedureSummaryModel {
  const ToothProcedureSummaryModel({
    required this.visitUuid,
    this.visitDate,
    this.visitStatus,
    this.doctorName,
    this.appointmentUuid,
    this.toothNumber,
    this.surface,
    this.surfaceCount,
    this.conditionBefore,
    this.conditionAfter,
    this.severity,
    this.materialType,
    this.treatmentCode,
    this.serviceUuid,
    this.serviceCode,
    this.serviceName,
    this.serviceRequiresLabWork = false,
    this.proposedUnitPrice,
    this.notes,
  });

  final String visitUuid;
  final DateTime? visitDate;
  final String? visitStatus;
  final String? doctorName;
  final String? appointmentUuid;
  final String? toothNumber;
  final String? surface;
  final int? surfaceCount;
  final String? conditionBefore;
  final String? conditionAfter;
  final String? severity;
  final String? materialType;
  final String? treatmentCode;
  final String? serviceUuid;
  final String? serviceCode;
  final String? serviceName;
  final bool serviceRequiresLabWork;
  final double? proposedUnitPrice;
  final String? notes;

  factory ToothProcedureSummaryModel.fromJson(Map<String, dynamic> json) {
    return ToothProcedureSummaryModel(
      visitUuid: json['visit_uuid']?.toString() ?? '',
      visitDate: DateTime.tryParse(json['visit_date']?.toString() ?? ''),
      visitStatus: json['visit_status']?.toString(),
      doctorName: json['doctor_name']?.toString(),
      appointmentUuid: json['appointment_uuid']?.toString(),
      toothNumber: json['tooth_number']?.toString(),
      surface: json['surface']?.toString(),
      surfaceCount: int.tryParse(json['surface_count']?.toString() ?? ''),
      conditionBefore: json['condition_before']?.toString(),
      conditionAfter: json['condition_after']?.toString(),
      severity: json['severity']?.toString(),
      materialType: json['material_type']?.toString(),
      treatmentCode: json['treatment_code']?.toString(),
      serviceUuid: json['service_uuid']?.toString(),
      serviceCode: json['service_code']?.toString(),
      serviceName: json['service_name']?.toString(),
      serviceRequiresLabWork:
          json['service_requires_lab_work'] == true ||
          json['service_requires_lab_work']?.toString() == '1',
      proposedUnitPrice: json['proposed_unit_price'] == null
          ? null
          : double.tryParse(json['proposed_unit_price']?.toString() ?? ''),
      notes: json['notes']?.toString(),
    );
  }
}

class ToothVisitSummaryModel {
  const ToothVisitSummaryModel({
    required this.uuid,
    this.visitDate,
    this.status,
    this.doctorName,
    this.diagnosis,
    this.treatmentDone,
    this.appointmentUuid,
  });

  final String uuid;
  final DateTime? visitDate;
  final String? status;
  final String? doctorName;
  final String? diagnosis;
  final String? treatmentDone;
  final String? appointmentUuid;

  factory ToothVisitSummaryModel.fromJson(Map<String, dynamic> json) {
    return ToothVisitSummaryModel(
      uuid: json['uuid']?.toString() ?? '',
      visitDate: DateTime.tryParse(json['visit_date']?.toString() ?? ''),
      status: json['status']?.toString(),
      doctorName: json['doctor_name']?.toString(),
      diagnosis: json['diagnosis']?.toString(),
      treatmentDone: json['treatment_done']?.toString(),
      appointmentUuid: json['appointment_uuid']?.toString(),
    );
  }
}

class ToothAppointmentSummaryModel {
  const ToothAppointmentSummaryModel({
    required this.uuid,
    this.title,
    this.startAt,
    this.status,
    this.doctorName,
    this.appointmentType,
  });

  final String uuid;
  final String? title;
  final DateTime? startAt;
  final String? status;
  final String? doctorName;
  final String? appointmentType;

  factory ToothAppointmentSummaryModel.fromJson(Map<String, dynamic> json) {
    return ToothAppointmentSummaryModel(
      uuid: json['uuid']?.toString() ?? '',
      title: json['title']?.toString(),
      startAt: DateTime.tryParse(json['start_at']?.toString() ?? ''),
      status: json['status']?.toString(),
      doctorName: json['doctor_name']?.toString(),
      appointmentType: json['appointment_type']?.toString(),
    );
  }
}

class ToothTreatmentPlanItemSummaryModel {
  const ToothTreatmentPlanItemSummaryModel({
    required this.uuid,
    required this.description,
    this.treatmentPlanUuid,
    this.serviceName,
    this.serviceCode,
    this.status,
    this.priority,
    this.surface,
    this.estimatedTotal = 0,
    this.invoiceCount = 0,
  });

  final String uuid;
  final String description;
  final String? treatmentPlanUuid;
  final String? serviceName;
  final String? serviceCode;
  final String? status;
  final String? priority;
  final String? surface;
  final double estimatedTotal;
  final int invoiceCount;

  factory ToothTreatmentPlanItemSummaryModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return ToothTreatmentPlanItemSummaryModel(
      uuid: json['uuid']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      treatmentPlanUuid: json['treatment_plan_uuid']?.toString(),
      serviceName: json['service_name']?.toString(),
      serviceCode: json['service_code']?.toString(),
      status: json['status']?.toString(),
      priority: json['priority']?.toString(),
      surface: json['surface']?.toString(),
      estimatedTotal:
          double.tryParse(json['estimated_total']?.toString() ?? '') ?? 0,
      invoiceCount: int.tryParse(json['invoice_count']?.toString() ?? '') ?? 0,
    );
  }
}

class ToothHistoryEntryModel {
  const ToothHistoryEntryModel({
    required this.type,
    required this.title,
    required this.uuid,
    this.description,
    this.occurredAt,
  });

  final String type;
  final String title;
  final String uuid;
  final String? description;
  final DateTime? occurredAt;

  factory ToothHistoryEntryModel.fromJson(Map<String, dynamic> json) {
    return ToothHistoryEntryModel(
      type: json['type']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      uuid: json['uuid']?.toString() ?? '',
      description: json['description']?.toString(),
      occurredAt: DateTime.tryParse(json['occurred_at']?.toString() ?? ''),
    );
  }
}

class ToothClinicalContextModel {
  const ToothClinicalContextModel({
    this.financialSummary,
    this.diagnoses = const [],
    this.procedures = const [],
    this.attachments = const [],
    this.labCases = const [],
    this.prescriptions = const [],
    this.notes = const [],
    this.visits = const [],
    this.appointments = const [],
    this.treatmentPlanItems = const [],
    this.history = const [],
  });

  final ToothFinancialSummaryModel? financialSummary;
  final List<ToothDiagnosisSummaryModel> diagnoses;
  final List<ToothProcedureSummaryModel> procedures;
  final List<ClinicalAttachmentModel> attachments;
  final List<ClinicalLabCaseModel> labCases;
  final List<ClinicalPrescriptionModel> prescriptions;
  final List<ClinicalNoteModel> notes;
  final List<ToothVisitSummaryModel> visits;
  final List<ToothAppointmentSummaryModel> appointments;
  final List<ToothTreatmentPlanItemSummaryModel> treatmentPlanItems;
  final List<ToothHistoryEntryModel> history;

  factory ToothClinicalContextModel.fromJson(Map<String, dynamic> json) {
    return ToothClinicalContextModel(
      financialSummary: json['financial_summary'] is Map<String, dynamic>
          ? ToothFinancialSummaryModel.fromJson(
              json['financial_summary'] as Map<String, dynamic>,
            )
          : null,
      diagnoses: decodeList(
        json['diagnoses'],
        ToothDiagnosisSummaryModel.fromJson,
      ),
      procedures: decodeList(
        json['procedures'],
        ToothProcedureSummaryModel.fromJson,
      ),
      attachments: decodeList(
        json['attachments'],
        ClinicalAttachmentModel.fromJson,
      ),
      labCases: decodeList(json['lab_cases'], ClinicalLabCaseModel.fromJson),
      prescriptions: decodeList(
        json['prescriptions'],
        ClinicalPrescriptionModel.fromJson,
      ),
      notes: decodeList(json['notes'], ClinicalNoteModel.fromJson),
      visits: decodeList(json['visits'], ToothVisitSummaryModel.fromJson),
      appointments: decodeList(
        json['appointments'],
        ToothAppointmentSummaryModel.fromJson,
      ),
      treatmentPlanItems: decodeList(
        json['treatment_plan_items'],
        ToothTreatmentPlanItemSummaryModel.fromJson,
      ),
      history: decodeList(json['history'], ToothHistoryEntryModel.fromJson),
    );
  }
}

class DentalChartExportModel {
  const DentalChartExportModel({
    required this.filename,
    required this.mimeType,
    required this.contentBase64,
  });

  final String filename;
  final String mimeType;
  final String contentBase64;

  List<int> get bytes => base64Decode(contentBase64);

  factory DentalChartExportModel.fromJson(Map<String, dynamic> json) {
    return DentalChartExportModel(
      filename: json['filename']?.toString() ?? 'dental-chart.json',
      mimeType: json['mime_type']?.toString() ?? 'application/json',
      contentBase64: json['content_base64']?.toString() ?? '',
    );
  }
}

List<T> decodeList<T>(
  Object? value,
  T Function(Map<String, dynamic> json) decoder,
) {
  if (value is! List) {
    return const [];
  }

  return [
    for (final item in value)
      if (item is Map<String, dynamic>) decoder(item),
  ];
}

Map<String, Object?>? _mapOrNull(Object? value) {
  if (value is Map<String, Object?>) {
    return value;
  }
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return null;
}
