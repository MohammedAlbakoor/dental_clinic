import '../permissions/permission_keys.dart';

class AuthSession {
  const AuthSession({
    required this.userId,
    required this.accessToken,
    this.expiresAt,
    this.permissions = const {},
    this.offlineMode = false,
  });

  final String userId;
  final String accessToken;
  final DateTime? expiresAt;
  final Set<String> permissions;
  final bool offlineMode;

  bool get isExpired {
    final expiry = expiresAt;
    return expiry != null && DateTime.now().isAfter(expiry);
  }

  bool hasPermission(String permission) {
    if (offlineMode && offlineBlockedPermissions.contains(permission)) {
      return false;
    }

    return permissions.contains(permission);
  }

  AuthSession copyWith({
    String? userId,
    String? accessToken,
    DateTime? expiresAt,
    Set<String>? permissions,
    bool? offlineMode,
  }) {
    return AuthSession(
      userId: userId ?? this.userId,
      accessToken: accessToken ?? this.accessToken,
      expiresAt: expiresAt ?? this.expiresAt,
      permissions: permissions ?? this.permissions,
      offlineMode: offlineMode ?? this.offlineMode,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'user_id': userId,
      'access_token': accessToken,
      'expires_at': expiresAt?.toIso8601String(),
      'permissions': permissions.toList(),
      'offline_mode': offlineMode,
    };
  }

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final rawPermissions = json['permissions'];

    return AuthSession(
      userId: json['user_id']?.toString() ?? '',
      accessToken: json['access_token']?.toString() ?? '',
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? ''),
      permissions: {
        if (rawPermissions is List)
          for (final permission in rawPermissions) permission.toString(),
      },
      offlineMode: json['offline_mode'] == true,
    );
  }
}

const offlineBlockedPermissions = <String>{
  PermissionKeys.usersManage,
  PermissionKeys.settingsManage,
  PermissionKeys.settingsClinicManage,
  PermissionKeys.settingsBranchManage,
  PermissionKeys.settingsThemeManage,
  PermissionKeys.settingsPrinterManage,
  PermissionKeys.settingsNotificationsManage,
  PermissionKeys.settingsBackupManage,
  PermissionKeys.settingsLocalizationManage,
  PermissionKeys.settingsSecurityManage,
  PermissionKeys.backupsManage,
  PermissionKeys.backupsRestore,
  PermissionKeys.financeDelete,
  PermissionKeys.financeInvoicesDelete,
  PermissionKeys.financeInvoicesVoid,
  PermissionKeys.financePaymentsDelete,
  PermissionKeys.financePaymentsRefund,
  PermissionKeys.purchasesDelete,
  PermissionKeys.purchasesVoid,
  PermissionKeys.supplierPaymentsDelete,
  PermissionKeys.supplierPaymentsVoid,
};
