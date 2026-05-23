import 'auth_session.dart';

class AuthGuard {
  const AuthGuard();

  bool canActivate(AuthSession? session) {
    return session != null &&
        session.accessToken.isNotEmpty &&
        !session.isExpired;
  }
}
