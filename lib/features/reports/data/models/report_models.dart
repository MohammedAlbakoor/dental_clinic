class ReportFiltersModel {
  const ReportFiltersModel({
    this.from,
    this.to,
    this.branchId,
    this.doctorId,
    this.patientId,
    this.groupBy = 'day',
  });

  final DateTime? from;
  final DateTime? to;
  final int? branchId;
  final int? doctorId;
  final int? patientId;
  final String groupBy;

  ReportFiltersModel copyWith({
    DateTime? from,
    DateTime? to,
    int? branchId,
    int? doctorId,
    int? patientId,
    String? groupBy,
    bool clearFrom = false,
    bool clearTo = false,
    bool clearBranch = false,
    bool clearDoctor = false,
    bool clearPatient = false,
  }) {
    return ReportFiltersModel(
      from: clearFrom ? null : from ?? this.from,
      to: clearTo ? null : to ?? this.to,
      branchId: clearBranch ? null : branchId ?? this.branchId,
      doctorId: clearDoctor ? null : doctorId ?? this.doctorId,
      patientId: clearPatient ? null : patientId ?? this.patientId,
      groupBy: groupBy ?? this.groupBy,
    );
  }

  Map<String, Object?> toQueryParameters() {
    return {
      if (from != null) 'from': _dateOnly(from!),
      if (to != null) 'to': _dateOnly(to!),
      if (branchId != null) 'branch_id': branchId,
      if (doctorId != null) 'doctor_id': doctorId,
      if (patientId != null) 'patient_id': patientId,
      'group_by': groupBy,
    };
  }

  Map<String, Object?> toJson() => toQueryParameters();

  bool get hasDateError {
    if (from == null || to == null) return false;
    return from!.isAfter(to!);
  }

  static String _dateOnly(DateTime value) {
    final local = value.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }
}

class ReportDataModel {
  const ReportDataModel(this.values);

  final Map<String, Object?> values;

  factory ReportDataModel.fromJson(Map<String, dynamic> json) {
    return ReportDataModel(Map<String, Object?>.from(json));
  }

  factory ReportDataModel.empty() => const ReportDataModel({});

  Map<String, Object?> map(String key) {
    final value = values[key];
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return value.cast<String, Object?>();
    return const {};
  }

  num number(String key, {Map<String, Object?>? source}) {
    final value = (source ?? values)[key];
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '') ?? 0;
  }

  List<ReportCountModel> counts(String key) {
    final value = values[key];
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is Map<String, dynamic>) ReportCountModel.fromJson(item),
    ];
  }

  List<ReportKpiModel> kpis() {
    final value = values['kpis'];
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is Map<String, dynamic>) ReportKpiModel.fromJson(item),
    ];
  }

  List<ReportChartPointModel> chart(String key) {
    final charts = map('charts');
    final value = charts[key];
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is Map<String, dynamic>) ReportChartPointModel.fromJson(item),
    ];
  }
}

class ReportKpiModel {
  const ReportKpiModel({
    required this.label,
    required this.value,
    required this.format,
    required this.tone,
  });

  final String label;
  final num value;
  final String format;
  final String tone;

  factory ReportKpiModel.fromJson(Map<String, dynamic> json) {
    return ReportKpiModel(
      label: json['label']?.toString() ?? '',
      value: num.tryParse(json['value']?.toString() ?? '') ?? 0,
      format: json['format']?.toString() ?? 'count',
      tone: json['tone']?.toString() ?? 'info',
    );
  }
}

class ReportChartPointModel {
  const ReportChartPointModel({required this.label, required this.value});

  final String label;
  final num value;

  factory ReportChartPointModel.fromJson(Map<String, dynamic> json) {
    return ReportChartPointModel(
      label: json['label']?.toString() ?? '',
      value:
          num.tryParse((json['value'] ?? json['count'])?.toString() ?? '') ?? 0,
    );
  }
}

class ReportCountModel {
  const ReportCountModel({required this.label, required this.count});

  final String label;
  final int count;

  factory ReportCountModel.fromJson(Map<String, dynamic> json) {
    return ReportCountModel(
      label: json['label']?.toString() ?? '',
      count: int.tryParse(json['count']?.toString() ?? '') ?? 0,
    );
  }
}

class ReportExportModel {
  const ReportExportModel({
    required this.exportId,
    required this.report,
    required this.format,
    required this.status,
    this.filters = const {},
    this.filename,
    this.sizeBytes = 0,
    this.completedAt,
  });

  final String exportId;
  final String report;
  final String format;
  final String status;
  final Map<String, Object?> filters;
  final String? filename;
  final int sizeBytes;
  final DateTime? completedAt;

  factory ReportExportModel.fromJson(Map<String, dynamic> json) {
    return ReportExportModel(
      exportId: json['export_id']?.toString() ?? json['uuid']?.toString() ?? '',
      report: json['report']?.toString() ?? '',
      format: json['format']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      filters: _mapOrEmpty(json['filters']),
      filename: json['filename']?.toString(),
      sizeBytes: int.tryParse(json['size_bytes']?.toString() ?? '') ?? 0,
      completedAt: DateTime.tryParse(json['completed_at']?.toString() ?? ''),
    );
  }
}

class ScheduledReportModel {
  const ScheduledReportModel({
    required this.uuid,
    required this.name,
    required this.report,
    required this.format,
    required this.enabled,
    required this.frequency,
    required this.timeOfDay,
    required this.timezone,
    this.nextRunAt,
    this.lastRunAt,
    this.lastExportUuid,
  });

  final String uuid;
  final String name;
  final String report;
  final String format;
  final bool enabled;
  final String frequency;
  final String timeOfDay;
  final String timezone;
  final DateTime? nextRunAt;
  final DateTime? lastRunAt;
  final String? lastExportUuid;

  factory ScheduledReportModel.fromJson(Map<String, dynamic> json) {
    return ScheduledReportModel(
      uuid: json['uuid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      report: json['report']?.toString() ?? '',
      format: json['format']?.toString() ?? 'pdf',
      enabled: json['enabled'] == true,
      frequency: json['frequency']?.toString() ?? 'weekly',
      timeOfDay: json['time_of_day']?.toString() ?? '07:00',
      timezone: json['timezone']?.toString() ?? 'UTC',
      nextRunAt: DateTime.tryParse(json['next_run_at']?.toString() ?? ''),
      lastRunAt: DateTime.tryParse(json['last_run_at']?.toString() ?? ''),
      lastExportUuid: json['last_export_uuid']?.toString(),
    );
  }
}

Map<String, Object?> _mapOrEmpty(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.cast<String, Object?>();
  return const {};
}

List<T> decodeReportList<T>(
  Object? json,
  T Function(Map<String, dynamic>) decoder,
) {
  if (json is! List) return const [];
  return json
      .whereType<Map>()
      .map((item) => decoder(Map<String, dynamic>.from(item)))
      .toList();
}
