import 'permission_model.dart';

class RoleModel {
  const RoleModel({
    required this.id,
    required this.uuid,
    required this.name,
    required this.isSystem,
    this.branchScopeMode = 'unrestricted',
    this.doctorScopeMode = 'unrestricted',
    this.description,
    this.permissions = const [],
  });

  final int id;
  final String uuid;
  final String name;
  final bool isSystem;
  final String branchScopeMode;
  final String doctorScopeMode;
  final String? description;
  final List<PermissionModel> permissions;

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    final rawPermissions = json['permissions'];

    return RoleModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      uuid: json['uuid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      isSystem: json['is_system'] == true,
      branchScopeMode:
          json['branch_scope_mode']?.toString() ?? 'unrestricted',
      doctorScopeMode:
          json['doctor_scope_mode']?.toString() ?? 'unrestricted',
      description: json['description']?.toString(),
      permissions: [
        if (rawPermissions is List)
          for (final permission in rawPermissions)
            if (permission is Map<String, dynamic>)
              PermissionModel.fromJson(permission),
      ],
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'uuid': uuid,
      'name': name,
      'is_system': isSystem,
      'branch_scope_mode': branchScopeMode,
      'doctor_scope_mode': doctorScopeMode,
      'description': description,
      'permissions': permissions
          .map((permission) => permission.toJson())
          .toList(),
    };
  }
}
