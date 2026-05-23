import 'dental_chart_item_model.dart';
import 'dental_condition_model.dart';

class DentalChartModel {
  const DentalChartModel({
    required this.patientUuid,
    required this.items,
    required this.conditions,
    required this.surfaces,
    required this.statuses,
    required this.severities,
    this.statusColors = const {},
  });

  final String patientUuid;
  final List<DentalChartItemModel> items;
  final List<DentalConditionModel> conditions;
  final List<String> surfaces;
  final List<String> statuses;
  final List<String> severities;
  final Map<String, String> statusColors;

  factory DentalChartModel.fromJson(Map<String, dynamic> json) {
    return DentalChartModel(
      patientUuid: json['patient_uuid']?.toString() ?? '',
      items: _decodeList(json['items'], DentalChartItemModel.fromJson),
      conditions: _decodeList(
        json['conditions'],
        DentalConditionModel.fromJson,
      ),
      surfaces: _stringList(json['surfaces']),
      statuses: _stringList(json['statuses']),
      severities: _stringList(json['severities']),
      statusColors: {
        if (json['status_colors'] is Map<String, dynamic>)
          for (final entry
              in (json['status_colors'] as Map<String, dynamic>).entries)
            entry.key: entry.value.toString(),
      },
    );
  }

  static List<T> _decodeList<T>(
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

  static List<String> _stringList(Object? value) {
    if (value is! List) {
      return const [];
    }

    return [for (final item in value) item.toString()];
  }
}
