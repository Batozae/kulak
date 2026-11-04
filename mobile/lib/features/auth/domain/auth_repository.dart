import 'user.dart';

abstract class AuthRepository {
  Future<AppUser> login(String email, String password);
  Future<AppUser?> restoreSession();
  Future<void> logout();
}
