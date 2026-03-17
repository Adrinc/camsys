import 'package:flutter/foundation.dart';
import '../../data/datasources/ai_model_remote_datasource.dart';
import '../../data/models/ai_model_model.dart';

/// Provider para gestionar modelos de IA
class AIModelManagementProvider extends ChangeNotifier {
  final AIModelRemoteDataSource _dataSource;

  List<AIModelModel> _models = [];
  bool _isLoading = false;
  String? _error;

  AIModelManagementProvider(this._dataSource);

  List<AIModelModel> get models => _models;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Obtiene solo los modelos activos
  List<AIModelModel> get activeModels {
    return _models.where((m) => m.isActive).toList();
  }

  /// Obtiene modelos por provider
  List<AIModelModel> getModelsByProvider(String providerName) {
    return _models.where((m) => m.provider == providerName).toList();
  }

  /// Carga todos los modelos de IA
  Future<void> loadModels() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _models = await _dataSource.getAIModels();
      _error = null;
    } catch (e) {
      _error = 'Error al cargar modelos de IA: $e';
      if (kDebugMode) {
        debugPrint('Error en loadModels: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Obtiene un modelo por ID
  Future<AIModelModel?> getModel(String modelId) async {
    try {
      return await _dataSource.getAIModel(modelId);
    } catch (e) {
      _error = 'Error al obtener modelo: $e';
      if (kDebugMode) {
        debugPrint('Error en getModel: $e');
      }
      notifyListeners();
      return null;
    }
  }

  /// Crea un nuevo modelo de IA
  Future<bool> createModel(CreateAIModelRequest request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.createAIModel(request);
      await loadModels();
      return true;
    } catch (e) {
      _error = 'Error al crear modelo: $e';
      if (kDebugMode) {
        debugPrint('Error en createModel: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Actualiza un modelo de IA
  Future<bool> updateModel(String modelId, UpdateAIModelRequest request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.updateAIModel(modelId, request);
      await loadModels();
      return true;
    } catch (e) {
      _error = 'Error al actualizar modelo: $e';
      if (kDebugMode) {
        debugPrint('Error en updateModel: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Elimina un modelo de IA
  Future<bool> deleteModel(String modelId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.deleteAIModel(modelId);
      await loadModels();
      return true;
    } catch (e) {
      _error = 'Error al eliminar modelo: $e';
      if (kDebugMode) {
        debugPrint('Error en deleteModel: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> setDefaultModel(String modelId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.setDefaultAIModel(modelId);
      await loadModels();
      return true;
    } catch (e) {
      _error = 'Error al marcar modelo por defecto: $e';
      if (kDebugMode) {
        debugPrint('Error en setDefaultModel: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> toggleActive(String modelId, bool isActive) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.toggleAIModelActive(modelId, isActive);
      await loadModels();
      return true;
    } catch (e) {
      _error = 'Error al cambiar estado del modelo: $e';
      if (kDebugMode) {
        debugPrint('Error en toggleActive: $e');
      }
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
