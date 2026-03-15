import 'dart:async';

/// Servicio singleton para manejar eventos de sesión de autenticación
class AuthSessionService {
  static final AuthSessionService _instance = AuthSessionService._internal();
  factory AuthSessionService() => _instance;
  AuthSessionService._internal();

  // Stream controller para eventos de sesión expirada
  final _sessionExpiredController = StreamController<void>.broadcast();

  /// Stream que emite cuando la sesión ha expirado
  Stream<void> get onSessionExpired => _sessionExpiredController.stream;

  /// Notifica que la sesión ha expirado (token inválido/expirado)
  void notifySessionExpired() {
    _sessionExpiredController.add(null);
  }

  /// Libera recursos
  void dispose() {
    _sessionExpiredController.close();
  }
}
