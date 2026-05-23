class AppointmentFinancialSummaryModel {
  const AppointmentFinancialSummaryModel({
    required this.appointmentUuid,
    required this.invoiceTotal,
    required this.paidAmount,
    required this.remainingAmount,
    required this.visitCount,
    required this.invoiceCount,
    this.visits = const [],
    this.invoices = const [],
  });

  final String appointmentUuid;
  final double invoiceTotal;
  final double paidAmount;
  final double remainingAmount;
  final int visitCount;
  final int invoiceCount;
  final List<AppointmentFinancialVisitModel> visits;
  final List<AppointmentFinancialInvoiceModel> invoices;

  factory AppointmentFinancialSummaryModel.fromJson(Map<String, dynamic> json) {
    return AppointmentFinancialSummaryModel(
      appointmentUuid: json['appointment_uuid']?.toString() ?? '',
      invoiceTotal: _double(json['invoice_total']),
      paidAmount: _double(json['paid_amount']),
      remainingAmount: _double(json['remaining_amount']),
      visitCount: int.tryParse(json['visit_count']?.toString() ?? '') ?? 0,
      invoiceCount: int.tryParse(json['invoice_count']?.toString() ?? '') ?? 0,
      visits: _decodeList(
        json['visits'],
        AppointmentFinancialVisitModel.fromJson,
      ),
      invoices: _decodeList(
        json['invoices'],
        AppointmentFinancialInvoiceModel.fromJson,
      ),
    );
  }
}

class AppointmentFinancialVisitModel {
  const AppointmentFinancialVisitModel({
    this.id,
    required this.uuid,
    this.visitDate,
    this.status,
  });

  final int? id;
  final String uuid;
  final DateTime? visitDate;
  final String? status;

  factory AppointmentFinancialVisitModel.fromJson(Map<String, dynamic> json) {
    return AppointmentFinancialVisitModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      visitDate: DateTime.tryParse(json['visit_date']?.toString() ?? ''),
      status: json['status']?.toString(),
    );
  }
}

class AppointmentFinancialInvoiceModel {
  const AppointmentFinancialInvoiceModel({
    this.id,
    required this.uuid,
    this.invoiceNumber,
    this.visitId,
    this.visitUuid,
    this.invoiceDate,
    required this.total,
    required this.paidAmount,
    required this.remainingAmount,
    this.status,
  });

  final int? id;
  final String uuid;
  final String? invoiceNumber;
  final int? visitId;
  final String? visitUuid;
  final DateTime? invoiceDate;
  final double total;
  final double paidAmount;
  final double remainingAmount;
  final String? status;

  factory AppointmentFinancialInvoiceModel.fromJson(Map<String, dynamic> json) {
    return AppointmentFinancialInvoiceModel(
      id: int.tryParse(json['id']?.toString() ?? ''),
      uuid: json['uuid']?.toString() ?? '',
      invoiceNumber: json['invoice_number']?.toString(),
      visitId: int.tryParse(json['visit_id']?.toString() ?? ''),
      visitUuid: json['visit_uuid']?.toString(),
      invoiceDate: DateTime.tryParse(json['invoice_date']?.toString() ?? ''),
      total: _double(json['total']),
      paidAmount: _double(json['paid_amount']),
      remainingAmount: _double(json['remaining_amount']),
      status: json['status']?.toString(),
    );
  }
}

double _double(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

List<T> _decodeList<T>(
  Object? json,
  T Function(Map<String, dynamic> item) decoder,
) {
  if (json is! List) return const [];

  return [
    for (final item in json)
      if (item is Map<String, dynamic>) decoder(item),
  ];
}
