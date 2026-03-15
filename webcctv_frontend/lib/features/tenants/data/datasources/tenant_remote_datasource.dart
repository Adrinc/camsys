import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/token_manager.dart';
import '../models/tenant_model.dart';

/// DataSource remoto para operaciones de tenants
class TenantRemoteDataSource {
  final Dio _dio;

  TenantRemoteDataSource(this._dio);

  /// Obtiene la lista de tenants
  Future<List<TenantModel>> getTenants() async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}${AppConfig.tenantsEndpoint}',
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

      if (kDebugMode) {
        for (final t in data) {
          debugPrint(
              '🏢 [TENANTS LIST] ${t['name']}: logo_url = ${t['logo_url']}');
        }
      }

      return data.map((json) => TenantModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener tenants: ${response.statusCode}');
  }

  /// Obtiene un tenant por ID
  Future<TenantModel> getTenant(String tenantId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}${AppConfig.tenantsEndpoint}/$tenantId',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      final data = response.data is Map && response.data['data'] != null
          ? response.data['data']
          : response.data;

      if (kDebugMode) {
        debugPrint('🏢 [TENANT DS] Respuesta raw del backend:');
        debugPrint('🏢 [TENANT DS] logo_url: ${data['logo_url']}');
        debugPrint('🏢 [TENANT DS] primary_color: ${data['primary_color']}');
        debugPrint('🏢 [TENANT DS] Data keys: ${(data as Map).keys.toList()}');
      }

      return TenantModel.fromJson(data);
    }
    throw Exception('Error al obtener tenant: ${response.statusCode}');
  }

  /// Crea un nuevo tenant
  Future<TenantModel> createTenant(CreateTenantRequest request) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}${AppConfig.tenantsEndpoint}',
      data: request.toJson(),
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      final data = response.data is Map && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return TenantModel.fromJson(data);
    }
    throw Exception('Error al crear tenant: ${response.statusCode}');
  }

  /// Actualiza un tenant
  Future<TenantModel> updateTenant(
      String tenantId, UpdateTenantRequest request) async {
    final token = await TokenManager.getToken();
    final response = await _dio.put(
      '${AppConfig.baseUrl}${AppConfig.tenantsEndpoint}/$tenantId',
      data: request.toJson(),
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      final data = response.data is Map && response.data['data'] != null
          ? response.data['data']
          : response.data;
      return TenantModel.fromJson(data);
    }
    throw Exception('Error al actualizar tenant: ${response.statusCode}');
  }

  /// Elimina un tenant (soft delete - desactiva)
  Future<void> deleteTenant(String tenantId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.delete(
      '${AppConfig.baseUrl}${AppConfig.tenantsEndpoint}/$tenantId',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Error al eliminar tenant: ${response.statusCode}');
    }
  }

  /// Sube un logo para el tenant
  Future<TenantModel> uploadLogo(
    String tenantId,
    List<int> bytes,
    String fileName, {
    String? description,
  }) async {
    final token = await TokenManager.getToken();

    // Crear FormData para multipart upload
    final formData = FormData.fromMap({
      'logo': MultipartFile.fromBytes(bytes, filename: fileName),
      if (description != null) 'description': description,
    });

    final response = await _dio.post(
      '${AppConfig.baseUrl}${AppConfig.tenantsEndpoint}/$tenantId/logo',
      data: formData,
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
          'Content-Type': 'multipart/form-data',
        },
      ),
    );

    if (response.statusCode == 200) {
      final data = response.data is Map && response.data['data'] != null
          ? response.data['data']
          : response.data;

      if (kDebugMode) {
        debugPrint('🖼️ [UPLOAD LOGO] Respuesta del backend:');
        debugPrint('🖼️ [UPLOAD LOGO] logo_url: ${data['logo_url']}');
        debugPrint(
            '🖼️ [UPLOAD LOGO] Data keys: ${(data as Map).keys.toList()}');
      }

      return TenantModel.fromJson(data);
    }
    throw Exception('Error al subir logo: ${response.statusCode}');
  }
}
