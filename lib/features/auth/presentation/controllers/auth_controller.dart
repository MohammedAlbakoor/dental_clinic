import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/auth/auth_session.dart';
import '../../../../core/permissions/permission_keys.dart';
import '../../../../core/security/secure_storage_service.dart';
import '../../data/models/auth_user.dart';
import '../../data/models/permission_model.dart';
import '../../data/models/role_model.dart';
import '../../data/repositories/auth_repository.dart';

class AuthState {
  const AuthState({
    required this.isLoading,
    required this.isRestoring,
    this.session,
    this.currentUser,
    this.errorMessage,
  });

  factory AuthState.initial() {
    return const AuthState(isLoading: false, isRestoring: false);
  }

  final bool isLoading;
  final bool isRestoring;
  final AuthSession? session;
  final AuthUser? currentUser;
  final String? errorMessage;

  bool get isAuthenticated {
    return session != null &&
        session!.accessToken.isNotEmpty &&
        !session!.isExpired;
  }

  bool get isOffline => session?.offlineMode ?? false;

  bool hasPermission(String permission) {
    return session?.hasPermission(permission) ?? false;
  }

  AuthState copyWith({
    bool? isLoading,
    bool? isRestoring,
    AuthSession? session,
    AuthUser? currentUser,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isRestoring: isRestoring ?? this.isRestoring,
      session: session ?? this.session,
      currentUser: currentUser ?? this.currentUser,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future<void>.microtask(restoreSession);
    return AuthState.initial();
  }

  Future<void> restoreSession() async {
    if (state.isRestoring || state.isAuthenticated) {
      return;
    }

    state = state.copyWith(isRestoring: true, clearError: true);

    try {
      final storage = ref.read(secureStorageServiceProvider);
      final sessionJson = await storage.readAuthSessionJson();
      if (sessionJson == null || sessionJson.isEmpty) {
        state = AuthState.initial();
        return;
      }

      final decodedSession = jsonDecode(sessionJson);
      if (decodedSession is! Map<String, dynamic>) {
        await storage.clearSession();
        state = AuthState.initial();
        return;
      }

      final session = AuthSession.fromJson(decodedSession);
      if (session.accessToken.isEmpty || session.isExpired) {
        await storage.clearSession();
        state = AuthState.initial();
        return;
      }

      AuthUser? cachedUser;
      final userJson = await storage.readCurrentUserJson();
      if (userJson != null && userJson.isNotEmpty) {
        final decodedUser = jsonDecode(userJson);
        if (decodedUser is Map<String, dynamic>) {
          cachedUser = AuthUser.fromJson(decodedUser);
        }
      }

      final offlineSession = session.copyWith(offlineMode: true);
      state = AuthState(
        isLoading: false,
        isRestoring: false,
        session: offlineSession,
        currentUser: cachedUser,
      );

      await _loadCurrentUserFromServer();
    } catch (error) {
      if (_isUnauthorized(error)) {
        await ref.read(secureStorageServiceProvider).clearSession();
        state = AuthState.initial();
        return;
      }
      state = state.copyWith(isRestoring: false);
    }
  }

  Future<bool> login({
    required String identifier,
    required String password,
    required bool remember,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final result = await ref
          .read(authRepositoryProvider)
          .login(
            identifier: identifier,
            password: password,
            remember: remember,
          );

      await _persistSession(result.session, result.user);

      state = AuthState(
        isLoading: false,
        isRestoring: false,
        session: result.session,
        currentUser: result.user,
      );

      return true;
    } catch (error) {
      if (_isUnauthorized(error)) {
        await ref.read(secureStorageServiceProvider).clearSession();
        state = AuthState.initial();
        return false;
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendlyError(error),
      );
      return false;
    }
  }

  Future<void> refreshCurrentUser() async {
    if (!state.isAuthenticated) {
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      await _loadCurrentUserFromServer();
      state = state.copyWith(isLoading: false);
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendlyError(error),
      );
    }
  }

  Future<void> logout() async {
    final storage = ref.read(secureStorageServiceProvider);

    try {
      if (state.isAuthenticated && !state.isOffline) {
        await ref.read(authRepositoryProvider).logout();
      }
    } catch (_) {
      // Local logout must still clear an expired or offline session.
    }

    await storage.clearSession();
    state = AuthState.initial();
  }

  bool hasPermission(String permission) {
    return state.hasPermission(permission);
  }

  bool get canManageUsers => hasPermission(PermissionKeys.usersManage);

  Future<void> _loadCurrentUserFromServer() async {
    final profile = await ref.read(authRepositoryProvider).me();
    final current = state.session;
    if (current == null) {
      return;
    }

    final session = current.copyWith(
      permissions: profile.permissions,
      offlineMode: false,
    );
    final user = profile.user.copyWith(permissions: profile.permissions);

    await _persistSession(session, user);

    state = AuthState(
      isLoading: false,
      isRestoring: false,
      session: session,
      currentUser: user,
    );
  }

  Future<void> _persistSession(AuthSession session, AuthUser user) async {
    final storage = ref.read(secureStorageServiceProvider);
    await storage.writeAccessToken(session.accessToken);
    await storage.writeAuthSessionJson(jsonEncode(session.toJson()));
    await storage.writeCurrentUserJson(jsonEncode(user.toJson()));
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.message;
    }

    return 'Unable to complete the authentication request.';
  }

  bool _isUnauthorized(Object error) {
    return error is ApiException && error.statusCode == 401;
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

final authSessionProvider = Provider<AuthSession?>((ref) {
  return ref.watch(authControllerProvider).session;
});

final currentUserProvider = Provider<AuthUser?>((ref) {
  return ref.watch(authControllerProvider).currentUser;
});

final permissionsProvider = FutureProvider<List<PermissionModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.isAuthenticated ||
      !auth.hasPermission(PermissionKeys.usersManage)) {
    return const [];
  }

  return ref.watch(authRepositoryProvider).permissions();
});

final rolesProvider = FutureProvider<List<RoleModel>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.isAuthenticated ||
      !auth.hasPermission(PermissionKeys.usersManage)) {
    return const [];
  }

  return ref.watch(authRepositoryProvider).roles();
});

final usersProvider = FutureProvider<List<AuthUser>>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.isAuthenticated ||
      !auth.hasPermission(PermissionKeys.usersManage)) {
    return const [];
  }

  return ref.watch(authRepositoryProvider).users();
});
