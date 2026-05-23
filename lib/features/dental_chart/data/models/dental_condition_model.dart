class DentalConditionModel {
  const DentalConditionModel({
    required this.code,
    required this.label,
    required this.group,
    required this.color,
  });

  final String code;
  final String label;
  final String group;
  final String color;

  factory DentalConditionModel.fromJson(Map<String, dynamic> json) {
    return DentalConditionModel(
      code: json['code']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      group: json['group']?.toString() ?? '',
      color: json['color']?.toString() ?? '#f97316',
    );
  }

  Map<String, Object?> toJson() {
    return {'code': code, 'label': label, 'group': group, 'color': color};
  }
}
