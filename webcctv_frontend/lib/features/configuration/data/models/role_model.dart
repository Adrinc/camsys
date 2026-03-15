/// Modelo de datos para un Rol
class RoleModel {
  final String id;
  final String? tenantId;
  final String name;
  final String? description;
  final bool isSystem;
  final String createdAt;

  RoleModel({
    required this.id,
    this.tenantId,
    required this.name,
    this.description,
    required this.isSystem,
    required this.createdAt,
  });

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(
      id: json['id'] as String,
      tenantId: json['tenant_id'] as String?,
      name: json['name'] as String,
      description: json['description'] as String?,
      isSystem: json['is_system'] as bool? ?? false,
      createdAt: json['created_at'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tenant_id': tenantId,
      'name': name,
      'description': description,
      'is_system': isSystem,
      'created_at': createdAt,
    };
  }
}

/// Request para crear un rol
class CreateRoleRequest {
  final String name;
  final String? description;
  final bool isSystem;

  CreateRoleRequest({
    required this.name,
    this.description,
    this.isSystem = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      if (description != null) 'description': description,
      'is_system': isSystem,
    };
  }
}

/// Request para actualizar un rol
class UpdateRoleRequest {
  final String? name;
  final String? description;

  UpdateRoleRequest({
    this.name,
    this.description,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (name != null) json['name'] = name;
    if (description != null) json['description'] = description;
    return json;
  }
}
