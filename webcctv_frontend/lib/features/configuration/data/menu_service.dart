import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/config/app_config.dart';
import '../../../core/utils/token_manager.dart';

/// Servicio para operaciones de menú con el backend
class MenuService {
  static final Dio _dio = Dio();

  static Future<Options> _getAuthOptions() async {
    final token = await TokenManager.getToken();
    return Options(
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
  }

  // ==================== MENU ITEMS ====================

  /// Lista todos los items de menú para administración
  static Future<List<MenuItemData>> getMenuItemsForAdmin() async {
    try {
      final response = await _dio.get(
        '${AppConfig.baseUrl}/menu/items/admin',
        options: await _getAuthOptions(),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> items =
            data is List ? data : (data['items'] ?? data['data'] ?? []);
        return items.map((json) => MenuItemData.fromJson(json)).toList();
      }
    } catch (e) {
      debugPrint('Error loading menu items: $e');
    }
    return [];
  }

  /// Obtiene items asignados a un template
  static Future<List<TemplateItemAssignment>> getTemplateItems(
      String templateId) async {
    try {
      final response = await _dio.get(
        '${AppConfig.baseUrl}/menu/templates/$templateId/items',
        options: await _getAuthOptions(),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> items = data is List ? data : [];
        return items
            .map((json) => TemplateItemAssignment.fromJson(json))
            .toList();
      }
    } catch (e) {
      debugPrint('Error loading template items: $e');
    }
    return [];
  }

  /// Obtiene items NO asignados a un template
  static Future<List<MenuItemData>> getUnassignedItems(
      String templateId) async {
    try {
      final response = await _dio.get(
        '${AppConfig.baseUrl}/menu/templates/$templateId/unassigned-items',
        options: await _getAuthOptions(),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> items = data is List ? data : [];
        return items.map((json) => MenuItemData.fromJson(json)).toList();
      }
    } catch (e) {
      debugPrint('Error loading unassigned items: $e');
    }
    return [];
  }

  /// Obtiene los templates que contienen un item
  static Future<List<ItemTemplateInfo>> getItemTemplates(String itemId) async {
    try {
      final response = await _dio.get(
        '${AppConfig.baseUrl}/menu/items/$itemId/templates',
        options: await _getAuthOptions(),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> items = data is List ? data : [];
        return items.map((json) => ItemTemplateInfo.fromJson(json)).toList();
      }
    } catch (e) {
      debugPrint('Error loading item templates: $e');
    }
    return [];
  }

  /// Crear nuevo item de menú
  static Future<bool> createMenuItem(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post(
        '${AppConfig.baseUrl}/menu/items',
        data: data,
        options: await _getAuthOptions(),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('Error creating menu item: $e');
      return false;
    }
  }

  /// Actualizar item de menú
  static Future<bool> updateMenuItem(
      String id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put(
        '${AppConfig.baseUrl}/menu/items/$id',
        data: data,
        options: await _getAuthOptions(),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error updating menu item: $e');
      return false;
    }
  }

  /// Toggle item activo/inactivo
  static Future<bool> toggleMenuItem(String id, bool isActive) async {
    try {
      final response = await _dio.patch(
        '${AppConfig.baseUrl}/menu/items/$id/toggle',
        data: {'is_active': isActive},
        options: await _getAuthOptions(),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error toggling menu item: $e');
      return false;
    }
  }

  /// Eliminar item de menú
  static Future<bool> deleteMenuItem(String id) async {
    try {
      final response = await _dio.delete(
        '${AppConfig.baseUrl}/menu/items/$id',
        options: await _getAuthOptions(),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error deleting menu item: $e');
      return false;
    }
  }

  // ==================== TEMPLATES ====================

  /// Lista todas las plantillas de menú
  static Future<List<MenuTemplateData>> getMenuTemplates() async {
    try {
      final response = await _dio.get(
        '${AppConfig.baseUrl}/menu/templates',
        options: await _getAuthOptions(),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> items =
            data is List ? data : (data['templates'] ?? data['data'] ?? []);
        return items.map((json) => MenuTemplateData.fromJson(json)).toList();
      }
    } catch (e) {
      debugPrint('Error loading templates: $e');
    }
    return [];
  }

  /// Crear nueva plantilla
  static Future<bool> createTemplate(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post(
        '${AppConfig.baseUrl}/menu/templates',
        data: data,
        options: await _getAuthOptions(),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('Error creating template: $e');
      return false;
    }
  }

  /// Actualizar plantilla
  static Future<bool> updateTemplate(
      String id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put(
        '${AppConfig.baseUrl}/menu/templates/$id',
        data: data,
        options: await _getAuthOptions(),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error updating template: $e');
      return false;
    }
  }

  /// Eliminar plantilla
  static Future<bool> deleteTemplate(String id) async {
    try {
      final response = await _dio.delete(
        '${AppConfig.baseUrl}/menu/templates/$id',
        options: await _getAuthOptions(),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error deleting template: $e');
      return false;
    }
  }

  // ==================== TEMPLATE-ITEM ASSIGNMENTS (N:N) ====================

  /// Asignar un item a un template
  static Future<bool> assignItemToTemplate(String templateId, String itemId,
      {int displayOrder = 0, bool isVisible = true}) async {
    try {
      final response = await _dio.post(
        '${AppConfig.baseUrl}/menu/templates/$templateId/items',
        data: {
          'menu_item_id': itemId,
          'display_order': displayOrder,
          'is_visible': isVisible,
        },
        options: await _getAuthOptions(),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error assigning item to template: $e');
      return false;
    }
  }

  /// Quitar un item de un template
  static Future<bool> removeItemFromTemplate(
      String templateId, String itemId) async {
    try {
      final response = await _dio.delete(
        '${AppConfig.baseUrl}/menu/template-items/$templateId/item/$itemId',
        options: await _getAuthOptions(),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error removing item from template: $e');
      return false;
    }
  }

  /// Actualizar orden o visibilidad de un item en un template
  static Future<bool> updateItemInTemplate(String templateId, String itemId,
      {int? displayOrder, bool? isVisible}) async {
    try {
      final data = <String, dynamic>{};
      if (displayOrder != null) data['display_order'] = displayOrder;
      if (isVisible != null) data['is_visible'] = isVisible;

      final response = await _dio.put(
        '${AppConfig.baseUrl}/menu/template-items/$templateId/item/$itemId',
        data: data,
        options: await _getAuthOptions(),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error updating item in template: $e');
      return false;
    }
  }

  /// Asignar múltiples items a un template (reemplaza todos)
  static Future<bool> bulkAssignItemsToTemplate(
      String templateId, List<String> itemIds) async {
    try {
      final response = await _dio.put(
        '${AppConfig.baseUrl}/menu/templates/$templateId/items-bulk',
        data: {'menu_item_ids': itemIds},
        options: await _getAuthOptions(),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error bulk assigning items: $e');
      return false;
    }
  }

  // ==================== TENANT ASSIGNMENTS ====================

  /// Obtener tenants asignados a un template
  static Future<List<TenantBasicData>> getTenantsForTemplate(
      String templateId) async {
    try {
      final response = await _dio.get(
        '${AppConfig.baseUrl}/menu/templates/$templateId/tenants',
        options: await _getAuthOptions(),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> items = data is List ? data : [];
        return items.map((json) => TenantBasicData.fromJson(json)).toList();
      }
    } catch (e) {
      debugPrint('Error loading template tenants: $e');
    }
    return [];
  }

  /// Obtener todos los tenants disponibles
  static Future<List<TenantBasicData>> getAllTenants() async {
    try {
      final response = await _dio.get(
        '${AppConfig.baseUrl}/menu/tenants',
        options: await _getAuthOptions(),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> items = data is List ? data : [];
        return items.map((json) => TenantBasicData.fromJson(json)).toList();
      }
    } catch (e) {
      debugPrint('Error loading all tenants: $e');
    }
    return [];
  }

  /// Asignar tenants a un template
  static Future<bool> assignTenantsToTemplate(
      String templateId, List<String> tenantIds) async {
    try {
      final response = await _dio.put(
        '${AppConfig.baseUrl}/menu/templates/$templateId/tenants',
        data: {'tenant_ids': tenantIds},
        options: await _getAuthOptions(),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error assigning tenants: $e');
      return false;
    }
  }
}

// ==================== MODELOS DE DATOS ====================

/// Item de menú con información de cuántos templates lo contienen
class MenuItemData {
  final String id;
  final String? tenantId;
  final String? parentId;
  final String? templateId; // Deprecated - ahora es N:N
  final String code;
  final String label;
  final String? icon;
  final String? route;
  final int displayOrder;
  final bool isActive;
  final bool isVisible;
  final String? requiredPermission;
  final String? description;
  final int templateCount; // Cuántos templates tienen este item

  MenuItemData({
    required this.id,
    this.tenantId,
    this.parentId,
    this.templateId,
    required this.code,
    required this.label,
    this.icon,
    this.route,
    this.displayOrder = 0,
    this.isActive = true,
    this.isVisible = true,
    this.requiredPermission,
    this.description,
    this.templateCount = 0,
  });

  String get title => label; // Alias para compatibilidad

  factory MenuItemData.fromJson(Map<String, dynamic> json) {
    return MenuItemData(
      id: json['id'] as String,
      tenantId: json['tenant_id'] as String?,
      parentId: json['parent_id'] as String?,
      templateId: json['template_id'] as String?,
      code: json['code'] as String? ?? '',
      label:
          json['label'] as String? ?? json['title'] as String? ?? 'Sin título',
      icon: json['icon'] as String?,
      route: json['route'] as String?,
      displayOrder:
          json['display_order'] as int? ?? json['order_index'] as int? ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      isVisible: json['is_visible'] as bool? ?? true,
      requiredPermission: json['required_permission'] as String?,
      description: json['description'] as String?,
      templateCount: json['template_count'] as int? ?? 0,
    );
  }
}

/// Asignación de item a template (relación N:N)
class TemplateItemAssignment {
  final String id;
  final String templateId;
  final String menuItemId;
  final int displayOrder;
  final bool isVisible;
  final String itemCode;
  final String itemLabel;
  final String? itemIcon;
  final String? itemRoute;

  TemplateItemAssignment({
    required this.id,
    required this.templateId,
    required this.menuItemId,
    required this.displayOrder,
    required this.isVisible,
    required this.itemCode,
    required this.itemLabel,
    this.itemIcon,
    this.itemRoute,
  });

  factory TemplateItemAssignment.fromJson(Map<String, dynamic> json) {
    return TemplateItemAssignment(
      id: json['id'] as String,
      templateId: json['template_id'] as String,
      menuItemId: json['menu_item_id'] as String,
      displayOrder: json['display_order'] as int? ?? 0,
      isVisible: json['is_visible'] as bool? ?? true,
      itemCode: json['item_code'] as String? ?? '',
      itemLabel: json['item_label'] as String? ?? 'Sin título',
      itemIcon: json['item_icon'] as String?,
      itemRoute: json['item_route'] as String?,
    );
  }
}

/// Info de template cuando se consulta desde un item
class ItemTemplateInfo {
  final String id;
  final String name;
  final String? description;
  final bool isDefault;
  final int displayOrder;
  final bool isVisible;

  ItemTemplateInfo({
    required this.id,
    required this.name,
    this.description,
    this.isDefault = false,
    this.displayOrder = 0,
    this.isVisible = true,
  });

  factory ItemTemplateInfo.fromJson(Map<String, dynamic> json) {
    return ItemTemplateInfo(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Sin nombre',
      description: json['description'] as String?,
      isDefault: json['is_default'] as bool? ?? false,
      displayOrder: json['display_order'] as int? ?? 0,
      isVisible: json['is_visible'] as bool? ?? true,
    );
  }
}

/// Plantilla de menú
class MenuTemplateData {
  final String id;
  final String name;
  final String? description;
  final bool isDefault;
  final String? createdAt;
  final int tenantCount;

  MenuTemplateData({
    required this.id,
    required this.name,
    this.description,
    this.isDefault = false,
    this.createdAt,
    this.tenantCount = 0,
  });

  factory MenuTemplateData.fromJson(Map<String, dynamic> json) {
    return MenuTemplateData(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Sin nombre',
      description: json['description'] as String?,
      isDefault: json['is_default'] as bool? ?? false,
      createdAt: json['created_at'] as String?,
      tenantCount: json['tenant_count'] as int? ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MenuTemplateData && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Tenant básico para asignaciones
class TenantBasicData {
  final String id;
  final String name;
  final String slug;
  final String? logoUrl;

  TenantBasicData({
    required this.id,
    required this.name,
    required this.slug,
    this.logoUrl,
  });

  factory TenantBasicData.fromJson(Map<String, dynamic> json) {
    return TenantBasicData(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Sin nombre',
      slug: json['slug'] as String? ?? '',
      logoUrl: json['logo_url'] as String?,
    );
  }
}
