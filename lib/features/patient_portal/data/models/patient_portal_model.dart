class PatientPortalModel {
  const PatientPortalModel({
    required this.portal,
    required this.patient,
    required this.appointments,
    required this.appointmentRequestOptions,
    required this.visits,
    required this.treatmentPlans,
    required this.invoices,
    required this.payments,
    required this.prescriptions,
  });

  final PortalStatusModel portal;
  final PortalPatientModel patient;
  final List<PortalSummaryItemModel> appointments;
  final PortalAppointmentRequestOptionsModel appointmentRequestOptions;
  final List<PortalSummaryItemModel> visits;
  final List<PortalSummaryItemModel> treatmentPlans;
  final List<PortalSummaryItemModel> invoices;
  final List<PortalSummaryItemModel> payments;
  final List<PortalSummaryItemModel> prescriptions;

  factory PatientPortalModel.fromJson(Map<String, dynamic> json) {
    return PatientPortalModel(
      portal: PortalStatusModel.fromJson(_map(json['portal'])),
      patient: PortalPatientModel.fromJson(_map(json['patient'])),
      appointments: _items(json['appointments'], _appointmentItem),
      appointmentRequestOptions: PortalAppointmentRequestOptionsModel.fromJson(
        _map(json['appointment_request_options']),
      ),
      visits: _items(json['visits'], _visitItem),
      treatmentPlans: _items(json['treatment_plans'], _treatmentPlanItem),
      invoices: _items(json['invoices'], _invoiceItem),
      payments: _items(json['payments'], _paymentItem),
      prescriptions: _items(json['prescriptions'], _prescriptionItem),
    );
  }
}

class PortalAppointmentRequestOptionsModel {
  const PortalAppointmentRequestOptionsModel({
    this.branches = const [],
    this.doctors = const [],
  });

  final List<PortalReferenceOptionModel> branches;
  final List<PortalReferenceOptionModel> doctors;

  factory PortalAppointmentRequestOptionsModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return PortalAppointmentRequestOptionsModel(
      branches: _optionItems(json['branches']),
      doctors: _optionItems(json['doctors']),
    );
  }
}

class PortalReferenceOptionModel {
  const PortalReferenceOptionModel({
    required this.id,
    required this.name,
    this.subtitle,
  });

  final int id;
  final String name;
  final String? subtitle;

  factory PortalReferenceOptionModel.fromJson(Map<String, dynamic> json) {
    return PortalReferenceOptionModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
      subtitle: json['specialty']?.toString(),
    );
  }
}

class PortalStatusModel {
  const PortalStatusModel({
    required this.status,
    required this.visibility,
    this.expiresAt,
  });

  final String status;
  final DateTime? expiresAt;
  final Map<String, bool> visibility;

  factory PortalStatusModel.fromJson(Map<String, dynamic> json) {
    final visibility = _map(json['visibility']);
    return PortalStatusModel(
      status: json['status']?.toString() ?? 'active',
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? ''),
      visibility: {
        for (final entry in visibility.entries)
          entry.key: entry.value == true || entry.value?.toString() == '1',
      },
    );
  }
}

class PortalPatientModel {
  const PortalPatientModel({
    required this.uuid,
    required this.fileNumber,
    required this.fullName,
    this.phone,
    this.whatsapp,
    this.email,
    this.birthDate,
    this.status,
  });

  final String uuid;
  final String fileNumber;
  final String fullName;
  final String? phone;
  final String? whatsapp;
  final String? email;
  final String? birthDate;
  final String? status;

  factory PortalPatientModel.fromJson(Map<String, dynamic> json) {
    return PortalPatientModel(
      uuid: json['uuid']?.toString() ?? '',
      fileNumber: json['file_number']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      phone: json['phone']?.toString(),
      whatsapp: json['whatsapp']?.toString(),
      email: json['email']?.toString(),
      birthDate: json['birth_date']?.toString(),
      status: json['status']?.toString(),
    );
  }
}

class PortalSummaryItemModel {
  const PortalSummaryItemModel({
    required this.title,
    this.uuid,
    this.subtitle,
    this.status,
    this.date,
    this.amount,
    this.details = const [],
    this.dueDate,
    this.totalAmount,
    this.paidAmount,
    this.isRefund = false,
    this.canConfirm = false,
    this.canCancel = false,
  });

  final String? uuid;
  final String title;
  final String? subtitle;
  final String? status;
  final String? date;
  final String? amount;
  final List<String> details;
  final String? dueDate;
  final String? totalAmount;
  final String? paidAmount;
  final bool isRefund;
  final bool canConfirm;
  final bool canCancel;

