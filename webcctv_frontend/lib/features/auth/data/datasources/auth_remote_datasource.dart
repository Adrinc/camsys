import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/login_request_model.dart';
import '../models/auth_response_model.dart';
import '../models/user_model.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/token_manager.dart';

abstract class AuthRemoteDataSource {
  Future<AuthResponseModel> login(LoginRequestModel request);
  Future<void> logout();
  Future<UserModel> getProfile();
  Future<AuthResponseModel> refreshToken(String refreshToken);
  Future<void> updatePreferredLanguage(String language);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClient apiClient;

  AuthRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<AuthResponseModel> login(LoginRequestModel request) async {
    try {
      final requestData = request.toJson();

      if (kDebugMode) {
        debugPrint('🔐 [AUTH] Iniciando login...');
        debugPrint(
            '🔐 [AUTH] URL: ${AppConfig.baseUrl}${AppConfig.loginEndpoint}');
        debugPrint('🔐 [AUTH] Request data: $requestData');
      }

      final response = await apiClient.post(
        AppConfig.loginEndpoint,
        data: requestData,
      );

      if (kDebugMode) {
        debugPrint('✅ [AUTH] Response status: ${response.statusCode}');
        debugPrint('✅ [AUTH] Response data: ${response.data}');
      }

      return AuthResponseModel.fromJson(response.data);
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [AUTH] DioException: ${e.type}');
        debugPrint('❌ [AUTH] Message: ${e.message}');
        debugPrint('❌ [AUTH] Status code: ${e.response?.statusCode}');
        debugPrint('❌ [AUTH] Response data: ${e.response?.data}');
      }

      // Extraer mensaje de error del backend si está disponible
      String errorMessage = 'Error al iniciar sesión';
      if (e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map && data.containsKey('error')) {
          errorMessage = data['error'].toString();
        } else if (data is String) {
          errorMessage = data;
        }
      }

      if (e.response?.statusCode == 400) {
        throw Exception(errorMessage.isNotEmpty
            ? errorMessage
            : 'Solicitud inválida. Verifica los datos ingresados.');
      } else if (e.response?.statusCode == 401) {
        throw Exception(
            errorMessage.isNotEmpty ? errorMessage : 'Credenciales inválidas');
      } else if (e.response?.statusCode == 404) {
        throw Exception('Usuario no encontrado');
      } else if (e.type == DioExceptionType.connectionError) {
        throw Exception(
            'Error de conexión: Verifica que el servidor esté disponible');
      } else {
        throw Exception(errorMessage.isNotEmpty
            ? errorMessage
            : (e.message ?? 'Error al iniciar sesión'));
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ [AUTH] Error inesperado: $e');
        debugPrint('❌ [AUTH] Stack trace: $stackTrace');
      }
      rethrow;
    }
  }

  @override
  Future<void> logout() async {
    try {
      await apiClient.post(AppConfig.logoutEndpoint);
    } on DioException catch (e) {
      // Incluso si falla, consideramos el logout exitoso
      throw Exception(e.message ?? 'Error al cerrar sesión');
    }
  }

  @override
  Future<UserModel> getProfile() async {
    try {
      if (kDebugMode) {
        debugPrint('🔐 [AUTH] Obteniendo perfil...');
        debugPrint('🔐 [AUTH] Endpoint: ${AppConfig.profileEndpoint}');
        debugPrint(
            '🔐 [AUTH] URL completa: ${AppConfig.baseUrl}${AppConfig.profileEndpoint}');
      }

      final response = await apiClient.get(AppConfig.profileEndpoint);

      if (kDebugMode) {
        debugPrint('✅ [AUTH] Profile response status: ${response.statusCode}');
        debugPrint('✅ [AUTH] Profile response data: ${response.data}');
      }

      // El endpoint /auth/me devuelve { user: {...}, roles: [...], permissions: [...], companies: [...] }
      final responseData = response.data as Map<String, dynamic>;
      final userData = Map<String, dynamic>.from(
          responseData['user'] as Map<String, dynamic>? ??
              responseData['data'] as Map<String, dynamic>? ??
              responseData);

      // Incluir companies en userData para que UserModel las parsee
      if (responseData['companies'] != null) {
        userData['companies'] = responseData['companies'];
        if (kDebugMode) {
          debugPrint(
              '✅ [AUTH] Companies encontradas en respuesta: ${(responseData['companies'] as List).length}');
          for (var c in (responseData['companies'] as List)) {
            debugPrint('✅ [AUTH]   - ${c['name']}: logo_url=${c['logo_url']}');
          }
        }
      }

      // Asegurar que tenant_id se mapee a companyId
      if (userData['tenant_id'] != null && userData['company_id'] == null) {
        userData['company_id'] = userData['tenant_id'];
        userData['current_company_id'] = userData['tenant_id'];
      }

      if (kDebugMode) {
        debugPrint('✅ [AUTH] User data extraído con companies: $userData');
      }

      return UserModel.fromJson(userData);
    } on DioException catch (e) {
      // Solo mostrar errores detallados si hay un token (indica que debería funcionar)
      final hasToken = await TokenManager.getToken() != null;

      if (kDebugMode && hasToken) {
        debugPrint('❌ [AUTH] DioException al obtener perfil: ${e.type}');
        debugPrint('❌ [AUTH] Status code: ${e.response?.statusCode}');
      } else if (kDebugMode && e.type == DioExceptionType.connectionError) {
        debugPrint(
            '⚠️ [AUTH] Servidor no disponible. Verifica que el backend esté corriendo en ${AppConfig.serverUrl}');
      }

      if (e.response?.statusCode == 401) {
        throw Exception('No autorizado');
      } else if (e.type == DioExceptionType.connectionError) {
        throw Exception(
            'Error de conexión: Verifica que el servidor esté disponible');
      } else {
        throw Exception(e.message ?? 'Error al obtener perfil');
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ [AUTH] Error inesperado al obtener perfil: $e');
        debugPrint('❌ [AUTH] Stack trace: $stackTrace');
      }
      rethrow;
    }
  }

  @override
  Future<void> updatePreferredLanguage(String language) async {
    try {
      if (kDebugMode) {
        debugPrint('🌍 [AUTH] Actualizando idioma preferido: $language');
      }

      await apiClient.put(
        '/auth/profile/language',
        data: {'language': language},
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('No autorizado');
      } else {
        throw Exception(e.message ?? 'Error al actualizar idioma');
      }
    }
  }

  @override
  Future<AuthResponseModel> refreshToken(String refreshToken) async {
    try {
      final response = await apiClient.post(
        AppConfig.refreshTokenEndpoint,
        data: {'refresh_token': refreshToken},
      );
      return AuthResponseModel.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(e.message ?? 'Error al refrescar token');
    }
  }
}
