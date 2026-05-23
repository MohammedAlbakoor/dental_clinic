enum TreatmentPlanSyncStatus {
  synced,
  pendingCreate,
  pendingUpdate,
  pendingDelete,
  conflict,
  failed,
}

class TreatmentPlanStageModel {
  const TreatmentPlanStageModel({
    required this.uuid,
    required this.name,
    required this.sequence,
    required this.status,
    this.id,
    this.treatmentPlanId,
    this.treatmentPlanUuid,
    this.plannedStartAt,
    this.plannedEndAt,
    this.completedAt,
    this.notes,
    this.syncVersion = 1,
  });

  final int? id;
  final String uuid;
  final int? treatmentPlanId;
  final String? treatmentPlanUuid;
  final String name;
  final int sequence;
  final String status;
  final DateTime? plannedStartAt;
  final DateTime? plannedEndAt;
  final DateTime? completedAt;
  final String? notes;
  final int syncVersion;

  TreatmentPlanStageModel copyWith({
    int? id,
    String? uuid,
    int? treatmentPlanId,
    String? treatmentPlanUuid,
    String? name,
    int? sequence,
    String? status,
    DateTime? plannedStartAt,
    DateTime? plannedEndAt,
    DateTime? completedAt,
    String? notes,
    int? syncVersion,
  }) {
    return TreatmentPlanStageModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      treatmentPlanId: treatmentPlanId ?? this.treatmentPlanId,
      treatmentPlanUuid: treatmentPlanUuid ?? this.treatmentPlanUuid,
      name: name ?? this.name,
      sequence: sequence ?? this.sequence,
      status: status ?? this.status,
      plannedStartAt: plannedStartAt ?? this.plannedStartAt,
      plannedEndAt: plannedEndAt ?? this.plannedEndAt,
      completedAt: completedAt ?? this.completedAt,
      notes: notes ?? this.notes,
      syncVersion: syncVersion ?? this.syncVersion,
    );
  }

  factory TreatmentPlanStageModel.fromJson(Map<String, dynamic> json) {
    return TreatmentPlanStageModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      treatmentPlanId: int.tryParse(
        json['treatment_plan_id']?.toString() ?? '',
      ),
      treatmentPlanUuid: json['treatment_plan_uuid']?.toString(),
      name: json['name']?.toString() ?? 'Treatment',
      sequence: int.tryParse(json['sequence']?.toString() ?? '') ?? 1,
      status: json['status']?.toString() ?? 'planned',
      plannedStartAt: DateTime.tryParse(
        json['planned_start_at']?.toString() ?? '',
      ),
      plannedEndAt: DateTime.tryParse(json['planned_end_at']?.toString() ?? ''),
      completedAt: DateTime.tryParse(json['completed_at']?.toString() ?? ''),
      notes: json['notes']?.toString(),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'uuid': uuid,
      'treatment_plan_id': treatmentPlanId,
      'treatment_plan_uuid': treatmentPlanUuid,
      'name': name,
      'sequence': sequence,
      'status': status,
      'planned_start_at': plannedStartAt?.toIso8601String(),
      'planned_end_at': plannedEndAt?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'notes': notes,
      'sync_version': syncVersion,
    };
  }
}

class TreatmentPlanItemModel {
  const TreatmentPlanItemModel({
    required this.uuid,
    required this.description,
    required this.status,
    this.id,
    this.treatmentPlanId,
    this.treatmentPlanUuid,
    this.stageId,
    this.stageUuid,
    this.patientId,
    this.patientUuid,
    this.dentalChartItemId,
    this.dentalChartItemUuid,
    this.dentalChartConditionCode,
    this.dentalChartConditionLabel,
    this.dentalChartSeverity,
    this.dentalChartStatus,
    this.visitId,
    this.visitUuid,
    this.visitStatus,
    this.serviceId,
    this.serviceUuid,
    this.serviceCode,
    this.serviceName,
    this.serviceDefaultUnitPrice,
    this.toothNumber,
    this.surface,
    this.treatmentCode,
    this.priority = 'normal',
    this.quantity = 1,
    this.unitPrice = 0,
    this.discountValue = 0,
    this.taxValue = 0,
    this.estimatedTotal = 0,
    this.invoicedTotal = 0,
    this.invoiceCount = 0,
    this.completedAt,
    this.notes,
    this.syncVersion = 1,
  });