  factory PortalSummaryItemModel.fromAppointmentJson(
    Map<String, dynamic> json,
  ) {
    return _appointmentItem(json);
  }
}

List<PortalSummaryItemModel> _items(
  Object? value,
  PortalSummaryItemModel Function(Map<String, dynamic> json) decoder,
) {
  if (value is! List) {
    return const [];
  }

  return [
    for (final item in value)
      if (item is Map<String, dynamic>) decoder(item),
  ];
}

PortalSummaryItemModel _appointmentItem(Map<String, dynamic> json) {
  final details = [
    _nullableText(json['confirmation_status']),
    _nullableText(json['doctor_name']),
    _nullableText(json['branch_name']),
    _nullableText(json['chair_name']),
  ].nonNulls.toList();

  return PortalSummaryItemModel(
    uuid: json['uuid']?.toString(),
    title: json['title']?.toString() ?? '',
    subtitle: json['appointment_type']?.toString(),
    status: json['status']?.toString(),
    date: json['start_at']?.toString(),
    details: details,
    canConfirm: _bool(json['can_confirm']),
    canCancel: _bool(json['can_cancel']),
  );
}

List<PortalReferenceOptionModel> _optionItems(Object? value) {
  if (value is! List) {
    return const [];
  }

  return [
    for (final item in value)
      if (item is Map<String, dynamic>)
        PortalReferenceOptionModel.fromJson(item),
  ].where((item) => item.id > 0 && item.name.isNotEmpty).toList();
}

PortalSummaryItemModel _visitItem(Map<String, dynamic> json) {
  return PortalSummaryItemModel(
    title:
        json['chief_complaint']?.toString() ?? json['status']?.toString() ?? '',
    subtitle: json['diagnosis']?.toString(),
    status: json['status']?.toString(),
    date: json['visit_date']?.toString(),
    details: [_nullableText(json['treatment_done'])].nonNulls.toList(),
  );
}

PortalSummaryItemModel _treatmentPlanItem(Map<String, dynamic> json) {
  return PortalSummaryItemModel(
    title: json['title']?.toString() ?? json['plan_number']?.toString() ?? '',
    subtitle: json['summary']?.toString(),
    status: json['approval_status']?.toString() ?? json['status']?.toString(),
    amount: _money(json['estimated_total']),
    details: [
      _nullableText(json['plan_number']),
      if (json['progress_percent'] != null) '${json['progress_percent']}%',
    ].nonNulls.toList(),
  );
}

PortalSummaryItemModel _invoiceItem(Map<String, dynamic> json) {
  return PortalSummaryItemModel(
    title: json['invoice_number']?.toString() ?? '',
    status: json['status']?.toString(),
    date: json['invoice_date']?.toString(),
    amount: _money(json['remaining_amount']),
    dueDate: _nullableText(json['due_date']),
    totalAmount: _money(json['total']),
    paidAmount: _money(json['paid_amount']),
  );
}

PortalSummaryItemModel _paymentItem(Map<String, dynamic> json) {
  return PortalSummaryItemModel(
    title:
        json['reference_number']?.toString() ??
        json['payment_method']?.toString() ??
        '',
    subtitle: json['payment_method']?.toString(),
    date: json['payment_date']?.toString(),
    amount: _money(json['amount']),
    isRefund: _bool(json['is_refund']),
  );
}

PortalSummaryItemModel _prescriptionItem(Map<String, dynamic> json) {
  final medications = (json['items'] is List ? json['items'] as List : const [])
      .whereType<Map<String, dynamic>>()
      .map((item) => item['medication_name']?.toString())
      .whereType<String>()
      .where((item) => item.isNotEmpty)
      .join(', ');
  return PortalSummaryItemModel(
    title:
        json['prescription_number']?.toString() ??
        json['diagnosis']?.toString() ??
        '',
    subtitle: medications.isEmpty
        ? json['instructions']?.toString()
        : medications,
    status: json['status']?.toString(),
    date: json['issued_at']?.toString(),
    details: [_nullableText(json['expires_at'])].nonNulls.toList(),
  );
}

Map<String, dynamic> _map(Object? value) {
  return value is Map<String, dynamic> ? value : <String, dynamic>{};
}

String? _nullableText(Object? value) {
  final text = value?.toString();
  return text == null || text.isEmpty ? null : text;
}

String? _money(Object? value) {
  final amount = double.tryParse(value?.toString() ?? '');
  if (amount == null) {
    return null;
  }
  return amount.toStringAsFixed(2);
}

bool _bool(Object? value) {
  if (value is bool) {
    return value;
  }
  return value?.toString() == '1' || value?.toString().toLowerCase() == 'true';
}
