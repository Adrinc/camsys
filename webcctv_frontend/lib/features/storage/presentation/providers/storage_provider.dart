import 'package:flutter/foundation.dart';
import '../../data/datasources/storage_remote_datasource.dart';
import '../../data/models/storage_provider_model.dart';

/// Provider para gestionar storage providers
class StorageManagementProvider extends ChangeNotifier {
  final StorageRemoteDataSource _dataSource;
  
  List<StorageProviderModel> _providers = [];
  final Map<String, List<StorageConfigurationModel>> _configurations = {};
  bool _isLoading = false;
  String? _error;

  StorageManagementProvider(this._dataSource);

  List<StorageProviderModel> get providers => _providers;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Obtiene las configuraciones de un provider
  List<StorageConfigurationModel> getConfigurations(String providerId) {
    return _configurations[providerId] ?? [];
  }

  /// Carga todos los storage providers
  Future<void> loadProviders() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _providers = await _dataSource.getStorageProviders();
      _error = null;
    } catch (e) {
      _error = 'Error al cargar storage providers: $e';
      if (kDebugMode) {
        debugPrint('Error en loadProviders: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Obtiene un provider por ID
  Future<StorageProviderModel?> getProvider(String providerId) async {
    try {
      return await _dataSource.getStorageProvider(providerId);
    } catch (e) {
      _error = 'Error al obtener provider: $e';
      if (kDebugMode) {
        debugPrint('Error en getProvider: $e');
      }
      notifyListeners();
      return null;
    }
  }

  /// Carga las configuraciones de un provider
  Future<void> loadConfigurations(String providerId) async {
    try {
      final configs = await _dataSource.getStorageConfigurations(providerId);
      _configurations[providerId] = configs;
      notifyListeners();
    } catch (e) {
      _error = 'Error al cargar configuraciones: $e';
      if (kDebugMode) {
        debugPrint('Error en loadConfigurations: $e');
      }
      notifyListeners();
    }
  }

  /// Crea un nuevo storage provider
  Future<bool> createProvider(CreateStorageProviderRequest request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.createStorageProvider(request);
      await loadProviders();
      return true;
    } catch (e) {
      _error = 'Error al crear provider: $e';
      if (kDebugMode) {
        debugPrint('Error en createProvider: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Actualiza un storage provider
  Future<bool> updateProvider(
    String providerId,
    CreateStorageProviderRequest request,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.updateStorageProvider(providerId, request);
      await loadProviders();
      return true;
    } catch (e) {
      _error = 'Error al actualizar provider: $e';
      if (kDebugMode) {
        debugPrint('Error en updateProvider: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Elimina un storage provider
  Future<bool> deleteProvider(String providerId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.deleteStorageProvider(providerId);
      await loadProviders();
      return true;
    } catch (e) {
      _error = 'Error al eliminar provider: $e';
      if (kDebugMode) {
        debugPrint('Error en deleteProvider: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Crea una configuración de storage
  Future<bool> createConfiguration(
    CreateStorageConfigurationRequest request,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.createStorageConfiguration(request);
      await loadConfigurations(request.providerId);
      return true;
    } catch (e) {
      _error = 'Error al crear configuración: $e';
      if (kDebugMode) {
        debugPrint('Error en createConfiguration: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Prueba la conexión de un provider
  Future<bool> testConnection(String providerId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final connected = await _dataSource.testConnection(providerId);
      await loadProviders(); // Recargar para actualizar estado de conexión
      return connected;
    } catch (e) {
      _error = 'Error al probar conexión: $e';
      if (kDebugMode) {
        debugPrint('Error en testConnection: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Activa o desactiva un provider
  Future<bool> toggleActive(String providerId, bool isActive) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.toggleActive(providerId, isActive);
      await loadProviders();
      return true;
    } catch (e) {
      _error = 'Error al cambiar estado: $e';
      if (kDebugMode) {
        debugPrint('Error en toggleActive: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Marca un provider como predeterminado
  Future<bool> setDefault(String providerId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.setDefault(providerId);
      await loadProviders();
      return true;
    } catch (e) {
      _error = 'Error al establecer como predeterminado: $e';
      if (kDebugMode) {
        debugPrint('Error en setDefault: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Actualiza una configuración
  Future<bool> updateConfiguration(
    String configId,
    CreateStorageConfigurationRequest request,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.updateStorageConfiguration(configId, request);
      await loadConfigurations(request.providerId);
      return true;
    } catch (e) {
      _error = 'Error al actualizar configuración: $e';
      if (kDebugMode) {
        debugPrint('Error en updateConfiguration: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Elimina una configuración
  Future<bool> deleteConfiguration(String configId, String providerId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.deleteStorageConfiguration(configId);
      await loadConfigurations(providerId);
      return true;
    } catch (e) {
      _error = 'Error al eliminar configuración: $e';
      if (kDebugMode) {
        debugPrint('Error en deleteConfiguration: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
