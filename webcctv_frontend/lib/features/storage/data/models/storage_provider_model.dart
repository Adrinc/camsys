/// Modelo de datos para un Storage Provider
class StorageProviderModel {
  final String id;
  final String name;
  final String code; // pocketbase, minio, cloudinary, aws_s3, google_cloud
  final String? description;
  final bool isActive;
  final bool isConnected;
  final bool isDefault;
  final Map<String, dynamic>? configuration; // JSON con configuraciones específicas
  final Map<String, dynamic>? statistics; // Estadísticas de uso
  final int configCount; // Número de configuraciones
  final String createdAt;
  final String updatedAt;

  StorageProviderModel({
    required this.id,
    required this.name,
    required this.code,
    this.description,
    required this.isActive,
    required this.isConnected,
    required this.isDefault,
    this.configuration,
    this.statistics,
    required this.configCount,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StorageProviderModel.fromJson(Map<String, dynamic> json) {
    return StorageProviderModel(
      id: json['id'] as String,
      name: json['name'] as String,
      code: json['code'] as String,
      description: json['description'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      isConnected: json['is_connected'] as bool? ?? false,
      isDefault: json['is_default'] as bool? ?? false,
      configuration: json['configuration'] != null
          ? Map<String, dynamic>.from(json['configuration'] as Map)
          : null,
      statistics: json['statistics'] != null
          ? Map<String, dynamic>.from(json['statistics'] as Map)
          : null,
      configCount: json['config_count'] as int? ?? 0,
      createdAt: json['created_at'] as String,
      updatedAt: json['updated_at'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'description': description,
      'is_active': isActive,
      'is_connected': isConnected,
      'is_default': isDefault,
      'configuration': configuration,
      'statistics': statistics,
      'config_count': configCount,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

/// Modelo de datos para una configuración específica de storage
class StorageConfigurationModel {
  final String id;
  final String providerId;
  final String name;
  final String? description;
  final Map<String, dynamic> settings; // Configuración específica del proveedor
  final bool isActive;
  final bool isDefault;
  final String createdAt;
  final String updatedAt;

  StorageConfigurationModel({
    required this.id,
    required this.providerId,
    required this.name,
    this.description,
    required this.settings,
    required this.isActive,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StorageConfigurationModel.fromJson(Map<String, dynamic> json) {
    return StorageConfigurationModel(
      id: json['id'] as String,
      providerId: json['provider_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      settings: Map<String, dynamic>.from(
        json['settings'] as Map? ?? {},
      ),
      isActive: json['is_active'] as bool? ?? true,
      isDefault: json['is_default'] as bool? ?? false,
      createdAt: json['created_at'] as String,
      updatedAt: json['updated_at'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'provider_id': providerId,
      'name': name,
      'description': description,
      'settings': settings,
      'is_active': isActive,
      'is_default': isDefault,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

/// Request para crear/actualizar un storage provider
class CreateStorageProviderRequest {
  final String name;
  final String code;
  final String? description;
  final bool? isActive;
  final Map<String, dynamic>? configuration;

  CreateStorageProviderRequest({
    required this.name,
    required this.code,
    this.description,
    this.isActive,
    this.configuration,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'name': name,
      'code': code,
    };
    if (description != null) json['description'] = description;
    if (isActive != null) json['is_active'] = isActive;
    if (configuration != null) json['configuration'] = configuration;
    return json;
  }
}

/// Request para crear/actualizar una configuración de storage
class CreateStorageConfigurationRequest {
  final String providerId;
  final String name;
  final String? description;
  final Map<String, dynamic> settings;
  final bool? isActive;
  final bool? isDefault;

  CreateStorageConfigurationRequest({
    required this.providerId,
    required this.name,
    this.description,
    required this.settings,
    this.isActive,
    this.isDefault,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'provider_id': providerId,
      'name': name,
      'settings': settings,
    };
    if (description != null) json['description'] = description;
    if (isActive != null) json['is_active'] = isActive;
    if (isDefault != null) json['is_default'] = isDefault;
    return json;
  }
}
