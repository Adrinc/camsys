import 'package:dio/dio.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/token_manager.dart';
import '../models/storage_provider_model.dart';

/// DataSource remoto para operaciones de storage providers
class StorageRemoteDataSource {
  final Dio _dio;

  StorageRemoteDataSource(this._dio);

  /// Obtiene la lista de storage providers
  Future<List<StorageProviderModel>> getStorageProviders() async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}${AppConfig.storageProvidersEndpoint}',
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
      return data.map((json) => StorageProviderModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener storage providers: ${response.statusCode}');
  }

  /// Obtiene un storage provider por ID
  Future<StorageProviderModel> getStorageProvider(String providerId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}${AppConfig.storageProvidersEndpoint}/$providerId',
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
      return StorageProviderModel.fromJson(data);
    }
    throw Exception('Error al obtener storage provider: ${response.statusCode}');
  }

  /// Crea un nuevo storage provider
  Future<StorageProviderModel> createStorageProvider(
    CreateStorageProviderRequest request,
  ) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}${AppConfig.storageProvidersEndpoint}',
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
      return StorageProviderModel.fromJson(data);
    }
    throw Exception('Error al crear storage provider: ${response.statusCode}');
  }

  /// Actualiza un storage provider
  Future<StorageProviderModel> updateStorageProvider(
    String providerId,
    CreateStorageProviderRequest request,
  ) async {
    final token = await TokenManager.getToken();
    final response = await _dio.put(
      '${AppConfig.baseUrl}${AppConfig.storageProvidersEndpoint}/$providerId',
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
      return StorageProviderModel.fromJson(data);
    }
    throw Exception('Error al actualizar storage provider: ${response.statusCode}');
  }

  /// Elimina un storage provider
  Future<void> deleteStorageProvider(String providerId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.delete(
      '${AppConfig.baseUrl}${AppConfig.storageProvidersEndpoint}/$providerId',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Error al eliminar storage provider: ${response.statusCode}');
    }
  }

  /// Obtiene las configuraciones de un storage provider
  Future<List<StorageConfigurationModel>> getStorageConfigurations(
    String providerId,
  ) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}${AppConfig.storageProvidersEndpoint}/$providerId/configurations',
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
      return data.map((json) => StorageConfigurationModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener configuraciones: ${response.statusCode}');
  }

  /// Crea una configuración de storage
  Future<StorageConfigurationModel> createStorageConfiguration(
    CreateStorageConfigurationRequest request,
  ) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}${AppConfig.storageConfigurationsEndpoint}',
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
      return StorageConfigurationModel.fromJson(data);
    }
    throw Exception('Error al crear configuración: ${response.statusCode}');
  }

  /// Prueba la conexión de un storage provider
  Future<bool> testConnection(String providerId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}${AppConfig.storageProvidersEndpoint}/$providerId/test-connection',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return response.data['connected'] as bool? ?? false;
    }
    throw Exception('Error al probar conexión: ${response.statusCode}');
  }

  /// Activa o desactiva un storage provider
  Future<StorageProviderModel> toggleActive(String providerId, bool isActive) async {
    final token = await TokenManager.getToken();
    final endpoint = isActive
        ? '${AppConfig.baseUrl}${AppConfig.storageProvidersEndpoint}/$providerId/activate'
        : '${AppConfig.baseUrl}${AppConfig.storageProvidersEndpoint}/$providerId/deactivate';
    
    final response = await _dio.patch(
      endpoint,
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
      return StorageProviderModel.fromJson(data);
    }
    throw Exception('Error al cambiar estado: ${response.statusCode}');
  }

  /// Marca un storage provider como predeterminado
  Future<StorageProviderModel> setDefault(String providerId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.patch(
      '${AppConfig.baseUrl}${AppConfig.storageProvidersEndpoint}/$providerId/set-default',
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
      return StorageProviderModel.fromJson(data);
    }
    throw Exception('Error al establecer como predeterminado: ${response.statusCode}');
  }

  /// Actualiza una configuración de storage
  Future<StorageConfigurationModel> updateStorageConfiguration(
    String configId,
    CreateStorageConfigurationRequest request,
  ) async {
    final token = await TokenManager.getToken();
    final response = await _dio.put(
      '${AppConfig.baseUrl}${AppConfig.storageConfigurationsEndpoint}/$configId',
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
      return StorageConfigurationModel.fromJson(data);
    }
    throw Exception('Error al actualizar configuración: ${response.statusCode}');
  }

  /// Elimina una configuración de storage
  Future<void> deleteStorageConfiguration(String configId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.delete(
      '${AppConfig.baseUrl}${AppConfig.storageConfigurationsEndpoint}/$configId',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Error al eliminar configuración: ${response.statusCode}');
    }
  }
}
