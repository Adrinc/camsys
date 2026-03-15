import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/company.dart';

/// Provider para gestionar la compañía actual (tenant) del usuario
class TenantProvider extends ChangeNotifier {
  static const String _currentCompanyKey = 'current_company_id';

  Company? _currentCompany;
  List<Company> _availableCompanies = [];
  final bool _isLoading = false;
  String? _error;

  TenantProvider() {
    _loadCurrentCompany();
  }

  /// Compañía actual seleccionada
  Company? get currentCompany => _currentCompany;

  /// ID de la compañía actual
  String? get currentCompanyId => _currentCompany?.id;

  /// Lista de compañías disponibles para el usuario
  List<Company> get availableCompanies => _availableCompanies;

  /// Estado de carga
  bool get isLoading => _isLoading;

  /// Error actual
  String? get error => _error;

  /// Carga la compañía actual desde el storage
  Future<void> _loadCurrentCompany() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final companyId = prefs.getString(_currentCompanyKey);

      if (companyId != null && _availableCompanies.isNotEmpty) {
        _currentCompany = _availableCompanies.firstWhere(
          (c) => c.id == companyId,
          orElse: () => _availableCompanies.first,
        );
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error al cargar compañía actual: $e');
      }
    }
  }

  /// Sincroniza el TenantProvider con los datos del usuario autenticado
  /// Este método garantiza que currentCompany tenga los datos correctos inmediatamente
  void syncFromUser({
    required List<Company> companies,
    String? currentCompanyId,
  }) {
    if (kDebugMode) {
      debugPrint(
          '🔄 [TENANT PROVIDER] syncFromUser: ${companies.length} empresas, currentId: $currentCompanyId');
    }

    _availableCompanies = companies;

    if (companies.isEmpty) {
      _currentCompany = null;
      notifyListeners();
      return;
    }

    // Buscar la compañía actual por ID o usar la primera
    if (currentCompanyId != null) {
      _currentCompany = companies.firstWhere(
        (c) => c.id == currentCompanyId,
        orElse: () => companies.first,
      );
    } else {
      _currentCompany = companies.first;
    }

    _saveCurrentCompany();

    if (kDebugMode) {
      debugPrint('✅ [TENANT PROVIDER] Sincronizado:');
      debugPrint('   - Empresa: ${_currentCompany?.name}');
      debugPrint('   - Logo URL: ${_currentCompany?.logoUrl}');
      debugPrint('   - Color primario: ${_currentCompany?.primaryColor}');
    }

    notifyListeners();
  }

  /// Establece las compañías disponibles del usuario
  void setAvailableCompanies(List<Company> companies) {
    _availableCompanies = companies;

    if (kDebugMode) {
      debugPrint(
          '🏢 [TENANT PROVIDER] setAvailableCompanies: ${companies.length} empresas');
      for (var c in companies) {
        debugPrint('🏢 [TENANT PROVIDER] - ${c.name}: logoUrl=${c.logoUrl}');
      }
    }

    // Si no hay compañía actual, usar la primera disponible
    if (_currentCompany == null && companies.isNotEmpty) {
      _currentCompany = companies.first;
      _saveCurrentCompany();
      if (kDebugMode) {
        debugPrint(
            '🏢 [TENANT PROVIDER] currentCompany establecida: ${_currentCompany?.name}, logoUrl: ${_currentCompany?.logoUrl}');
      }
    }

    notifyListeners();
  }

  /// Cambia la compañía actual
  Future<bool> switchCompany(String companyId) async {
    if (kDebugMode) {
      debugPrint('🔄 [TENANT PROVIDER] switchCompany llamado con: $companyId');
      debugPrint(
          '🔄 [TENANT PROVIDER] currentCompany actual: ${_currentCompany?.id}');
    }

    if (companyId == _currentCompany?.id) {
      if (kDebugMode) {
        debugPrint(
            '🔄 [TENANT PROVIDER] Ya está seleccionada, logoUrl: ${_currentCompany?.logoUrl}');
      }
      return true; // Ya está seleccionada
    }

    final company = _availableCompanies.firstWhere(
      (c) => c.id == companyId && c.isActive,
      orElse: () => _availableCompanies.first,
    );

    if (company.id != companyId) {
      _error = 'Compañía no disponible o inactiva';
      notifyListeners();
      return false;
    }

    _currentCompany = company;
    await _saveCurrentCompany();
    if (kDebugMode) {
      debugPrint(
          '🔄 [TENANT PROVIDER] Cambiada a: ${_currentCompany?.name}, logoUrl: ${_currentCompany?.logoUrl}');
    }
    notifyListeners();
    return true;
  }

  /// Guarda la compañía actual en el storage
  Future<void> _saveCurrentCompany() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_currentCompany != null) {
        await prefs.setString(_currentCompanyKey, _currentCompany!.id);
      } else {
        await prefs.remove(_currentCompanyKey);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error al guardar compañía actual: $e');
      }
    }
  }

  /// Limpia la compañía actual (logout)
  Future<void> clearCurrentCompany() async {
    _currentCompany = null;
    _availableCompanies = [];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_currentCompanyKey);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error al limpiar compañía: $e');
      }
    }
    notifyListeners();
  }

  /// Verifica si el usuario tiene acceso a una compañía
  bool hasAccessToCompany(String companyId) {
    return _availableCompanies.any(
      (c) => c.id == companyId && c.isActive,
    );
  }

  /// Obtiene el header X-Company-ID para las peticiones HTTP
  String? get companyIdHeader {
    return currentCompanyId;
  }
}
