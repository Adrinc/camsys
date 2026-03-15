import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../models/menu_module.dart';
import '../config/app_config.dart';
import '../utils/token_manager.dart';

/// Provider para gestionar el menú dinámico del sistema
class MenuProvider extends ChangeNotifier {
  final Dio _dio = Dio();
  List<MenuModule> _allModules = [];
  bool _isLoading = false;
  String? _error;

  MenuProvider() {
    _dio.options.baseUrl = AppConfig.baseUrl;
    _dio.options.connectTimeout = AppConfig.connectTimeout;
    _dio.options.receiveTimeout = AppConfig.receiveTimeout;

    // Agregar interceptor para tokens
    // El backend usa el tenant_id del JWT token, no necesita header X-Company-ID
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await TokenManager.getToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          if (kDebugMode) {
            debugPrint('🔄 [MENU] Request: ${options.method} ${options.path}');
          }

          handler.next(options);
        },
        onError: (error, handler) {
          if (kDebugMode) {
            debugPrint(
                '❌ [MENU] Error en request: ${error.response?.statusCode}');
            debugPrint('❌ [MENU] Response: ${error.response?.data}');
          }
          handler.next(error);
        },
      ),
    );
  }

  /// Lista de todos los módulos
  List<MenuModule> get allModules => _allModules;

  /// Lista de módulos principales (sin padre) con sus hijos organizados
  List<MenuModule> get mainModules {
    return _buildMenuHierarchy(_allModules);
  }

  /// Construye la jerarquía del menú (padres e hijos)
  List<MenuModule> _buildMenuHierarchy(List<MenuModule> modules) {
    if (modules.isEmpty) {
      if (kDebugMode) {
        debugPrint('⚠️ [MENU] No hay módulos para construir jerarquía');
      }
      return [];
    }

    if (kDebugMode) {
      debugPrint(
          '🔨 [MENU] Construyendo jerarquía de ${modules.length} módulos');
      for (var m in modules) {
        debugPrint(
            '  - ${m.label} (id: ${m.id}, parentId: ${m.parentId}, children: ${m.children?.length ?? 0})');
      }
    }

    // Verificar si los módulos ya vienen con children (del servidor)
    final hasPrebuiltHierarchy = modules.any((m) =>
        m.parentId == null && m.children != null && m.children!.isNotEmpty);

    if (hasPrebuiltHierarchy) {
      if (kDebugMode) {
        debugPrint('✅ [MENU] El servidor ya construyó la jerarquía');
      }
      // El servidor ya construyó la jerarquía, solo filtrar módulos raíz
      final rootModules =
          modules.where((module) => module.parentId == null).toList();
      rootModules.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

      if (kDebugMode) {
        debugPrint('✅ [MENU] Módulos raíz encontrados: ${rootModules.length}');
        for (var m in rootModules) {
          debugPrint(
              '  - ${m.label} (order: ${m.orderIndex}, children: ${m.children?.length ?? 0})');
        }
      }

      return rootModules;
    }

    // Construir jerarquía desde lista plana
    final Map<String, MenuModule> moduleMap = {};
    for (var module in modules) {
      moduleMap[module.id] = module.copyWith(children: []);
    }

    // Agregar hijos a sus padres
    for (var module in modules) {
      if (module.parentId != null) {
        final parentId = module.parentId!;
        final parent = moduleMap[parentId];
        if (parent != null) {
          final updatedParent = parent.copyWith(
            children: [...(parent.children ?? []), module],
          );
          moduleMap[parentId] = updatedParent;
        }
      }
    }

    // Obtener solo los módulos raíz (sin padre)
    final rootModules =
        moduleMap.values.where((module) => module.parentId == null).toList();

    // Ordenar módulos raíz por orderIndex
    rootModules.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    // Ordenar hijos de cada módulo raíz
    for (var module in rootModules) {
      if (module.children != null && module.children!.isNotEmpty) {
        module.children!.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
      }
    }

    return rootModules;
  }

  /// Estado de carga
  bool get isLoading => _isLoading;

  /// Error actual
  String? get error => _error;

  /// Refresca el menú desde el servidor
  /// El backend usa el tenant_id del JWT token automáticamente
  Future<void> refreshMenu() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (kDebugMode) {
        debugPrint('🔄 [MENU] Cargando menú desde ${AppConfig.menuEndpoint}');
      }

      final response = await _dio.get(AppConfig.menuEndpoint);

      if (response.statusCode == 200) {
        // El backend devuelve { items: [...], user_info: {...} }
        final responseData = response.data as Map<String, dynamic>;
        final itemsJson = responseData['items'] as List<dynamic>? ?? [];

        if (kDebugMode) {
          debugPrint('✅ [MENU] Respuesta recibida: ${itemsJson.length} items');
          debugPrint('✅ [MENU] User info: ${responseData['user_info']}');
        }

        // Convertir MenuItem del backend a MenuModule del frontend
        _allModules = itemsJson
            .map((json) => _menuItemToMenuModule(json as Map<String, dynamic>))
            .toList();

        if (kDebugMode) {
          debugPrint('✅ [MENU] Módulos convertidos: ${_allModules.length}');
          debugPrint('✅ [MENU] Módulos principales: ${mainModules.length}');
        }

        _error = null;
      } else {
        _error = 'Error al cargar módulos: ${response.statusCode}';
        if (kDebugMode) {
          debugPrint('❌ [MENU] Error HTTP: ${response.statusCode}');
        }
      }
    } catch (e) {
      _error = 'Error al cargar módulos: $e';
      if (kDebugMode) {
        debugPrint('❌ [MENU] Error en refreshMenu: $e');
        if (e is DioException) {
          debugPrint('   Status: ${e.response?.statusCode}');
          debugPrint('   Response: ${e.response?.data}');
        }
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Convierte un MenuItem del backend a MenuModule del frontend
  MenuModule _menuItemToMenuModule(Map<String, dynamic> json) {
    // Convertir children recursivamente
    final childrenJson = json['children'] as List<dynamic>?;
    final children = childrenJson
        ?.map((child) => _menuItemToMenuModule(child as Map<String, dynamic>))
        .toList();

    final id = json['id'] as String? ?? '';
    final parentId = json['parent_id'] as String?;

    // El route puede ser null en el backend, usar '/' como default
    final route = json['route'] as String?;

    final module = MenuModule(
      id: id,
      parentId: parentId,
      moduleKey:
          json['id'] as String? ?? '', // Usar el ID original como moduleKey
      label: json['label'] as String? ?? '',
      iconName: json['icon'] as String? ?? 'folder',
      route: route ?? (children != null && children.isNotEmpty ? '#' : '/'),
      orderIndex: json['order'] as int? ?? 0,
      isActive:
          true, // Los items que vienen del backend ya están filtrados por is_active
      requiredPermission: json['permission'] as String?,
      description: null,
      children: children,
    );

    if (kDebugMode && parentId == null) {
      debugPrint(
          '  📦 [MENU] Item raíz: ${module.label} (id: $id, children: ${children?.length ?? 0})');
    }

    return module;
  }

  /// Crea un nuevo módulo
  Future<void> createModule(CreateMenuModuleRequest request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _dio.post(
        AppConfig.menuModulesEndpoint,
        data: request.toJson(),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        await refreshMenu();
      } else {
        _error = 'Error al crear módulo: ${response.statusCode}';
      }
    } catch (e) {
      _error = 'Error al crear módulo: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Actualiza un módulo existente
  Future<void> updateModule(
      String moduleId, UpdateMenuModuleRequest request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _dio.put(
        '${AppConfig.menuModulesEndpoint}/$moduleId',
        data: request.toJson(),
      );

      if (response.statusCode == 200) {
        await refreshMenu();
      } else {
        _error = 'Error al actualizar módulo: ${response.statusCode}';
      }
    } catch (e) {
      _error = 'Error al actualizar módulo: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Elimina un módulo
  Future<void> deleteModule(String moduleId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response =
          await _dio.delete('${AppConfig.menuModulesEndpoint}/$moduleId');

      if (response.statusCode == 200 || response.statusCode == 204) {
        await refreshMenu();
      } else {
        _error = 'Error al eliminar módulo: ${response.statusCode}';
      }
    } catch (e) {
      _error = 'Error al eliminar módulo: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
