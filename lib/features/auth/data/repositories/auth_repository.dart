import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/auth/auth_session.dart';
import '../models/auth_user.dart';
import '../models/permission_model.dart';
import '../models/role_model.dart';

class AuthLoginResult {
  const AuthLoginResult({required this.session, required this.user});

  final AuthSession session;
  final AuthUser user;
}

class AuthProfileResult {
  const AuthProfileResult({required this.user, required this.permissions});

  final AuthUser user;
  final Set<String> permissions;
}

class AuthRepository {
  const AuthRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<AuthLoginResult> login({
    required String identifier,
    required String password,
    required bool remember,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.authLogin,
      data: {
        'identifier': identifier,
        'password': password,
        'remember': remember,
      },
      decoder: _asMap,
    );

    final data = response.data ?? const {};
    final accessToken = data['access_token']?.toString() ?? '';
    final rawUser = data['user'];
    final permissions = _stringSet(data['permissions']);

    if (accessToken.isEmpty || rawUser is! Map<String, dynamic>) {
      throw const ApiException(message: 'Invalid login response.');
    }

    final user = AuthUser.fromJson(rawUser).copyWith(permissions: permissions);

    return AuthLoginResult(
      user: user,
      session: AuthSession(
        userId: user.id.toString(),
        accessToken: accessToken,
        expiresAt: DateTime.tryParse(data['expires_at']?.toString() ?? ''),
        permissions: permissions,
      ),
    );
  }

  Future<AuthProfileResult> me() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.authMe,
      decoder: _asMap,
    );
    final data = response.data ?? const {};
    final rawUser = data['user'];
    final permissions = _stringSet(data['permissions']);

    if (rawUser is! Map<String, dynamic>) {
      throw const ApiException(message: 'Invalid profile response.');
    }

    return AuthProfileResult(
      user: AuthUser.fromJson(rawUser).copyWith(permissions: permissions),
      permissions: permissions,
    );
  }

  Future<AuthSession> refresh(AuthSession current) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.authRefresh,
      decoder: _asMap,
    );
    final data = response.data ?? const {};
    final accessToken = data['access_token']?.toString() ?? '';

    if (accessToken.isEmpty) {
      throw const ApiException(message: 'Invalid token refresh response.');
    }

    return current.copyWith(
      accessToken: accessToken,
      expiresAt: DateTime.tryParse(data['expires_at']?.toString() ?? ''),
      offlineMode: false,
    );
  }

  Future<void> logout() async {
    await _apiClient.post<void>(ApiEndpoints.authLogout, decoder: (_) {});
  }

  Future<void> forgotPassword(String email) async {
    await _apiClient.post<void>(
      ApiEndpoints.authForgotPassword,
      data: {'email': email},
      decoder: (_) {},
    );
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _apiClient.post<void>(
      ApiEndpoints.authResetPassword,
      data: {
        'email': email,
        'token': token,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
      decoder: (_) {},
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _apiClient.post<void>(
      ApiEndpoints.authChangePassword,
      data: {
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
      decoder: (_) {},
    );
  }

  Future<List<PermissionModel>> permissions() async {
    final response = await _apiClient.get<List<PermissionModel>>(
      ApiEndpoints.permissions,
      decoder: (json) => _decodeList(json, PermissionModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<List<RoleModel>> roles() async {
    final response = await _apiClient.get<List<RoleModel>>(
      ApiEndpoints.roles,
      decoder: (json) => _decodeList(json, RoleModel.fromJson),
    );

    return response.data ?? const [];
  }

  Future<RoleModel> createRole({
    required String name,
    String? description,
    required String branchScopeMode,
    required String doctorScopeMode,
    required List<String> permissions,
  }) async {
    final response = await _apiClient.post<RoleModel>(
      ApiEndpoints.roles,
      data: {
        'name': name,
        'description': description,
        'branch_scope_mode': branchScopeMode,
        'doctor_scope_mode': doctorScopeMode,
        'permissions': permissions,
      },
      decoder: (json) => RoleModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<RoleModel> updateRole({
    required RoleModel role,
    required String name,
    String? description,
    required String branchScopeMode,
    required String doctorScopeMode,
    required List<String> permissions,
  }) async {
    final response = await _apiClient.put<RoleModel>(
      '${ApiEndpoints.roles}/${role.id}',
      data: {
        'name': name,
        'description': description,
        'branch_scope_mode': branchScopeMode,
        'doctor_scope_mode': doctorScopeMode,
        'permissions': permissions,
      },
      decoder: (json) => RoleModel.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<void> deleteRole(RoleModel role) async {
    await _apiClient.delete<void>(
      '${ApiEndpoints.roles}/${role.id}',
      decoder: (_) {},
    );
  }

  Future<List<AuthUser>> users() async {
    final response = await _apiClient.get<List<AuthUser>>(
      ApiEndpoints.users,
      decoder: (json) => _decodeList(json, AuthUser.fromJson),
    );

    return response.data ?? const [];
  }

  Future<AuthUser> createUser({
    required String name,
    required String email,
    String? phone,
    required String password,
    required String status,
    int? roleId,
  }) async {
    final response = await _apiClient.post<AuthUser>(
      ApiEndpoints.users,
      data: {
        'name': name,
        'email': email,
        'phone': phone?.isEmpty == true ? null : phone,
        'password': password,
        'status': status,
        'role_id': roleId,
      },
      decoder: (json) => AuthUser.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<AuthUser> updateUser({
    required AuthUser user,
    required String name,
    required String email,
    String? phone,
    String? password,
    required String status,
    int? roleId,
  }) async {
    final payload = <String, Object?>{
      'name': name,
      'email': email,
      'phone': phone?.isEmpty == true ? null : phone,
      'status': status,
      'role_id': roleId,
    };

    if (password != null && password.isNotEmpty) {
      payload['password'] = password;
    }

    final response = await _apiClient.put<AuthUser>(
      '${ApiEndpoints.users}/${user.id}',
      data: payload,
      decoder: (json) => AuthUser.fromJson(_asMap(json)),
    );

    return response.data!;
  }

  Future<void> deleteUser(AuthUser user) async {
    await _apiClient.delete<void>(
      '${ApiEndpoints.users}/${user.id}',
      decoder: (_) {},
    );
  }

  static Map<String, dynamic> _asMap(Object? json) {
    if (json is Map<String, dynamic>) {
      return json;
    }

    return const {};
  }

  static List<T> _decodeList<T>(
    Object? json,
    T Function(Map<String, dynamic> item) decoder,
  ) {
    if (json is! List) {
      return const [];
    }

    return [
      for (final item in json)
        if (item is Map<String, dynamic>) decoder(item),
    ];
  }

  static Set<String> _stringSet(Object? json) {
    if (json is! List) {
      return const {};
    }

    return {for (final item in json) item.toString()};
  }
}
