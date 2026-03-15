import 'package:flutter/foundation.dart';
import '../../core/network/api_client.dart';
import 'data/models/dashboard_models.dart';

/// Servicio para obtener datos del dashboard
class DashboardService {
  final ApiClient _apiClient;

  DashboardService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  /// Helper para agregar tenant_id a los query params
  Map<String, dynamic> _buildParams(
      {String? tenantId, Map<String, dynamic>? extra}) {
    final params = <String, dynamic>{};
    if (tenantId != null && tenantId.isNotEmpty) {
      params['tenant_id'] = tenantId;
    }
    if (extra != null) {
      params.addAll(extra);
    }
    return params.isEmpty ? {} : params;
  }

  /// Obtiene el resumen ejecutivo del dashboard
  Future<DashboardSummary> getDashboardSummary({String? tenantId}) async {
    try {
      final response = await _apiClient.get(
        '/dashboard/summary',
        queryParameters: _buildParams(tenantId: tenantId),
      );
      return DashboardSummary.fromJson(response.data);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [DashboardService] Error getting summary: $e');
      }
      rethrow;
    }
  }

  /// Obtiene estadísticas detalladas de tickets
  Future<TicketStats> getTicketStats({String? tenantId}) async {
    try {
      final response = await _apiClient.get(
        '/dashboard/tickets/stats',
        queryParameters: _buildParams(tenantId: tenantId),
      );
      return TicketStats.fromJson(response.data);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [DashboardService] Error getting ticket stats: $e');
      }
      rethrow;
    }
  }

  /// Obtiene tendencia de tickets de los últimos N días
  Future<List<TicketTrend>> getTicketsTrend(
      {int days = 30, String? tenantId}) async {
    try {
      final response = await _apiClient.get(
        '/dashboard/tickets/trend',
        queryParameters:
            _buildParams(tenantId: tenantId, extra: {'days': days}),
      );
      final List<dynamic> data = response.data;
      return data.map((json) => TicketTrend.fromJson(json)).toList();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [DashboardService] Error getting ticket trend: $e');
      }
      rethrow;
    }
  }

  /// Obtiene estadísticas de clientes
  Future<ClientStats> getClientStats({String? tenantId}) async {
    try {
      final response = await _apiClient.get(
        '/dashboard/clients/stats',
        queryParameters: _buildParams(tenantId: tenantId),
      );
      return ClientStats.fromJson(response.data);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [DashboardService] Error getting client stats: $e');
      }
      rethrow;
    }
  }

  /// Obtiene estadísticas de pólizas
  Future<PolicyStats> getPolicyStats({String? tenantId}) async {
    try {
      final response = await _apiClient.get(
        '/dashboard/policies/stats',
        queryParameters: _buildParams(tenantId: tenantId),
      );
      return PolicyStats.fromJson(response.data);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [DashboardService] Error getting policy stats: $e');
      }
      rethrow;
    }
  }

  /// Obtiene estadísticas de facturación
  Future<InvoiceStats> getInvoiceStats({String? tenantId}) async {
    try {
      final response = await _apiClient.get(
        '/dashboard/invoices/stats',
        queryParameters: _buildParams(tenantId: tenantId),
      );
      return InvoiceStats.fromJson(response.data);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [DashboardService] Error getting invoice stats: $e');
      }
      rethrow;
    }
  }

  /// Obtiene estadísticas de usuarios
  Future<UserStats> getUserStats({String? tenantId}) async {
    try {
      final response = await _apiClient.get(
        '/dashboard/users/stats',
        queryParameters: _buildParams(tenantId: tenantId),
      );
      return UserStats.fromJson(response.data);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [DashboardService] Error getting user stats: $e');
      }
      rethrow;
    }
  }

  /// Obtiene usuarios por rol
  Future<List<UsersByRole>> getUsersByRole({String? tenantId}) async {
    try {
      final response = await _apiClient.get(
        '/dashboard/users/by-role',
        queryParameters: _buildParams(tenantId: tenantId),
      );
      final List<dynamic> data = response.data;
      return data.map((json) => UsersByRole.fromJson(json)).toList();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [DashboardService] Error getting users by role: $e');
      }
      rethrow;
    }
  }

  /// Obtiene estadísticas de inventario
  Future<InventoryStats> getInventoryStats({String? tenantId}) async {
    try {
      final response = await _apiClient.get(
        '/dashboard/inventory/stats',
        queryParameters: _buildParams(tenantId: tenantId),
      );
      return InventoryStats.fromJson(response.data);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [DashboardService] Error getting inventory stats: $e');
      }
      rethrow;
    }
  }

  /// Obtiene carga de trabajo de técnicos
  Future<List<TechnicianWorkload>> getTechniciansWorkload(
      {String? tenantId}) async {
    try {
      final response = await _apiClient.get(
        '/dashboard/technicians/workload',
        queryParameters: _buildParams(tenantId: tenantId),
      );
      final List<dynamic> data = response.data;
      return data.map((json) => TechnicianWorkload.fromJson(json)).toList();
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
            '❌ [DashboardService] Error getting technicians workload: $e');
      }
      rethrow;
    }
  }
}
