import '../entities/user.dart';
import '../entities/auth_token.dart';
import '../../data/models/login_request_model.dart';

abstract class AuthRepository {
  Future<AuthToken> login(LoginRequestModel request);
  Future<void> logout();
  Future<User> getCurrentUser();
  Future<AuthToken> refreshToken(String refreshToken);
  Future<void> updatePreferredLanguage(String language);
}
