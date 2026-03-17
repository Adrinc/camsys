import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../../data/datasources/inventory_remote_datasource.dart';
import '../../data/models/models.dart';
import '../../../tenants/data/models/tenant_model.dart';

/// Provider para gestión de inventario CCTV
class InventoryProvider extends ChangeNotifier {
  final InventoryRemoteDataSource _dataSource;

  InventoryProvider(Dio dio) : _dataSource = InventoryRemoteDataSource(dio);

  // Estado
  bool _isLoading = false;
  String? _error;

  // Datos de tenant para super admin
  List<TenantModel> _tenants = [];
  String? _selectedTenantId;
  bool _isSuperAdmin = false;

  // Datos NVR
  List<NvrServerModel> _nvrServers = [];
  NvrServerModel? _selectedNvr;
  NvrServerStatsModel? _nvrStats;
  List<NvrLicenseModel> _nvrLicenses = [];

  // Datos Cámaras
  List<CameraModel> _cameras = [];
  CameraModel? _selectedCamera;
  CameraStatsModel? _cameraStats;

  // Datos Importación
  List<ImportBatchModel> _importBatches = [];
  ImportBatchModel? _selectedBatch;
  ImportStatsModel? _importStats;

  // Resumen ejecutivo
  Map<String, dynamic>? _executiveSummary;

  // Getters
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Getters de tenant
  List<TenantModel> get tenants => _tenants;
  String? get selectedTenantId => _selectedTenantId;
  bool get isSuperAdmin => _isSuperAdmin;
  TenantModel? get selectedTenant => _selectedTenantId == null
      ? null
      : _tenants.cast<TenantModel?>().firstWhere(
            (t) => t?.id == _selectedTenantId,
            orElse: () => null,
          );

  List<NvrServerModel> get nvrServers => _nvrServers;
  NvrServerModel? get selectedNvr => _selectedNvr;
  NvrServerStatsModel? get nvrStats => _nvrStats;
  List<NvrLicenseModel> get nvrLicenses => _nvrLicenses;

  List<CameraModel> get cameras => _cameras;
  CameraModel? get selectedCamera => _selectedCamera;
  CameraStatsModel? get cameraStats => _cameraStats;

  List<ImportBatchModel> get importBatches => _importBatches;
  ImportBatchModel? get selectedBatch => _selectedBatch;
  ImportStatsModel? get importStats => _importStats;

  Map<String, dynamic>? get executiveSummary => _executiveSummary;

  // ========== TENANT MANAGEMENT ==========

  /// Configura si el usuario es super admin
  void setSuperAdmin(bool isSuperAdmin) {
    _isSuperAdmin = isSuperAdmin;
    notifyListeners();
  }

  /// Carga la lista de tenants (solo para super admin)
  Future<void> loadTenants() async {
    if (!_isSuperAdmin) return;

    try {
      _tenants = await _dataSource.getTenants();
      notifyListeners();
    } catch (e) {
      debugPrint('Error al cargar tenants: $e');
    }
  }

  /// Selecciona un tenant para filtrar datos
  void selectTenant(String? tenantId) {
    if (_selectedTenantId != tenantId) {
      _selectedTenantId = tenantId;
      notifyListeners();
      // Recargar datos con el nuevo tenant
      refreshDashboard();
    }
  }

  // ========== NVR SERVERS ==========

