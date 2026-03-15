import '../../domain/entities/auth_token.dart';
import '../../domain/entities/user.dart';
import 'user_model.dart';

class AuthResponseModel {
  final AuthToken token;
  final User user;

  AuthResponseModel({
    required this.token,
    required this.user,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    
    DateTime parseExpiresAt(dynamic value) {
      if (value == null) {
        return DateTime.now().add(const Duration(hours: 24));
      }
      if (value is String) {
        try {
          return DateTime.parse(value);
        } catch (e) {
          return DateTime.now().add(const Duration(hours: 24));
        }
      }
      if (value is DateTime) {
        return value;
      }
      return DateTime.now().add(const Duration(hours: 24));
    }
    
    // El backend devuelve user en LoginResponse
    final userData = data['user'] as Map<String, dynamic>? ?? data;
    
    // Asegurar que tenant_id se mapee a companyId
    if (userData['tenant_id'] != null && userData['company_id'] == null) {
      userData['company_id'] = userData['tenant_id'];
      userData['current_company_id'] = userData['tenant_id'];
    }
    
    // Si el JWT tiene claims, extraerlos
    if (data['current_company_id'] != null) {
      userData['current_company_id'] = data['current_company_id'];
    }
    if (data['companies'] != null) {
      userData['companies'] = data['companies'];
    }
    
    return AuthResponseModel(
      token: AuthToken(
        accessToken: data['token'] as String? ?? data['access_token'] as String? ?? '',
        refreshToken: data['refresh_token'] as String?,
        expiresAt: parseExpiresAt(data['expires_at']),
      ),
      user: UserModel.fromJson(userData),
    );
  }
}
