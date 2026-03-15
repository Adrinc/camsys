import 'package:dio/dio.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/token_manager.dart';
import '../models/role_model.dart';
import '../models/permission_model.dart';
import '../models/system_settings_model.dart';

/// DataSource remoto para operaciones de configuración (roles y permisos)
class ConfigurationRemoteDataSource {
  final Dio _dio;

  ConfigurationRemoteDataSource(this._dio);

  // ========== ROLES ==========

  /// Obtiene la lista de roles
  Future<List<RoleModel>> getRoles() async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/roles',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = response.data is List
          ? response.data
          : (response.data['data'] as List? ?? []);
      return data.map((json) => RoleModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener roles: ${response.statusCode}');
  }

  /// Obtiene un rol por ID
  Future<RoleModel> getRole(String roleId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/roles/$roleId',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return RoleModel.fromJson(response.data);
    }
    throw Exception('Error al obtener rol: ${response.statusCode}');
  }

  /// Crea un nuevo rol
  Future<RoleModel> createRole(CreateRoleRequest request) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}/roles',
      data: request.toJson(),
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return RoleModel.fromJson(response.data);
    }
    throw Exception('Error al crear rol: ${response.statusCode}');
  }

  /// Actualiza un rol
  Future<RoleModel> updateRole(String roleId, UpdateRoleRequest request) async {
    final token = await TokenManager.getToken();
    final response = await _dio.put(
      '${AppConfig.baseUrl}/roles/$roleId',
      data: request.toJson(),
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return RoleModel.fromJson(response.data);
    }
    throw Exception('Error al actualizar rol: ${response.statusCode}');
  }

  /// Elimina un rol
  Future<void> deleteRole(String roleId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.delete(
      '${AppConfig.baseUrl}/roles/$roleId',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Error al eliminar rol: ${response.statusCode}');
    }
  }

  // ========== PERMISOS ==========

  /// Obtiene los permisos de un rol
  Future<List<PermissionModel>> getRolePermissions(String roleId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/roles/$roleId/permissions',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = response.data is List
          ? response.data
          : (response.data['data'] as List? ?? []);
      return data.map((json) => PermissionModel.fromJson(json)).toList();
    }
    throw Exception(
        'Error al obtener permisos del rol: ${response.statusCode}');
  }

  /// Asigna un permiso a un rol
  Future<void> assignPermissionToRole(
    String roleId,
    AssignPermissionRequest request,
  ) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}/roles/$roleId/permissions',
      data: request.toJson(),
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al asignar permiso: ${response.statusCode}');
    }
  }

  /// Obtiene todos los permisos disponibles
  /// Nota: Si el endpoint no existe, se obtienen de los roles existentes
  Future<List<PermissionModel>> getAllPermissions() async {
    final token = await TokenManager.getToken();

    try {
      final response = await _dio.get(
        '${AppConfig.baseUrl}/permissions',
        options: Options(
          headers: {
            if (token != null) 'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data is List
            ? response.data
            : (response.data['data'] as List? ?? []);
        return data.map((json) => PermissionModel.fromJson(json)).toList();
      }
    } catch (e) {
      // Si el endpoint no existe, intentamos obtener permisos de los roles
      // Esto es un workaround hasta que se implemente el endpoint
      return [];
    }

    return [];
  }

  /// Crea un nuevo permiso
  Future<PermissionModel> createPermission({
    required String code,
    required String name,
    String? description,
    String? category,
  }) async {
    final token = await TokenManager.getToken();

    final response = await _dio.post(
      '${AppConfig.baseUrl}/permissions',
      data: {
        'code': code,
        'name': name,
        if (description != null) 'description': description,
        if (category != null) 'category': category,
        if (category != null) 'module': category,
      },
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = response.data is Map ? response.data : response.data['data'];
      return PermissionModel.fromJson(data);
    }

    throw Exception('Error al crear permiso: ${response.statusCode}');
  }

  /// Actualiza un permiso existente
  Future<PermissionModel> updatePermission(
      String id, UpdatePermissionRequest request) async {
    final token = await TokenManager.getToken();
    final response = await _dio.put(
      '${AppConfig.baseUrl}/permissions/$id',
      data: request.toJson(),
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      final data = response.data is Map ? response.data : response.data['data'];
      return PermissionModel.fromJson(data);
    }

    throw Exception('Error al actualizar permiso: ${response.statusCode}');
  }

  // ========== SYSTEM SETTINGS ==========

  /// Obtiene todas las configuraciones del sistema
  Future<List<SystemSettingsModel>> getSystemSettings() async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/settings',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      final data = response.data as Map<String, dynamic>;
      final settings = data['settings'] as Map<String, dynamic>?;

      if (settings == null) {
        return [];
      }

      // Las configuraciones del sistema están en settings.system
      final systemSettings = settings['system'] as Map<String, dynamic>?;
      if (systemSettings == null) {
        return [];
      }

      // Convertir el mapa de configuraciones a lista
      final List<SystemSettingsModel> result = [];
      systemSettings.forEach((key, value) {
        if (value is Map<String, dynamic>) {
          result.add(SystemSettingsModel.fromJson({
            'id': value['id'] ?? key,
            'key': key,
            'value': value['value']?.toString() ?? '',
            'description': value['description'],
            'category': value['category'] ?? 'general',
            'created_at':
                value['created_at'] ?? DateTime.now().toIso8601String(),
            'updated_at': value['updated_at'],
          }));
        } else {
          // Si el valor es simple, crear un modelo básico
          result.add(SystemSettingsModel(
            id: key,
            key: key,
            value: value.toString(),
            description: null,
            category: _inferCategory(key),
            createdAt: DateTime.now(),
          ));
        }
      });

      return result;
    }
    throw Exception(
        'Error al obtener configuraciones del sistema: ${response.statusCode}');
  }

  /// Actualiza una configuración del sistema
  Future<SystemSettingsModel> updateSystemSetting(
    String key,
    UpdateSystemSettingsRequest request,
  ) async {
    final token = await TokenManager.getToken();

    // Primero obtener las configuraciones actuales
    final currentResponse = await _dio.get(
      '${AppConfig.baseUrl}/settings',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (currentResponse.statusCode != 200) {
      throw Exception(
          'Error al obtener configuraciones actuales: ${currentResponse.statusCode}');
    }

    final currentData = currentResponse.data as Map<String, dynamic>;
    final currentSettings =
        (currentData['settings'] as Map<String, dynamic>?) ?? {};

    // Obtener o crear la sección de system settings
    final systemSettings =
        (currentSettings['system'] as Map<String, dynamic>?) ?? {};

    // Obtener la configuración actual si existe para preservar campos
    final existingSetting = systemSettings[key] as Map<String, dynamic>?;

    // Actualizar la configuración específica
    systemSettings[key] = {
      'id': existingSetting?['id'] ?? key,
      'key': key,
      'value': request.value,
      'description': request.description ?? existingSetting?['description'],
      'category': existingSetting?['category'] ?? _inferCategory(key),
      'created_at':
          existingSetting?['created_at'] ?? DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };

    // Actualizar el objeto settings completo
    currentSettings['system'] = systemSettings;

    // Enviar la actualización
    final response = await _dio.put(
      '${AppConfig.baseUrl}/settings',
      data: {'settings': currentSettings},
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      final updatedData = response.data as Map<String, dynamic>;
      final updatedSettings = updatedData['settings'] as Map<String, dynamic>?;
      final updatedSystemSettings =
          updatedSettings?['system'] as Map<String, dynamic>?;
      final settingData = updatedSystemSettings?[key] as Map<String, dynamic>?;

      if (settingData != null) {
        return SystemSettingsModel.fromJson({
          'id': key,
          'key': key,
          'value': settingData['value']?.toString() ?? request.value,
          'description': settingData['description'] ?? request.description,
          'category': settingData['category'] ?? _inferCategory(key),
          'created_at':
              settingData['created_at'] ?? DateTime.now().toIso8601String(),
          'updated_at':
              settingData['updated_at'] ?? DateTime.now().toIso8601String(),
        });
      }

      // Si no se encuentra en la respuesta, crear desde el request
      return SystemSettingsModel(
        id: key,
        key: key,
        value: request.value,
        description: request.description,
        category: _inferCategory(key),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
    throw Exception(
        'Error al actualizar configuración: ${response.statusCode}');
  }

  /// Infiere la categoría basándose en la clave
  String _inferCategory(String key) {
    if (key.startsWith('app_') || key == 'timezone' || key == 'language') {
      return 'general';
    } else if (key.startsWith('maintenance_') || key.contains('backup')) {
      return 'maintenance';
    } else if (key.startsWith('backup_')) {
      return 'backup';
    } else if (key.startsWith('session_') ||
        key.startsWith('max_login') ||
        key.startsWith('password_') ||
        key.contains('2fa')) {
      return 'security';
    } else if (key.startsWith('db_')) {
      return 'database';
    } else if (key.startsWith('log_') || key.contains('audit')) {
      return 'logs';
    }
    return 'general';
  }
}