  final int? id;
  final String uuid;
  final int? treatmentPlanId;
  final String? treatmentPlanUuid;
  final int? stageId;
  final String? stageUuid;
  final int? patientId;
  final String? patientUuid;
  final int? dentalChartItemId;
  final String? dentalChartItemUuid;
  final String? dentalChartConditionCode;
  final String? dentalChartConditionLabel;
  final String? dentalChartSeverity;
  final String? dentalChartStatus;
  final int? visitId;
  final String? visitUuid;
  final String? visitStatus;
  final int? serviceId;
  final String? serviceUuid;
  final String? serviceCode;
  final String? serviceName;
  final double? serviceDefaultUnitPrice;
  final String? toothNumber;
  final String? surface;
  final String? treatmentCode;
  final String description;
  final String priority;
  final String status;
  final double quantity;
  final double unitPrice;
  final double discountValue;
  final double taxValue;
  final double estimatedTotal;
  final double invoicedTotal;
  final int invoiceCount;
  final DateTime? completedAt;
  final String? notes;
  final int syncVersion;

  bool get isCompleted => status == 'completed';
  bool get isInvoiceableFromCompletedVisit =>
      isCompleted &&
      serviceId != null &&
      (visitId != null || (visitUuid?.trim().isNotEmpty ?? false)) &&
      visitStatus == 'completed';

