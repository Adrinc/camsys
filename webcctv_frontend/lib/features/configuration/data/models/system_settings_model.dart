/// Modelo de configuración del sistema
class SystemSettingsModel {
  final String id;
  final String key;
  final String value;
  final String? description;
  final String category; // 'general', 'maintenance', 'backup', 'security', 'database'
  final DateTime createdAt;
  final DateTime? updatedAt;

  SystemSettingsModel({
    required this.id,
    required this.key,
    required this.value,
    this.description,
    required this.category,
    required this.createdAt,
    this.updatedAt,
  });

  /// Crea un SystemSettingsModel desde JSON
  factory SystemSettingsModel.fromJson(Map<String, dynamic> json) {
    return SystemSettingsModel(
      id: json['id'] as String,
      key: json['key'] as String,
      value: json['value'] as String,
      description: json['description'] as String?,
      category: json['category'] as String? ?? 'general',
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  /// Convierte un SystemSettingsModel a JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'key': key,
      'value': value,
      'description': description,
      'category': category,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  /// Crea una copia del modelo con valores modificados
  SystemSettingsModel copyWith({
    String? id,
    String? key,
    String? value,
    String? description,
    String? category,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SystemSettingsModel(
      id: id ?? this.id,
      key: key ?? this.key,
      value: value ?? this.value,
      description: description ?? this.description,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Request para actualizar configuración del sistema
class UpdateSystemSettingsRequest {
  final String value;
  final String? description;

  UpdateSystemSettingsRequest({
    required this.value,
    this.description,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{'value': value};
    if (description != null) json['description'] = description;
    return json;
  }
}

/// Categorías de configuración del sistema
enum SystemSettingsCategory {
  general('general', 'General'),
  maintenance('maintenance', 'Mantenimiento'),
  backup('backup', 'Respaldo'),
  security('security', 'Seguridad'),
  database('database', 'Base de Datos'),
  logs('logs', 'Logs y Auditoría');

  final String value;
  final String label;

  const SystemSettingsCategory(this.value, this.label);
}
