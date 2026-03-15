import 'package:flutter/material.dart';

/// Modelo para representar un módulo del menú dinámico
class MenuModule {
  final String id;
  final String? parentId;
  final String moduleKey;
  final String label;
  final String iconName;
  final IconData icon;
  final String route;
  final int orderIndex;
  final bool isActive;
  final String? requiredPermission;
  final String? description;
  final List<MenuModule>? children;

  MenuModule({
    required this.id,
    this.parentId,
    required this.moduleKey,
    required this.label,
    required this.iconName,
    required this.route,
    required this.orderIndex,
    this.isActive = true,
    this.requiredPermission,
    this.description,
    this.children,
  }) : icon = _getIconFromName(iconName);

  /// Obtiene el icono desde el nombre
  static IconData _getIconFromName(String iconName) {
    switch (iconName) {
      case 'dashboard':
        return Icons.dashboard;
      case 'people':
        return Icons.people;
      case 'settings':
        return Icons.settings;
      case 'folder':
        return Icons.folder;
      case 'description':
        return Icons.description;
      case 'calendar_today':
        return Icons.calendar_today;
      case 'build':
        return Icons.build;
      case 'receipt':
        return Icons.receipt;
      case 'inventory':
        return Icons.inventory;
      case 'badge':
        return Icons.badge;
      case 'account_balance':
        return Icons.account_balance;
      case 'group':
        return Icons.group;
      case 'security':
        return Icons.security;
      case 'admin_panel_settings':
        return Icons.admin_panel_settings;
      case 'palette':
        return Icons.palette;
      case 'menu':
        return Icons.menu;
      case 'settings_applications':
        return Icons.settings_applications;
      case 'perm_media':
        return Icons.perm_media;
      case 'videocam':
        return Icons.videocam;
      case 'camera_alt':
        return Icons.camera_alt;
      case 'assignment':
        return Icons.assignment;
      case 'payment':
        return Icons.payment;
      case 'inventory_2':
        return Icons.inventory_2;
      case 'support_agent':
        return Icons.support_agent;
      case 'policy':
        return Icons.policy;
      case 'business':
        return Icons.business;
      case 'home':
        return Icons.home;
      case 'location_on':
        return Icons.location_on;
      case 'analytics':
        return Icons.analytics;
      case 'notifications':
        return Icons.notifications;
      case 'help':
        return Icons.help;
      case 'info':
        return Icons.info;
      case 'edit':
        return Icons.edit;
      case 'delete':
        return Icons.delete;
      case 'add':
        return Icons.add;
      case 'save':
        return Icons.save;
      case 'close':
        return Icons.close;
      case 'search':
        return Icons.search;
      case 'filter_list':
        return Icons.filter_list;
      case 'refresh':
        return Icons.refresh;
      case 'download':
        return Icons.download;
      case 'upload':
        return Icons.upload;
      case 'lock':
        return Icons.lock;
      case 'lock_open':
        return Icons.lock_open;
      case 'verified_user':
        return Icons.verified_user;
      case 'person_add':
        return Icons.person_add;
      case 'person_remove':
        return Icons.person_remove;
      case 'shield':
        return Icons.shield;
      case 'vpn_key':
        return Icons.vpn_key;
      case 'rule':
        return Icons.rule;
      case 'rule_folder':
        return Icons.rule_folder;
      default:
        return Icons.folder;
    }
  }

  /// Crea una instancia desde JSON
  factory MenuModule.fromJson(Map<String, dynamic> json) {
    final childrenJson = json['children'] as List<dynamic>?;
    final children = childrenJson
        ?.map((child) => MenuModule.fromJson(child as Map<String, dynamic>))
        .toList();

    return MenuModule(
      id: json['id'] ?? json['module_id'] ?? '',
      parentId: json['parent_id'],
      moduleKey: json['module_key'] ?? '',
      label: json['label'] ?? '',
      iconName: json['icon'] ?? json['icon_name'] ?? 'folder',
      route: json['route'] ?? '/',
      orderIndex: json['order_index'] ?? 0,
      isActive: json['is_active'] ?? true,
      requiredPermission:
          json['requires_permission'] ?? json['required_permission'],
      description: json['description'],
      children: children,
    );
  }

  /// Convierte a JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'module_id': id,
      'parent_id': parentId,
      'module_key': moduleKey,
      'label': label,
      'icon': iconName,
      'icon_name': iconName,
      'route': route,
      'order_index': orderIndex,
      'is_active': isActive,
      'requires_permission': requiredPermission,
      'required_permission': requiredPermission,
      'description': description,
      if (children != null)
        'children': children!.map((child) => child.toJson()).toList(),
    };
  }

  /// Crea una copia con valores modificados
  MenuModule copyWith({
    String? id,
    String? parentId,
    String? moduleKey,
    String? label,
    String? iconName,
    String? route,
    int? orderIndex,
    bool? isActive,
    String? requiredPermission,
    String? description,
    List<MenuModule>? children,
  }) {
    return MenuModule(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      moduleKey: moduleKey ?? this.moduleKey,
      label: label ?? this.label,
      iconName: iconName ?? this.iconName,
      route: route ?? this.route,
      orderIndex: orderIndex ?? this.orderIndex,
      isActive: isActive ?? this.isActive,
      requiredPermission: requiredPermission ?? this.requiredPermission,
      description: description ?? this.description,
      children: children ?? this.children,
    );
  }
}

/// Request para crear un módulo del menú
class CreateMenuModuleRequest {
  final String? parentId;
  final String moduleKey;
  final String label;
  final String icon;
  final String route;
  final int orderIndex;
  final bool isActive;
  final String? requiredPermission;
  final String? description;

  CreateMenuModuleRequest({
    this.parentId,
    required this.moduleKey,
    required this.label,
    required this.icon,
    required this.route,
    this.orderIndex = 0,
    this.isActive = true,
    this.requiredPermission,
    this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      if (parentId != null) 'parent_id': parentId,
      'module_key': moduleKey,
      'label': label,
      'icon': icon,
      'route': route,
      'order_index': orderIndex,
      'is_active': isActive,
      if (requiredPermission != null) 'requires_permission': requiredPermission,
      if (description != null) 'description': description,
    };
  }
}

/// Request para actualizar un módulo del menú
class UpdateMenuModuleRequest {
  final String? parentId;
  final String? moduleKey;
  final String? label;
  final String? icon;
  final String? route;
  final int? orderIndex;
  final bool? isActive;
  final String? requiredPermission;
  final String? description;

  UpdateMenuModuleRequest({
    this.parentId,
    this.moduleKey,
    this.label,
    this.icon,
    this.route,
    this.orderIndex,
    this.isActive,
    this.requiredPermission,
    this.description,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (parentId != null) json['parent_id'] = parentId;
    if (moduleKey != null) json['module_key'] = moduleKey;
    if (label != null) json['label'] = label;
    if (icon != null) json['icon'] = icon;
    if (route != null) json['route'] = route;
    if (orderIndex != null) json['order_index'] = orderIndex;
    if (isActive != null) json['is_active'] = isActive;
    if (requiredPermission != null) {
      json['requires_permission'] = requiredPermission;
    }
    if (description != null) json['description'] = description;
    return json;
  }
}
