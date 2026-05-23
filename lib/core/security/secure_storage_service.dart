import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  const SecureStorageService(this._storage);

  static const _accessTokenKey = 'auth.access_token';
  static const _refreshTokenKey = 'auth.refresh_token';
  static const _authSessionKey = 'auth.session';
  static const _currentUserKey = 'auth.current_user';

  final FlutterSecureStorage _storage;

  Future<String?> readAccessToken() {
    return _storage.read(key: _accessTokenKey);
  }

  Future<void> writeAccessToken(String token) {
    return _storage.write(key: _accessTokenKey, value: token);
  }

  Future<String?> readRefreshToken() {
    return _storage.read(key: _refreshTokenKey);
  }

  Future<void> writeRefreshToken(String token) {
    return _storage.write(key: _refreshTokenKey, value: token);
  }

  Future<String?> readAuthSessionJson() {
    return _storage.read(key: _authSessionKey);
  }

  Future<void> writeAuthSessionJson(String value) {
    return _storage.write(key: _authSessionKey, value: value);
  }

  Future<String?> readCurrentUserJson() {
    return _storage.read(key: _currentUserKey);
  }

  Future<void> writeCurrentUserJson(String value) {
    return _storage.write(key: _currentUserKey, value: value);
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _authSessionKey);
    await _storage.delete(key: _currentUserKey);
  }
}

final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return const SecureStorageService(FlutterSecureStorage());
});
