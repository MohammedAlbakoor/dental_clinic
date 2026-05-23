class PatientTagModel {
  const PatientTagModel({
    required this.id,
    required this.uuid,
    required this.name,
    required this.color,
  });

  final int id;
  final String uuid;
  final String name;
  final String color;

  factory PatientTagModel.fromJson(Map<String, dynamic> json) {
    return PatientTagModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      uuid: json['uuid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      color: json['color']?.toString() ?? '#64748b',
    );
  }

  Map<String, Object?> toJson() {
    return {'id': id, 'uuid': uuid, 'name': name, 'color': color};
  }
}
