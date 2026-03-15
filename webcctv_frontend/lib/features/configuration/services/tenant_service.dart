import '../../tenants/data/datasources/tenant_remote_datasource.dart';
import '../../tenants/data/models/tenant_model.dart';
import '../../../../core/di/injection_container.dart';

/// Servicio para gestión de tenants
class TenantService {
  final TenantRemoteDataSource _dataSource;

  TenantService({TenantRemoteDataSource? dataSource})
      : _dataSource = dataSource ?? getIt<TenantRemoteDataSource>();

  /// Obtiene todos los tenants activos
  Future<List<TenantModel>> getActiveTenants() async {
    try {
      final tenants = await _dataSource.getTenants();
      return tenants.where((t) => t.isActive).toList();
    } catch (e) {
      rethrow;
    }
  }

  /// Obtiene todos los tenants (activos e inactivos)
  Future<List<TenantModel>> getAllTenants() async {
    return await _dataSource.getTenants();
  }

  /// Obtiene un tenant por ID
  Future<TenantModel> getTenant(String tenantId) async {
    return await _dataSource.getTenant(tenantId);
  }

  /// Sube un logo para el tenant
  Future<TenantModel> uploadLogo(
    String tenantId,
    List<int> bytes,
    String fileName, {
    String? description,
  }) async {
    return await _dataSource.uploadLogo(
      tenantId,
      bytes,
      fileName,
      description: description,
    );
  }
}
