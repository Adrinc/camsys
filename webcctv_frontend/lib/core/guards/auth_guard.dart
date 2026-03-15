import 'package:flutter/foundation.dart';
import '../utils/token_manager.dart';

/// Guard para proteger rutas que requieren autenticación
class AuthGuard {
  /// Verificar si el usuario está autenticado
  static Future<bool> canActivate() async {
    final hasToken = await TokenManager.hasToken();
    
      if (kDebugMode) {
        debugPrint('🔒 [AUTH GUARD] Verificando autenticación...');
        debugPrint('🔒 [AUTH GUARD] Tiene token: $hasToken');
        if (hasToken) {
          final token = await TokenManager.getToken();
          if (token != null) {
            final preview = token.length > 20 ? token.substring(0, 20) : token;
            debugPrint('🔒 [AUTH GUARD] Token (primeros 20 chars): $preview...');
          }
        }
      }
    
    return hasToken;
  }
}
