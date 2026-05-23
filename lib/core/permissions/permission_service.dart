import 'package:flutter_riverpod/flutter_riverpod.dart';

class PermissionService {
  const PermissionService();

  bool hasPermission(Set<String> grantedPermissions, String permission) {
    return grantedPermissions.contains(permission);
  }
}

final permissionServiceProvider = Provider<PermissionService>((ref) {
  return const PermissionService();
});
