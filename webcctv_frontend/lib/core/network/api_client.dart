import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../utils/token_manager.dart';
import '../services/auth_session_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cliente API con soporte multi-tenant
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  static ApiClient get instance => _instance;

  late final Dio _dio;

  ApiClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _setupInterceptors();
  }

  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (kDebugMode) {
            debugPrint(
                '🌐 [API] Request: ${options.method} ${options.baseUrl}${options.path}');
            debugPrint('🌐 [API] Data: ${options.data}');
          }

          // No enviar headers de autenticación/tenant en rutas de login
          final isAuthRoute = options.path.contains('/auth/login') ||
              options.path.contains('/auth/register');

          if (!isAuthRoute) {
            // Agregar token de autenticación solo si no es ruta de auth
            final token = await TokenManager.getToken();
            if (token != null) {
              options.headers['Authorization'] = 'Bearer $token';
            }

            // Agregar company_id para multi-tenant solo si no es ruta de auth
            final companyId = await _getCurrentCompanyId();
            if (companyId != null) {
              options.headers['X-Company-ID'] = companyId;
            }
          }

          if (kDebugMode) {
            debugPrint('🌐 [API] Headers: ${options.headers}');
          }

          handler.next(options);
        },
        onResponse: (response, handler) {
          if (kDebugMode) {
            debugPrint(
                '✅ [API] Response: ${response.statusCode} - ${response.requestOptions.path}');
          }
          handler.next(response);
        },
        onError: (error, handler) {
          if (kDebugMode) {
            debugPrint('❌ [API] Error: ${error.type} - ${error.message}');
            debugPrint(
                '❌ [API] Error URL: ${error.requestOptions.baseUrl}${error.requestOptions.path}');
            debugPrint('❌ [API] Error Response: ${error.response?.data}');
          }

          if (error.response?.statusCode == 401) {
            if (kDebugMode) {
              debugPrint(
                  '🔐 [API] Token expirado o inválido - limpiando sesión');
            }
            TokenManager.clearTokens();
            // Notificar que la sesión ha expirado
            AuthSessionService().notifySessionExpired();
          }
          handler.next(error);
        },
      ),
    );
  }

  /// Obtiene el company_id actual desde el storage
  Future<String?> _getCurrentCompanyId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('current_company_id');
    } catch (e) {
      return null;
    }
  }

  Dio get dio => _dio;

  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) {
    return _dio.get(path, queryParameters: queryParameters);
  }

  Future<Response> post(String path,
      {dynamic data, Map<String, dynamic>? queryParameters}) {
    return _dio.post(path, data: data, queryParameters: queryParameters);
  }

  Future<Response> put(String path,
      {dynamic data, Map<String, dynamic>? queryParameters}) {
    return _dio.put(path, data: data, queryParameters: queryParameters);
  }

  Future<Response> delete(String path,
      {Map<String, dynamic>? queryParameters}) {
    return _dio.delete(path, queryParameters: queryParameters);
  }

  Future<Response> patch(String path,
      {dynamic data, Map<String, dynamic>? queryParameters}) {
    return _dio.patch(path, data: data, queryParameters: queryParameters);
  }
}
