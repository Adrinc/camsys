import 'package:dio/dio.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/token_manager.dart';
import '../data/models/system_user_model.dart';

/// Servicio para gestión de roles
class RoleService {
  final Dio _dio;

  RoleService() : _dio = Dio() {
    _dio.options.baseUrl = AppConfig.baseUrl;
  }

  /// Helper para obtener opciones con token
  Future<Options> _getAuthOptions() async {
    final token = await TokenManager.getToken();
    return Options(
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
  }

  /// Obtiene todos los roles del tenant
  Future<List<SystemUserRole>> getRoles() async {
    try {
      final options = await _getAuthOptions();
      final response = await _dio.get('/roles', options: options);
      final List<dynamic> data = response.data;
      return data
          .map((json) => SystemUserRole.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener roles: $e');
    }
  }

  /// Crea un nuevo rol
  Future<SystemUserRole> createRole({
    required String name,
    String? description,
  }) async {
    try {
      final options = await _getAuthOptions();
      final response = await _dio.post(
        '/roles',
        data: {
          'name': name,
          if (description != null) 'description': description,
        },
        options: options,
      );
      return SystemUserRole.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Error al crear rol: $e');
    }
  }

  /// Obtiene un rol por ID
  Future<SystemUserRole> getRole(String roleId) async {
    try {
      final options = await _getAuthOptions();
      final response = await _dio.get('/roles/$roleId', options: options);
      return SystemUserRole.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Error al obtener rol: $e');
    }
  }
}
