import 'package:flutter/foundation.dart';
import '../../data/datasources/tenant_remote_datasource.dart';
import '../../data/models/tenant_model.dart';

/// Provider para gestionar el CRUD de tenants (empresas)
class TenantsManagementProvider extends ChangeNotifier {
  final TenantRemoteDataSource _dataSource;

  List<TenantModel> _tenants = [];
  bool _isLoading = false;
  String? _error;

  TenantsManagementProvider(this._dataSource);

  List<TenantModel> get tenants => _tenants;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Carga todos los tenants
  Future<void> loadTenants() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _tenants = await _dataSource.getTenants();
      _error = null;
    } catch (e) {
      _error = 'Error al cargar tenants: $e';
      if (kDebugMode) {
        debugPrint('Error en loadTenants: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Obtiene un tenant por ID
  Future<TenantModel?> getTenant(String tenantId) async {
    try {
      return await _dataSource.getTenant(tenantId);
    } catch (e) {
      _error = 'Error al obtener tenant: $e';
      if (kDebugMode) {
        debugPrint('Error en getTenant: $e');
      }
      notifyListeners();
      return null;
    }
  }

  /// Crea un nuevo tenant
  Future<bool> createTenant(CreateTenantRequest request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.createTenant(request);
      await loadTenants();
      return true;
    } catch (e) {
      _error = 'Error al crear tenant: $e';
      if (kDebugMode) {
        debugPrint('Error en createTenant: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Actualiza un tenant
  Future<bool> updateTenant(
      String tenantId, UpdateTenantRequest request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.updateTenant(tenantId, request);
      await loadTenants();
      return true;
    } catch (e) {
      _error = 'Error al actualizar tenant: $e';
      if (kDebugMode) {
        debugPrint('Error en updateTenant: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Elimina un tenant
  Future<bool> deleteTenant(String tenantId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.deleteTenant(tenantId);
      await loadTenants();
      return true;
    } catch (e) {
      _error = 'Error al eliminar tenant: $e';
      if (kDebugMode) {
        debugPrint('Error en deleteTenant: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Sube un logo para un tenant
  Future<TenantModel?> uploadLogo(
    String tenantId,
    List<int> bytes,
    String fileName, {
    String? description,
  }) async {
    try {
      final result = await _dataSource.uploadLogo(
        tenantId,
        bytes,
        fileName,
        description: description,
      );
      await loadTenants();
      return result;
    } catch (e) {
      _error = 'Error al subir logo: $e';
      if (kDebugMode) {
        debugPrint('Error en uploadLogo: $e');
      }
      notifyListeners();
      return null;
    }
  }
}
