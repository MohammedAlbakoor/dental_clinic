import 'package:dental_clinic/core/auth/auth_session.dart';
import 'package:dental_clinic/core/permissions/permission_keys.dart';
import 'package:dental_clinic/features/auth/presentation/controllers/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('offline sessions block high-risk cached permissions', () {
    final state = AuthState(
      isLoading: false,
      isRestoring: false,
      session: AuthSession(
        userId: '1',
        accessToken: 'token',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
        offlineMode: true,
        permissions: const {
          PermissionKeys.usersManage,
          PermissionKeys.patientsView,
        },
      ),
    );

    expect(state.hasPermission(PermissionKeys.usersManage), isFalse);
    expect(state.hasPermission(PermissionKeys.patientsView), isTrue);
  });
}
