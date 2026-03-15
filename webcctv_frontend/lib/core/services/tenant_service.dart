import '../config/app_config.dart';
import '../models/company.dart';
import '../network/api_client.dart';

/// Servicio para gestionar operaciones relacionadas con tenants
class TenantService {
  final ApiClient _apiClient = ApiClient.instance;

  /// Obtiene todas las compañías del usuario autenticado
  Future<List<Company>> getUserCompanies() async {
    try {
      final response = await _apiClient.get(AppConfig.companiesEndpoint);
      
      if (response.statusCode == 200) {
        List<dynamic> companiesJson;
        if (response.data is List) {
          companiesJson = response.data as List<dynamic>;
        } else if (response.data is Map && response.data['data'] != null) {
          companiesJson = response.data['data'] as List<dynamic>;
        } else {
          companiesJson = [];
        }
        
        return companiesJson
            .map((json) => Company.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('Error al obtener compañías: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error al obtener compañías: $e');
    }
  }

  /// Cambia la compañía actual del usuario
  Future<bool> switchCompany(String companyId) async {
    try {
      final response = await _apiClient.post(
        AppConfig.switchCompanyEndpoint,
        data: {'company_id': companyId},
      );
      
      if (response.statusCode == 200) {
        // El backend puede devolver un nuevo token con el company_id actualizado
        if (response.data['token'] != null) {
          // Actualizar token si es necesario
          // Esto se manejaría en el AuthService
        }
        return true;
      } else {
        return false;
      }
    } catch (e) {
      return false;
    }
  }

  /// Obtiene los detalles de una compañía específica
  Future<Company> getCompanyDetails(String companyId) async {
    try {
      final response = await _apiClient.get('${AppConfig.companiesEndpoint}/$companyId');
      
      if (response.statusCode == 200) {
        final data = response.data is Map && response.data['data'] != null
            ? response.data['data']
            : response.data;
        return Company.fromJson(data as Map<String, dynamic>);
      } else {
        throw Exception('Error al obtener detalles de compañía: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error al obtener detalles de compañía: $e');
    }
  }
}
