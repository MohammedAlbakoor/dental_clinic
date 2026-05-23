import 'auth_session.dart';

class PermissionGuard {
  const PermissionGuard();

  bool canActivate(AuthSession? session, String permission) {
    return session?.hasPermission(permission) ?? false;
  }
}
