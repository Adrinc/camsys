import '../data/datasources/configuration_remote_datasource.dart';
import '../data/models/system_settings_model.dart';

/// Servicio para gestión de configuraciones del sistema
class SystemSettingsService {
  final ConfigurationRemoteDataSource _dataSource;

  SystemSettingsService({required ConfigurationRemoteDataSource dataSource})
      : _dataSource = dataSource;

  /// Obtiene todas las configuraciones del sistema
  Future<List<SystemSettingsModel>> getAllSettings() async {
    return await _dataSource.getSystemSettings();
  }

  /// Obtiene configuraciones por categoría
  Future<List<SystemSettingsModel>> getSettingsByCategory(String category) async {
    final allSettings = await getAllSettings();
    return allSettings.where((s) => s.category == category).toList();
  }

  /// Actualiza una configuración del sistema
  Future<SystemSettingsModel> updateSetting(
    String key,
    String value, {
    String? description,
  }) async {
    final request = UpdateSystemSettingsRequest(
      value: value,
      description: description,
    );
    return await _dataSource.updateSystemSetting(key, request);
  }

  /// Obtiene una configuración por su clave
  Future<SystemSettingsModel?> getSettingByKey(String key) async {
    final allSettings = await getAllSettings();
    try {
      return allSettings.firstWhere((s) => s.key == key);
    } catch (e) {
      return null;
    }
  }
}
