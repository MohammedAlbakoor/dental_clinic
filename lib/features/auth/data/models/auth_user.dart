import 'role_model.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.uuid,
    required this.name,
    required this.email,
    required this.status,
    this.phone,
    this.avatar,
    this.role,
    this.permissions = const {},
    this.lastLoginAt,
  });

  final int id;
  final String uuid;
  final String name;
  final String email;
  final String? phone;
  final String? avatar;
  final String status;
  final RoleModel? role;
  final Set<String> permissions;
  final DateTime? lastLoginAt;

  bool get isActive => status == 'active';

  AuthUser copyWith({
    int? id,
    String? uuid,
    String? name,
    String? email,
    String? phone,
    String? avatar,
    String? status,
    RoleModel? role,
    Set<String>? permissions,
    DateTime? lastLoginAt,
  }) {
    return AuthUser(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      avatar: avatar ?? this.avatar,
      status: status ?? this.status,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    );
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final rawRole = json['role'];
    final rawPermissions = json['permissions'];

    return AuthUser(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      uuid: json['uuid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      avatar: json['avatar']?.toString(),
      status: json['status']?.toString() ?? 'inactive',
      role: rawRole is Map<String, dynamic>
          ? RoleModel.fromJson(rawRole)
          : null,
      permissions: {
        if (rawPermissions is List)
          for (final permission in rawPermissions) permission.toString(),
      },
      lastLoginAt: DateTime.tryParse(json['last_login_at']?.toString() ?? ''),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'uuid': uuid,
      'name': name,
      'email': email,
      'phone': phone,
      'avatar': avatar,
      'status': status,
      'role': role?.toJson(),
      'permissions': permissions.toList(),
      'last_login_at': lastLoginAt?.toIso8601String(),
    };
  }
}
