/// Modelo de datos para un Permiso
class PermissionModel {
  final String id;
  final String code;
  final String? name;
  final String? description;
  final String? module;
  final String? category;
  final String createdAt;

  PermissionModel({
    required this.id,
    required this.code,
    this.name,
    this.description,
    this.module,
    this.category,
    required this.createdAt,
  });

  factory PermissionModel.fromJson(Map<String, dynamic> json) {
    return PermissionModel(
      id: json['id'] as String,
      code: json['code'] as String,
      name: json['name'] as String? ?? json['code'] as String,
      description: json['description'] as String?,
      module: json['module'] as String?,
      category: json['category'] as String? ?? json['module'] as String?,
      createdAt:
          json['created_at'] as String? ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'description': description,
      'module': module,
      'category': category,
      'created_at': createdAt,
    };
  }
}

/// Request para asignar un permiso a un rol
class AssignPermissionRequest {
  final String permissionId;

  AssignPermissionRequest({
    required this.permissionId,
  });

  Map<String, dynamic> toJson() {
    return {
      'permission_id': permissionId,
    };
  }
}

/// Request para actualizar un permiso
class UpdatePermissionRequest {
  final String? name;
  final String? description;

  UpdatePermissionRequest({
    this.name,
    this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      if (name != null) 'name': name,
      if (description != null) 'description': description,
    };
  }
}