  TreatmentPlanItemModel copyWith({
    int? id,
    String? uuid,
    int? treatmentPlanId,
    String? treatmentPlanUuid,
    int? stageId,
    String? stageUuid,
    int? patientId,
    String? patientUuid,
    int? dentalChartItemId,
    String? dentalChartItemUuid,
    String? dentalChartConditionCode,
    String? dentalChartConditionLabel,
    String? dentalChartSeverity,
    String? dentalChartStatus,
    int? visitId,
    String? visitUuid,
    String? visitStatus,
    int? serviceId,
    String? serviceUuid,
    String? serviceCode,
    String? serviceName,
    double? serviceDefaultUnitPrice,
    String? toothNumber,
    String? surface,
    String? treatmentCode,
    String? description,
    String? priority,
    String? status,
    double? quantity,
    double? unitPrice,
    double? discountValue,
    double? taxValue,
    double? estimatedTotal,
    double? invoicedTotal,
    int? invoiceCount,
    DateTime? completedAt,
    String? notes,
    int? syncVersion,
  }) {
    return TreatmentPlanItemModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      treatmentPlanId: treatmentPlanId ?? this.treatmentPlanId,
      treatmentPlanUuid: treatmentPlanUuid ?? this.treatmentPlanUuid,
      stageId: stageId ?? this.stageId,
      stageUuid: stageUuid ?? this.stageUuid,
      patientId: patientId ?? this.patientId,
      patientUuid: patientUuid ?? this.patientUuid,
      dentalChartItemId: dentalChartItemId ?? this.dentalChartItemId,
      dentalChartItemUuid: dentalChartItemUuid ?? this.dentalChartItemUuid,
      dentalChartConditionCode:
          dentalChartConditionCode ?? this.dentalChartConditionCode,
      dentalChartConditionLabel:
          dentalChartConditionLabel ?? this.dentalChartConditionLabel,
      dentalChartSeverity: dentalChartSeverity ?? this.dentalChartSeverity,
      dentalChartStatus: dentalChartStatus ?? this.dentalChartStatus,
      visitId: visitId ?? this.visitId,
      visitUuid: visitUuid ?? this.visitUuid,
      visitStatus: visitStatus ?? this.visitStatus,
      serviceId: serviceId ?? this.serviceId,
      serviceUuid: serviceUuid ?? this.serviceUuid,
      serviceCode: serviceCode ?? this.serviceCode,
      serviceName: serviceName ?? this.serviceName,
      serviceDefaultUnitPrice:
          serviceDefaultUnitPrice ?? this.serviceDefaultUnitPrice,
      toothNumber: toothNumber ?? this.toothNumber,
      surface: surface ?? this.surface,
      treatmentCode: treatmentCode ?? this.treatmentCode,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      discountValue: discountValue ?? this.discountValue,
      taxValue: taxValue ?? this.taxValue,
      estimatedTotal: estimatedTotal ?? this.estimatedTotal,
      invoicedTotal: invoicedTotal ?? this.invoicedTotal,
      invoiceCount: invoiceCount ?? this.invoiceCount,
      completedAt: completedAt ?? this.completedAt,
      notes: notes ?? this.notes,
      syncVersion: syncVersion ?? this.syncVersion,
    );
  }

  factory TreatmentPlanItemModel.fromJson(Map<String, dynamic> json) {
    return TreatmentPlanItemModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      treatmentPlanId: int.tryParse(
        json['treatment_plan_id']?.toString() ?? '',
      ),
      treatmentPlanUuid: json['treatment_plan_uuid']?.toString(),
      stageId: int.tryParse(json['stage_id']?.toString() ?? ''),
      stageUuid: json['stage_uuid']?.toString(),
      patientId: int.tryParse(json['patient_id']?.toString() ?? ''),
      patientUuid: json['patient_uuid']?.toString(),
      dentalChartItemId: int.tryParse(
        json['dental_chart_item_id']?.toString() ?? '',
      ),
      dentalChartItemUuid: json['dental_chart_item_uuid']?.toString(),
      dentalChartConditionCode: json['dental_chart_condition_code']?.toString(),
      dentalChartConditionLabel: json['dental_chart_condition_label']
          ?.toString(),
      dentalChartSeverity: json['dental_chart_severity']?.toString(),
      dentalChartStatus: json['dental_chart_status']?.toString(),
      visitId: int.tryParse(json['visit_id']?.toString() ?? ''),
      visitUuid: json['visit_uuid']?.toString(),
      visitStatus: json['visit_status']?.toString(),
      serviceId: int.tryParse(json['service_id']?.toString() ?? ''),
      serviceUuid: json['service_uuid']?.toString(),
      serviceCode: json['service_code']?.toString(),
      serviceName: json['service_name']?.toString(),
      serviceDefaultUnitPrice: double.tryParse(
        json['service_default_unit_price']?.toString() ?? '',
      ),
      toothNumber: json['tooth_number']?.toString(),
      surface: json['surface']?.toString(),
      treatmentCode: json['treatment_code']?.toString(),
      description: json['description']?.toString() ?? '',
      priority: json['priority']?.toString() ?? 'normal',
      status: json['status']?.toString() ?? 'planned',
      quantity: double.tryParse(json['quantity']?.toString() ?? '') ?? 1,
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '') ?? 0,
      discountValue:
          double.tryParse(json['discount_value']?.toString() ?? '') ?? 0,
      taxValue: double.tryParse(json['tax_value']?.toString() ?? '') ?? 0,
      estimatedTotal:
          double.tryParse(json['estimated_total']?.toString() ?? '') ?? 0,
      invoicedTotal:
          double.tryParse(json['invoiced_total']?.toString() ?? '') ?? 0,
      invoiceCount: int.tryParse(json['invoice_count']?.toString() ?? '') ?? 0,
      completedAt: DateTime.tryParse(json['completed_at']?.toString() ?? ''),
      notes: json['notes']?.toString(),
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'uuid': uuid,
      'treatment_plan_id': treatmentPlanId,
      'treatment_plan_uuid': treatmentPlanUuid,
      'stage_id': stageId,
      'stage_uuid': stageUuid,
      'patient_id': patientId,
      'patient_uuid': patientUuid,
      'dental_chart_item_id': dentalChartItemId,
      'dental_chart_item_uuid': dentalChartItemUuid,
      'dental_chart_condition_code': dentalChartConditionCode,
      'dental_chart_condition_label': dentalChartConditionLabel,
      'dental_chart_severity': dentalChartSeverity,
      'dental_chart_status': dentalChartStatus,
      'visit_id': visitId,
      'visit_uuid': visitUuid,
      'visit_status': visitStatus,
      'service_id': serviceId,
      'service_uuid': serviceUuid,
      'service_code': serviceCode,
      'service_name': serviceName,
      'service_default_unit_price': serviceDefaultUnitPrice,
      'tooth_number': toothNumber,
      'surface': surface,
      'treatment_code': treatmentCode,
      'description': description,
      'priority': priority,
      'status': status,
      'quantity': quantity,
      'unit_price': unitPrice,
      'discount_value': discountValue,
      'tax_value': taxValue,
      'estimated_total': estimatedTotal,
      'invoiced_total': invoicedTotal,
      'invoice_count': invoiceCount,
      'completed_at': completedAt?.toIso8601String(),
      'notes': notes,
      'sync_version': syncVersion,
    };
  }
}

class TreatmentPlanModel {
  const TreatmentPlanModel({
    required this.uuid,
    required this.patientUuid,
    required this.title,
    required this.status,
    required this.approvalStatus,
    this.id,
    this.patientId,
    this.patientName,
    this.doctorId,
    this.doctorUuid,
    this.branchId,
    this.planNumber,
    this.diagnosis,
    this.summary,
    this.priority = 'normal',
    this.estimatedTotal = 0,
    this.progressPercent = 0,
    this.invoicedTotal = 0,
    this.paidTotal = 0,
    this.remainingEstimate = 0,
    this.submittedAt,
    this.approvedAt,
    this.rejectedAt,
    this.patientApprovedAt,
    this.completedAt,
    this.approvalNote,
    this.notes,
    this.stages = const [],
    this.items = const [],
    this.syncVersion = 1,
    this.createdAt,
    this.updatedAt,
    this.syncStatus = TreatmentPlanSyncStatus.synced,
    this.serverConflict,
  });

