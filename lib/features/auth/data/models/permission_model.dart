class PermissionModel {
  const PermissionModel({
    required this.id,
    required this.key,
    required this.label,
    required this.group,
    this.description,
  });

  final int id;
  final String key;
  final String label;
  final String group;
  final String? description;

  factory PermissionModel.fromJson(Map<String, dynamic> json) {
    return PermissionModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      group: json['group']?.toString() ?? '',
      description: json['description']?.toString(),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'key': key,
      'label': label,
      'group': group,
      'description': description,
    };
  }
}
