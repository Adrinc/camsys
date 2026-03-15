import 'package:flutter/foundation.dart';
import '../../data/datasources/configuration_remote_datasource.dart';
import '../../data/models/role_model.dart';
import '../../data/models/permission_model.dart';

/// Provider para gestionar roles y permisos
class ConfigurationProvider extends ChangeNotifier {
  final ConfigurationRemoteDataSource _dataSource;

  List<RoleModel> _roles = [];
  List<PermissionModel> _allPermissions = [];
  final Map<String, List<PermissionModel>> _rolePermissions = {};
  bool _isLoading = false;
  String? _error;

  ConfigurationProvider(this._dataSource);

  List<RoleModel> get roles => _roles;
  List<PermissionModel> get allPermissions => _allPermissions;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Obtiene los permisos de un rol específico
  List<PermissionModel> getRolePermissions(String roleId) {
    return _rolePermissions[roleId] ?? [];
  }

  /// Carga todos los roles
  Future<void> loadRoles() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _roles = await _dataSource.getRoles();
      _error = null;
    } catch (e) {
      _error = 'Error al cargar roles: $e';
      if (kDebugMode) {
        debugPrint('Error en loadRoles: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Carga todos los permisos disponibles
  Future<void> loadAllPermissions() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _allPermissions = await _dataSource.getAllPermissions();
      _error = null;
    } catch (e) {
      _error = 'Error al cargar permisos: $e';
      if (kDebugMode) {
        debugPrint('Error en loadAllPermissions: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Carga los permisos de un rol específico
  Future<void> loadRolePermissions(String roleId) async {
    try {
      final permissions = await _dataSource.getRolePermissions(roleId);
      _rolePermissions[roleId] = permissions;
      notifyListeners();
    } catch (e) {
      _error = 'Error al cargar permisos del rol: $e';
      if (kDebugMode) {
        debugPrint('Error en loadRolePermissions: $e');
      }
      notifyListeners();
    }
  }

  /// Crea un nuevo rol
  Future<bool> createRole(CreateRoleRequest request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.createRole(request);
      await loadRoles();
      return true;
    } catch (e) {
      _error = 'Error al crear rol: $e';
      if (kDebugMode) {
        debugPrint('Error en createRole: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Actualiza un rol
  Future<bool> updateRole(String roleId, UpdateRoleRequest request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.updateRole(roleId, request);
      await loadRoles();
      return true;
    } catch (e) {
      _error = 'Error al actualizar rol: $e';
      if (kDebugMode) {
        debugPrint('Error en updateRole: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Elimina un rol
  Future<bool> deleteRole(String roleId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.deleteRole(roleId);
      await loadRoles();
      return true;
    } catch (e) {
      _error = 'Error al eliminar rol: $e';
      if (kDebugMode) {
        debugPrint('Error en deleteRole: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Asigna un permiso a un rol
  Future<bool> assignPermissionToRole(
    String roleId,
    AssignPermissionRequest request,
  ) async {
    try {
      await _dataSource.assignPermissionToRole(roleId, request);
      await loadRolePermissions(roleId);
      return true;
    } catch (e) {
      _error = 'Error al asignar permiso: $e';
      if (kDebugMode) {
        debugPrint('Error en assignPermissionToRole: $e');
      }
      notifyListeners();
      return false;
    }
  }

  /// Crea un nuevo permiso
  Future<bool> createPermission({
    required String code,
    required String name,
    String? description,
    String? category,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.createPermission(
        code: code,
        name: name,
        description: description,
        category: category,
      );
      await loadAllPermissions();
      return true;
    } catch (e) {
      _error = 'Error al crear permiso: $e';
      if (kDebugMode) {
        debugPrint('Error en createPermission: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Actualiza un permiso existente
  Future<bool> updatePermission(String id,
      {String? name, String? description}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.updatePermission(
        id,
        UpdatePermissionRequest(name: name, description: description),
      );
      await loadAllPermissions(); // Recargar la lista para reflejar cambios
      return true;
    } catch (e) {
      _error = 'Error al actualizar permiso: $e';
      if (kDebugMode) {
        debugPrint('Error en updatePermission: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