  final int? id;
  final String uuid;
  final int? patientId;
  final String patientUuid;
  final String? patientName;
  final int? doctorId;
  final String? doctorUuid;
  final int? branchId;
  final String? planNumber;
  final String title;
  final String? diagnosis;
  final String? summary;
  final String priority;
  final String status;
  final String approvalStatus;
  final double estimatedTotal;
  final int progressPercent;
  final double invoicedTotal;
  final double paidTotal;
  final double remainingEstimate;
  final DateTime? submittedAt;
  final DateTime? approvedAt;
  final DateTime? rejectedAt;
  final DateTime? patientApprovedAt;
  final DateTime? completedAt;
  final String? approvalNote;
  final String? notes;
  final List<TreatmentPlanStageModel> stages;
  final List<TreatmentPlanItemModel> items;
  final int syncVersion;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final TreatmentPlanSyncStatus syncStatus;
  final Map<String, dynamic>? serverConflict;

  bool get hasPendingSync => syncStatus != TreatmentPlanSyncStatus.synced;
  bool get hasConflict => syncStatus == TreatmentPlanSyncStatus.conflict;
  bool get hasInvoiceableCompletedVisitItems =>
      items.any((item) => item.isInvoiceableFromCompletedVisit);

  TreatmentPlanModel copyWith({
    int? id,
    String? uuid,
    int? patientId,
    String? patientUuid,
    String? patientName,
    int? doctorId,
    String? doctorUuid,
    int? branchId,
    String? planNumber,
    String? title,
    String? diagnosis,
    String? summary,
    String? priority,
    String? status,
    String? approvalStatus,
    double? estimatedTotal,
    int? progressPercent,
    double? invoicedTotal,
    double? paidTotal,
    double? remainingEstimate,
    DateTime? submittedAt,
    DateTime? approvedAt,
    DateTime? rejectedAt,
    DateTime? patientApprovedAt,
    DateTime? completedAt,
    String? approvalNote,
    String? notes,
    List<TreatmentPlanStageModel>? stages,
    List<TreatmentPlanItemModel>? items,
    int? syncVersion,
    DateTime? createdAt,
    DateTime? updatedAt,
    TreatmentPlanSyncStatus? syncStatus,
    Map<String, dynamic>? serverConflict,
  }) {
    return TreatmentPlanModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      patientId: patientId ?? this.patientId,
      patientUuid: patientUuid ?? this.patientUuid,
      patientName: patientName ?? this.patientName,
      doctorId: doctorId ?? this.doctorId,
      doctorUuid: doctorUuid ?? this.doctorUuid,
      branchId: branchId ?? this.branchId,
      planNumber: planNumber ?? this.planNumber,
      title: title ?? this.title,
      diagnosis: diagnosis ?? this.diagnosis,
      summary: summary ?? this.summary,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      estimatedTotal: estimatedTotal ?? this.estimatedTotal,
      progressPercent: progressPercent ?? this.progressPercent,
      invoicedTotal: invoicedTotal ?? this.invoicedTotal,
      paidTotal: paidTotal ?? this.paidTotal,
      remainingEstimate: remainingEstimate ?? this.remainingEstimate,
      submittedAt: submittedAt ?? this.submittedAt,
      approvedAt: approvedAt ?? this.approvedAt,
      rejectedAt: rejectedAt ?? this.rejectedAt,
      patientApprovedAt: patientApprovedAt ?? this.patientApprovedAt,
      completedAt: completedAt ?? this.completedAt,
      approvalNote: approvalNote ?? this.approvalNote,
      notes: notes ?? this.notes,
      stages: stages ?? this.stages,
      items: items ?? this.items,
      syncVersion: syncVersion ?? this.syncVersion,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      serverConflict: serverConflict ?? this.serverConflict,
    );
  }

  factory TreatmentPlanModel.fromJson(
    Map<String, dynamic> json, {
    TreatmentPlanSyncStatus syncStatus = TreatmentPlanSyncStatus.synced,
    Map<String, dynamic>? serverConflict,
  }) {
    final financial = json['financial_summary'] is Map<String, dynamic>
        ? json['financial_summary'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return TreatmentPlanModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      patientId: int.tryParse(json['patient_id']?.toString() ?? ''),
      patientUuid: json['patient_uuid']?.toString() ?? '',
      patientName: json['patient_name']?.toString(),
      doctorId: int.tryParse(json['doctor_id']?.toString() ?? ''),
      doctorUuid: json['doctor_uuid']?.toString(),
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
      planNumber: json['plan_number']?.toString(),
      title: json['title']?.toString() ?? '',
      diagnosis: json['diagnosis']?.toString(),
      summary: json['summary']?.toString(),
      priority: json['priority']?.toString() ?? 'normal',
      status: json['status']?.toString() ?? 'draft',
      approvalStatus: json['approval_status']?.toString() ?? 'draft',
      estimatedTotal:
          double.tryParse(json['estimated_total']?.toString() ?? '') ?? 0,
      progressPercent:
          int.tryParse(json['progress_percent']?.toString() ?? '') ?? 0,
      invoicedTotal:
          double.tryParse(financial['invoiced_total']?.toString() ?? '') ?? 0,
      paidTotal:
          double.tryParse(financial['paid_total']?.toString() ?? '') ?? 0,
      remainingEstimate:
          double.tryParse(financial['remaining_estimate']?.toString() ?? '') ??
          0,
      submittedAt: DateTime.tryParse(json['submitted_at']?.toString() ?? ''),
      approvedAt: DateTime.tryParse(json['approved_at']?.toString() ?? ''),
      rejectedAt: DateTime.tryParse(json['rejected_at']?.toString() ?? ''),
      patientApprovedAt: DateTime.tryParse(
        json['patient_approved_at']?.toString() ?? '',
      ),
      completedAt: DateTime.tryParse(json['completed_at']?.toString() ?? ''),
      approvalNote: json['approval_note']?.toString(),
      notes: json['notes']?.toString(),
      stages: [
        for (final item in json['stages'] is List ? json['stages'] as List : [])
          if (item is Map<String, dynamic>)
            TreatmentPlanStageModel.fromJson(item),
      ],
      items: [
        for (final item in json['items'] is List ? json['items'] as List : [])
          if (item is Map<String, dynamic>)
            TreatmentPlanItemModel.fromJson(item),
      ],
      syncVersion: int.tryParse(json['sync_version']?.toString() ?? '') ?? 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      syncStatus: syncStatus,
      serverConflict: serverConflict,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'uuid': uuid,
      'patient_id': patientId,
      'patient_uuid': patientUuid,
      'patient_name': patientName,
      'doctor_id': doctorId,
      'doctor_uuid': doctorUuid,
      'branch_id': branchId,
      'plan_number': planNumber,
      'title': title,
      'diagnosis': diagnosis,
      'summary': summary,
      'priority': priority,
      'status': status,
      'approval_status': approvalStatus,
      'estimated_total': estimatedTotal,
      'progress_percent': progressPercent,
      'financial_summary': {
        'estimated_total': estimatedTotal,
        'invoiced_total': invoicedTotal,
        'paid_total': paidTotal,
        'remaining_estimate': remainingEstimate,
      },
      'submitted_at': submittedAt?.toIso8601String(),
      'approved_at': approvedAt?.toIso8601String(),
      'rejected_at': rejectedAt?.toIso8601String(),
      'patient_approved_at': patientApprovedAt?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'approval_note': approvalNote,
      'notes': notes,
      'stages': stages.map((stage) => stage.toJson()).toList(),
      'items': items.map((item) => item.toJson()).toList(),
      'sync_version': syncVersion,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  Map<String, Object?> toPayload({bool includeSyncVersion = false}) {
    return {
      'patient_id': patientId,
      'patient_uuid': patientUuid,
      'doctor_id': doctorId,
      'doctor_uuid': doctorUuid,
      'branch_id': branchId,
      'title': title,
      'diagnosis': diagnosis,
      'summary': summary,
      'priority': priority,
      'status': status,
      'approval_status': approvalStatus,
      'notes': notes,
      'stages': stages.map((stage) => stage.toJson()).toList(),
      'items': items.map((item) => item.toJson()).toList(),
      if (includeSyncVersion) 'sync_version': syncVersion,
    };
  }
}

class TreatmentPlanPdfModel {
  const TreatmentPlanPdfModel({
    required this.filename,
    required this.mimeType,
    required this.contentBase64,
  });

  final String filename;
  final String mimeType;
  final String contentBase64;

  factory TreatmentPlanPdfModel.fromJson(Map<String, dynamic> json) {
    return TreatmentPlanPdfModel(
      filename: json['filename']?.toString() ?? 'treatment-plan.pdf',
      mimeType: json['mime_type']?.toString() ?? 'application/pdf',
      contentBase64: json['content_base64']?.toString() ?? '',
    );
  }
}
