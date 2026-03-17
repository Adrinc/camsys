import 'package:dio/dio.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/token_manager.dart';
import '../models/ai_model_model.dart';

/// DataSource remoto para operaciones de modelos de IA
class AIModelRemoteDataSource {
  final Dio _dio;

  AIModelRemoteDataSource(this._dio);

  /// Obtiene la lista de modelos de IA
  Future<List<AIModelModel>> getAIModels() async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}${AppConfig.aiModelsEndpoint}',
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
      return data.map((json) => AIModelModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener modelos de IA: ${response.statusCode}');
  }

  /// Obtiene un modelo de IA por ID
  Future<AIModelModel> getAIModel(String modelId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}${AppConfig.aiModelsEndpoint}/$modelId',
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
      return AIModelModel.fromJson(data);
    }
    throw Exception('Error al obtener modelo de IA: ${response.statusCode}');
  }

  /// Crea un nuevo modelo de IA
  Future<AIModelModel> createAIModel(CreateAIModelRequest request) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}${AppConfig.aiModelsEndpoint}',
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
      return AIModelModel.fromJson(data);
    }
    throw Exception('Error al crear modelo de IA: ${response.statusCode}');
  }

  /// Actualiza un modelo de IA
  Future<AIModelModel> updateAIModel(
    String modelId,
    UpdateAIModelRequest request,
  ) async {
    final token = await TokenManager.getToken();
    final response = await _dio.put(
      '${AppConfig.baseUrl}${AppConfig.aiModelsEndpoint}/$modelId',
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
      return AIModelModel.fromJson(data);
    }
    throw Exception('Error al actualizar modelo de IA: ${response.statusCode}');
  }

  /// Elimina un modelo de IA
  Future<void> deleteAIModel(String modelId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.delete(
      '${AppConfig.baseUrl}${AppConfig.aiModelsEndpoint}/$modelId',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Error al eliminar modelo de IA: ${response.statusCode}');
    }
  }

  Future<AIModelModel> setDefaultAIModel(String modelId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.patch(
      '${AppConfig.baseUrl}${AppConfig.aiModelsEndpoint}/$modelId/set-default',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return AIModelModel.fromJson(response.data as Map<String, dynamic>);
    }
    throw Exception(
        'Error al marcar modelo por defecto: ${response.statusCode}');
  }

  Future<AIModelModel> toggleAIModelActive(
      String modelId, bool isActive) async {
    final token = await TokenManager.getToken();
    final response = await _dio.patch(
      '${AppConfig.baseUrl}${AppConfig.aiModelsEndpoint}/$modelId/active',
      data: {'is_active': isActive},
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return AIModelModel.fromJson(response.data as Map<String, dynamic>);
    }
    throw Exception(
        'Error al actualizar estado del modelo: ${response.statusCode}');
  }
}
