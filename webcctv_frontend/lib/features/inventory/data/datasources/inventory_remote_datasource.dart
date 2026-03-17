import 'package:dio/dio.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/token_manager.dart';
import '../../../tenants/data/models/tenant_model.dart';
import '../models/models.dart';

/// DataSource remoto para operaciones de inventario CCTV
class InventoryRemoteDataSource {
  final Dio _dio;

  InventoryRemoteDataSource(this._dio);

  // ========== TENANTS ==========

  /// Obtiene la lista de tenants (para super admin)
  Future<List<TenantModel>> getTenants() async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/tenants',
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
      return data.map((json) => TenantModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener tenants: ${response.statusCode}');
  }

  // ========== NVR SERVERS ==========

  /// Obtiene la lista de servidores NVR
  Future<List<NvrServerModel>> getNvrServers({String? tenantId}) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/nvrs',
      queryParameters: {
        if (tenantId != null) 'tenant_id': tenantId,
      },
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
      return data.map((json) => NvrServerModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener servidores NVR: ${response.statusCode}');
  }

  /// Obtiene un servidor NVR por ID
  Future<NvrServerModel> getNvrServer(String id) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/nvrs/$id',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return NvrServerModel.fromJson(response.data);
    }
    throw Exception('Error al obtener servidor NVR: ${response.statusCode}');
  }

  /// Crea un nuevo servidor NVR
  Future<NvrServerModel> createNvrServer(Map<String, dynamic> data) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}/inventory/nvrs',
      data: data,
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 201) {
      return NvrServerModel.fromJson(response.data);
    }
    throw Exception('Error al crear servidor NVR: ${response.statusCode}');
  }

  /// Actualiza un servidor NVR
  Future<NvrServerModel> updateNvrServer(
      String id, Map<String, dynamic> data) async {
    final token = await TokenManager.getToken();
    final response = await _dio.put(
      '${AppConfig.baseUrl}/inventory/nvrs/$id',
      data: data,
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return NvrServerModel.fromJson(response.data);
    }
    throw Exception('Error al actualizar servidor NVR: ${response.statusCode}');
  }

  /// Elimina un servidor NVR
  Future<void> deleteNvrServer(String id) async {
    final token = await TokenManager.getToken();
    final response = await _dio.delete(
      '${AppConfig.baseUrl}/inventory/nvrs/$id',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 204) {
      throw Exception('Error al eliminar servidor NVR: ${response.statusCode}');
    }
  }

  /// Obtiene estadísticas de servidores NVR
  Future<NvrServerStatsModel> getNvrServerStats({String? tenantId}) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/nvrs/stats',
      queryParameters: {
        if (tenantId != null) 'tenant_id': tenantId,
      },
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return NvrServerStatsModel.fromJson(response.data);
    }
    throw Exception('Error al obtener estadísticas: ${response.statusCode}');
  }

  /// Obtiene las licencias de un servidor NVR
  Future<List<NvrLicenseModel>> getNvrLicenses(String nvrId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/nvrs/$nvrId/licenses',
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
      return data.map((json) => NvrLicenseModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener licencias: ${response.statusCode}');
  }

  /// Obtiene las cámaras de un servidor NVR
  Future<List<CameraModel>> getNvrCameras(String nvrId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/nvrs/$nvrId/cameras',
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
      return data.map((json) => CameraModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener cámaras: ${response.statusCode}');
  }

  // ========== CAMERAS ==========

  /// Obtiene la lista de cámaras
  Future<List<CameraModel>> getCameras(
      {int limit = 50, int offset = 0, String? tenantId}) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/cameras',
      queryParameters: {
        'limit': limit,
        'offset': offset,
        if (tenantId != null) 'tenant_id': tenantId,
      },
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
      return data.map((json) => CameraModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener cámaras: ${response.statusCode}');
  }

  /// Obtiene una cámara por ID
  Future<CameraModel> getCamera(String id) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/cameras/$id',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return CameraModel.fromJson(response.data);
    }
    throw Exception('Error al obtener cámara: ${response.statusCode}');
  }

  /// Crea una nueva cámara
  Future<CameraModel> createCamera(Map<String, dynamic> data) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}/inventory/cameras',
      data: data,
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 201) {
      return CameraModel.fromJson(response.data);
    }
    throw Exception('Error al crear cámara: ${response.statusCode}');
  }

  /// Elimina una cámara
  Future<void> deleteCamera(String id) async {
    final token = await TokenManager.getToken();
    final response = await _dio.delete(
      '${AppConfig.baseUrl}/inventory/cameras/$id',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 204) {
      throw Exception('Error al eliminar cámara: ${response.statusCode}');
    }
  }

  /// Obtiene estadísticas de cámaras
  Future<CameraStatsModel> getCameraStats({String? tenantId}) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/cameras/stats',
      queryParameters: {
        if (tenantId != null) 'tenant_id': tenantId,
      },
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return CameraStatsModel.fromJson(response.data);
    }
    throw Exception('Error al obtener estadísticas: ${response.statusCode}');
  }

  /// Busca cámaras
  Future<List<CameraModel>> searchCameras(String query,
      {int limit = 50, int offset = 0}) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/cameras/search',
      queryParameters: {
        'q': query,
        'limit': limit,
        'offset': offset,
      },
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
      return data.map((json) => CameraModel.fromJson(json)).toList();
    }
    throw Exception('Error al buscar cámaras: ${response.statusCode}');
  }

  // ========== EXECUTIVE SUMMARY ==========

  /// Obtiene el resumen ejecutivo de inventario
  Future<Map<String, dynamic>> getExecutiveSummary({String? tenantId}) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/summary',
      queryParameters: {
        if (tenantId != null) 'tenant_id': tenantId,
      },
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return response.data;
    }
    throw Exception('Error al obtener resumen: ${response.statusCode}');
  }

  // ========== IMPORT ==========

  /// Obtiene la lista de lotes de importación
  Future<List<ImportBatchModel>> getImportBatches(
      {int limit = 20, int offset = 0}) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/import/batches',
      queryParameters: {
        'limit': limit,
        'offset': offset,
      },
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
      return data.map((json) => ImportBatchModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener lotes: ${response.statusCode}');
  }

  /// Obtiene un lote de importación por ID
  Future<Map<String, dynamic>> getImportBatch(String id) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/import/batches/$id',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return response.data;
    }
    throw Exception('Error al obtener lote: ${response.statusCode}');
  }

  /// Crea un nuevo lote de importación
  Future<ImportBatchModel> createImportBatch({
    required String batchName,
    required String sourceType,
    String? sourceFilename,
    required String targetTable,
    required Map<String, String> columnMapping,
    required List<Map<String, dynamic>> data,
  }) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}/inventory/import/batches',
      data: {
        'batch_name': batchName,
        'source_type': sourceType,
        'source_filename': sourceFilename,
        'target_table': targetTable,
        'column_mapping': columnMapping,
        'data': data,
      },
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 201) {
      return ImportBatchModel.fromJson(response.data);
    }
    throw Exception('Error al crear lote: ${response.statusCode}');
  }

  /// Procesa un lote de importación
  Future<void> processImportBatch(String id) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}/inventory/import/batches/$id/process',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 202) {
      throw Exception('Error al procesar lote: ${response.statusCode}');
    }
  }

  /// Cancela un lote de importación
  Future<void> cancelImportBatch(String id) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}/inventory/import/batches/$id/cancel',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 200) {
      throw Exception('Error al cancelar lote: ${response.statusCode}');
    }
  }

  /// Elimina un lote de importación
  Future<void> deleteImportBatch(String id) async {
    final token = await TokenManager.getToken();
    final response = await _dio.delete(
      '${AppConfig.baseUrl}/inventory/import/batches/$id',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 204) {
      throw Exception('Error al eliminar lote: ${response.statusCode}');
    }
  }

  /// Valida datos de importación
  Future<ImportValidationResult> validateImportData({
    required String targetTable,
    required Map<String, String> columnMapping,
    required List<Map<String, dynamic>> sampleData,
  }) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}/inventory/import/validate',
      data: {
        'target_table': targetTable,
        'column_mapping': columnMapping,
        'sample_data': sampleData,
      },
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return ImportValidationResult.fromJson(response.data);
    }
    throw Exception('Error al validar datos: ${response.statusCode}');
  }

  /// Analiza una fuente de importación con asistente heurístico
  Future<Map<String, dynamic>> analyzeImportAssistant({
    String? sourceFilename,
    String? sourceType,
    List<String>? sheetNames,
    List<String>? headers,
    List<Map<String, dynamic>>? sampleData,
  }) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}/inventory/import/assistant/analyze',
      data: {
        'source_filename': sourceFilename,
        'source_type': sourceType,
        'sheet_names': sheetNames ?? [],
        'headers': headers ?? [],
        'sample_data': sampleData ?? [],
      },
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(response.data as Map);
    }
    throw Exception('Error al analizar importacion: ${response.statusCode}');
  }

  /// Obtiene estadísticas de importación
  Future<ImportStatsModel> getImportStats() async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/import/stats',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return ImportStatsModel.fromJson(response.data);
    }
    throw Exception('Error al obtener estadísticas: ${response.statusCode}');
  }

  /// Obtiene los items de un lote de importación
  Future<List<ImportBatchItemModel>> getImportBatchItems(
    String batchId, {
    String? status,
    int limit = 50,
    int offset = 0,
  }) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/import/batches/$batchId/items',
      queryParameters: {
        if (status != null) 'status': status,
        'limit': limit,
        'offset': offset,
      },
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
      return data.map((json) => ImportBatchItemModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener items: ${response.statusCode}');
  }

  /// Obtiene los errores de un lote de importación
  Future<List<ImportBatchItemModel>> getImportBatchErrors(
      String batchId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/inventory/import/batches/$batchId/errors',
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
      return data.map((json) => ImportBatchItemModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener errores: ${response.statusCode}');
  }
}