  /// Carga la lista de servidores NVR
  Future<void> loadNvrServers() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _nvrServers =
          await _dataSource.getNvrServers(tenantId: _selectedTenantId);
    } catch (e) {
      _error = 'Error al cargar servidores NVR: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Carga un servidor NVR por ID
  Future<void> loadNvrServer(String id) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _selectedNvr = await _dataSource.getNvrServer(id);
    } catch (e) {
      _error = 'Error al cargar servidor NVR: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Crea un nuevo servidor NVR
  Future<bool> createNvrServer(Map<String, dynamic> data) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final nvr = await _dataSource.createNvrServer(data);
      _nvrServers.add(nvr);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Error al crear servidor NVR: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Actualiza un servidor NVR
  Future<bool> updateNvrServer(String id, Map<String, dynamic> data) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final nvr = await _dataSource.updateNvrServer(id, data);
      final index = _nvrServers.indexWhere((n) => n.id == id);
      if (index >= 0) {
        _nvrServers[index] = nvr;
      }
      if (_selectedNvr?.id == id) {
        _selectedNvr = nvr;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Error al actualizar servidor NVR: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Elimina un servidor NVR
  Future<bool> deleteNvrServer(String id) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.deleteNvrServer(id);
      _nvrServers.removeWhere((n) => n.id == id);
      if (_selectedNvr?.id == id) {
        _selectedNvr = null;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Error al eliminar servidor NVR: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Carga estadísticas de servidores NVR
  Future<void> loadNvrStats() async {
    try {
      _nvrStats =
          await _dataSource.getNvrServerStats(tenantId: _selectedTenantId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error al cargar estadísticas NVR: $e');
    }
  }

  /// Carga las licencias de un servidor NVR
  Future<void> loadNvrLicenses(String nvrId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _nvrLicenses = await _dataSource.getNvrLicenses(nvrId);
    } catch (e) {
      debugPrint('Error al cargar licencias: $e');
      _nvrLicenses = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ========== CAMERAS ==========

  /// Carga la lista de cámaras
  Future<void> loadCameras({int limit = 50, int offset = 0}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _cameras = await _dataSource.getCameras(
        limit: limit,
        offset: offset,
        tenantId: _selectedTenantId,
      );
    } catch (e) {
      _error = 'Error al cargar cámaras: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Carga una cámara por ID
  Future<void> loadCamera(String id) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _selectedCamera = await _dataSource.getCamera(id);
    } catch (e) {
      _error = 'Error al cargar cámara: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Crea una nueva cámara
  Future<bool> createCamera(Map<String, dynamic> data) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final camera = await _dataSource.createCamera(data);
      _cameras.add(camera);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Error al crear cámara: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Elimina una cámara
  Future<bool> deleteCamera(String id) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.deleteCamera(id);
      _cameras.removeWhere((c) => c.id == id);
      if (_selectedCamera?.id == id) {
        _selectedCamera = null;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Error al eliminar cámara: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Carga estadísticas de cámaras
  Future<void> loadCameraStats() async {
    try {
      _cameraStats =
          await _dataSource.getCameraStats(tenantId: _selectedTenantId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error al cargar estadísticas de cámaras: $e');
    }
  }

  /// Busca cámaras
  Future<List<CameraModel>> searchCameras(String query) async {
    try {
      return await _dataSource.searchCameras(query);
    } catch (e) {
      debugPrint('Error al buscar cámaras: $e');
      return [];
    }
  }

  /// Carga las cámaras de un NVR específico
  Future<List<CameraModel>> loadNvrCameras(String nvrId) async {
    try {
      return await _dataSource.getNvrCameras(nvrId);
    } catch (e) {
      debugPrint('Error al cargar cámaras del NVR: $e');
      return [];
    }
  }

  // ========== EXECUTIVE SUMMARY ==========

  /// Carga el resumen ejecutivo
  Future<void> loadExecutiveSummary() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _executiveSummary =
          await _dataSource.getExecutiveSummary(tenantId: _selectedTenantId);
    } catch (e) {
      _error = 'Error al cargar resumen: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ========== IMPORT ==========

  /// Carga la lista de lotes de importación
  Future<void> loadImportBatches({int limit = 20, int offset = 0}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _importBatches =
          await _dataSource.getImportBatches(limit: limit, offset: offset);
    } catch (e) {
      _error = 'Error al cargar lotes: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Crea un nuevo lote de importación
  Future<ImportBatchModel?> createImportBatch({
    required String batchName,
    required String sourceType,
    String? sourceFilename,
    required String targetTable,
    required Map<String, String> columnMapping,
    required List<Map<String, dynamic>> data,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final batch = await _dataSource.createImportBatch(
        batchName: batchName,
        sourceType: sourceType,
        sourceFilename: sourceFilename,
        targetTable: targetTable,
        columnMapping: columnMapping,
        data: data,
      );
      _importBatches.insert(0, batch);
      _isLoading = false;
      notifyListeners();
      return batch;
    } catch (e) {
      _error = 'Error al crear lote: $e';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Procesa un lote de importación
  Future<bool> processImportBatch(String id) async {
    try {
      await _dataSource.processImportBatch(id);
      // Actualizar el estado del lote localmente
      final index = _importBatches.indexWhere((b) => b.id == id);
      if (index >= 0) {
        _importBatches[index] = _importBatches[index].copyWith(
          status: ImportStatus.processing,
        );
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = 'Error al procesar lote: $e';
      notifyListeners();
      return false;
    }
  }

  /// Cancela un lote de importación
  Future<bool> cancelImportBatch(String id) async {
    try {
      await _dataSource.cancelImportBatch(id);
      final index = _importBatches.indexWhere((b) => b.id == id);
      if (index >= 0) {
        _importBatches[index] = _importBatches[index].copyWith(
          status: ImportStatus.cancelled,
        );
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = 'Error al cancelar lote: $e';
      notifyListeners();
      return false;
    }
  }

  /// Elimina un lote de importación
  Future<bool> deleteImportBatch(String id) async {
    try {
      await _dataSource.deleteImportBatch(id);
      _importBatches.removeWhere((b) => b.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Error al eliminar lote: $e';
      notifyListeners();
      return false;
    }
  }

  /// Valida datos de importación
  Future<ImportValidationResult?> validateImportData({
    required String targetTable,
    required Map<String, String> columnMapping,
    required List<Map<String, dynamic>> sampleData,
  }) async {
    try {
      return await _dataSource.validateImportData(
        targetTable: targetTable,
        columnMapping: columnMapping,
        sampleData: sampleData,
      );
    } catch (e) {
      _error = 'Error al validar datos: $e';
      notifyListeners();
      return null;
    }
  }

  Future<Map<String, dynamic>?> analyzeImportAssistant({
    String? sourceFilename,
    String? sourceType,
    List<String>? sheetNames,
    List<String>? headers,
    List<Map<String, dynamic>>? sampleData,
  }) async {
    try {
      return await _dataSource.analyzeImportAssistant(
        sourceFilename: sourceFilename,
        sourceType: sourceType,
        sheetNames: sheetNames,
        headers: headers,
        sampleData: sampleData,
      );
    } catch (e) {
      _error = 'Error al analizar importacion: $e';
      notifyListeners();
      return null;
    }
  }

  /// Carga estadísticas de importación
  Future<void> loadImportStats() async {
    try {
      _importStats = await _dataSource.getImportStats();
      notifyListeners();
    } catch (e) {
      debugPrint('Error al cargar estadísticas de importación: $e');
    }
  }

  // ========== UTILIDADES ==========

  /// Limpia la selección actual de NVR
  void clearSelectedNvr() {
    _selectedNvr = null;
    _nvrLicenses = [];
    notifyListeners();
  }

  /// Limpia la selección actual de cámara
  void clearSelectedCamera() {
    _selectedCamera = null;
    notifyListeners();
  }

  /// Limpia el error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Refresca todos los datos del dashboard
  Future<void> refreshDashboard() async {
    await Future.wait([
      loadNvrServers(),
      loadCameras(),
      loadNvrStats(),
      loadCameraStats(),
      loadExecutiveSummary(),
    ]);
  }
}
