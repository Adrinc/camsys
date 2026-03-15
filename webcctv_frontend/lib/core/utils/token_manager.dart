import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';

/// Gestor de tokens de autenticación
class TokenManager {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  /// Guardar token de acceso
  static Future<void> saveToken(String token) async {
    await _storage.write(key: AppConfig.tokenKey, value: token);
  }

  /// Obtener token de acceso
  static Future<String?> getToken() async {
    return await _storage.read(key: AppConfig.tokenKey);
  }

  /// Guardar refresh token
  static Future<void> saveRefreshToken(String refreshToken) async {
    await _storage.write(key: AppConfig.refreshTokenKey, value: refreshToken);
  }

  /// Obtener refresh token
  static Future<String?> getRefreshToken() async {
    return await _storage.read(key: AppConfig.refreshTokenKey);
  }

  /// Eliminar todos los tokens
  static Future<void> clearTokens() async {
    await _storage.delete(key: AppConfig.tokenKey);
    await _storage.delete(key: AppConfig.refreshTokenKey);
    await _storage.delete(key: AppConfig.userKey);
  }

  /// Verificar si hay un token guardado
  static Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}
