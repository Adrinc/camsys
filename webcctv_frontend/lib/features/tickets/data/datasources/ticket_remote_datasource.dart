import 'package:dio/dio.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/token_manager.dart';
import '../models/models.dart';

/// DataSource remoto para operaciones de tickets
class TicketRemoteDataSource {
  final Dio _dio;

  TicketRemoteDataSource(this._dio);

  // ========== TICKETS ==========

  /// Obtiene la lista de tickets con filtros opcionales
  Future<List<TicketModel>> getTickets({
    int limit = 20,
    int offset = 0,
    String? status,
    String? type,
    String? priority,
    String? slaStatus,
    String? coverageStatus,
  }) async {
    final token = await TokenManager.getToken();

    final queryParams = <String, dynamic>{
      'limit': limit,
      'offset': offset,
    };
    if (status != null) queryParams['status'] = status;
    if (type != null) queryParams['type'] = type;
    if (priority != null) queryParams['priority'] = priority;
    if (slaStatus != null) queryParams['sla_status'] = slaStatus;
    if (coverageStatus != null) queryParams['coverage_status'] = coverageStatus;

    final response = await _dio.get(
      '${AppConfig.baseUrl}/tickets',
      queryParameters: queryParams,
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
      return data.map((json) => TicketModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener tickets: ${response.statusCode}');
  }

  /// Obtiene un ticket por ID con detalles completos
  Future<TicketDetailModel> getTicket(String id) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/tickets/$id',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return TicketDetailModel.fromJson(response.data);
    }
    throw Exception('Error al obtener ticket: ${response.statusCode}');
  }

  /// Crea un nuevo ticket
  Future<TicketModel> createTicket({
    required String clientId,
    required String siteId,
    String? policyId,
    String? equipmentId,
    required String type,
    required String priority,
    required String title,
    String? description,
  }) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}/tickets',
      data: {
        'client_id': clientId,
        'site_id': siteId,
        if (policyId != null) 'policy_id': policyId,
        if (equipmentId != null) 'equipment_id': equipmentId,
        'type': type,
        'priority': priority,
        'title': title,
        if (description != null) 'description': description,
      },
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 201) {
      return TicketModel.fromJson(response.data);
    }
    throw Exception('Error al crear ticket: ${response.statusCode}');
  }

  /// Actualiza un ticket
  Future<TicketModel> updateTicket(String id, Map<String, dynamic> data) async {
    final token = await TokenManager.getToken();
    final response = await _dio.put(
      '${AppConfig.baseUrl}/tickets/$id',
      data: data,
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return TicketModel.fromJson(response.data);
    }
    throw Exception('Error al actualizar ticket: ${response.statusCode}');
  }

  /// Elimina un ticket
  Future<void> deleteTicket(String id) async {
    final token = await TokenManager.getToken();
    final response = await _dio.delete(
      '${AppConfig.baseUrl}/tickets/$id',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 200) {
      throw Exception('Error al eliminar ticket: ${response.statusCode}');
    }
  }

  // ========== WORKFLOW ==========

  /// Cambia el estado de un ticket
  Future<void> changeTicketStatus(String id, String status,
      {String? reason}) async {
    final token = await TokenManager.getToken();
    final response = await _dio.patch(
      '${AppConfig.baseUrl}/tickets/$id/status',
      data: {
        'status': status,
        if (reason != null) 'reason': reason,
      },
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 200) {
      throw Exception('Error al cambiar estado: ${response.statusCode}');
    }
  }

  /// Asigna un técnico a un ticket
  Future<void> assignTicket(String id, String technicianId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.patch(
      '${AppConfig.baseUrl}/tickets/$id/assign',
      data: {
        'technician_id': technicianId,
      },
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode != 200) {
      throw Exception('Error al asignar ticket: ${response.statusCode}');
    }
  }

  // ========== TIMELINE ==========

  /// Obtiene el timeline de un ticket
  Future<List<TicketTimelineModel>> getTicketTimeline(String ticketId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/tickets/$ticketId/timeline',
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
      return data.map((json) => TicketTimelineModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener timeline: ${response.statusCode}');
  }

  // ========== COMMENTS ==========

  /// Obtiene los comentarios de un ticket
  Future<List<TicketCommentModel>> getTicketComments(String ticketId) async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/tickets/$ticketId/comments',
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
      return data.map((json) => TicketCommentModel.fromJson(json)).toList();
    }
    throw Exception('Error al obtener comentarios: ${response.statusCode}');
  }

  /// Agrega un comentario a un ticket
  Future<TicketCommentModel> addTicketComment(
    String ticketId, {
    required String comment,
    bool isInternal = false,
  }) async {
    final token = await TokenManager.getToken();
    final response = await _dio.post(
      '${AppConfig.baseUrl}/tickets/$ticketId/comments',
      data: {
        'comment': comment,
        'is_internal': isInternal,
      },
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 201) {
      return TicketCommentModel.fromJson(response.data);
    }
    throw Exception('Error al agregar comentario: ${response.statusCode}');
  }

  // ========== STATS ==========

  /// Obtiene estadísticas de tickets
  Future<TicketStatsModel> getTicketStats() async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/tickets/stats',
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 200) {
      return TicketStatsModel.fromJson(response.data);
    }
    throw Exception('Error al obtener estadísticas: ${response.statusCode}');
  }

  /// Obtiene la carga de trabajo de los técnicos
  Future<List<TechnicianWorkloadModel>> getTechniciansWorkload() async {
    final token = await TokenManager.getToken();
    final response = await _dio.get(
      '${AppConfig.baseUrl}/tickets/technicians/workload',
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
      return data
          .map((json) => TechnicianWorkloadModel.fromJson(json))
          .toList();
    }
    throw Exception(
        'Error al obtener carga de trabajo: ${response.statusCode}');
  }
}
