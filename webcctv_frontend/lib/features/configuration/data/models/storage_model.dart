class StorageProviderModel {
  final int id;
  final String providerName;
  final String displayName;
  final String? description;
  final String providerType;
  final bool isActive;
  final bool supportsCollections;
  final Map<String, dynamic>? configurationSchema;

  StorageProviderModel({
    required this.id,
    required this.providerName,
    required this.displayName,
    this.description,
    required this.providerType,
    required this.isActive,
    required this.supportsCollections,
    this.configurationSchema,
  });

  factory StorageProviderModel.fromJson(Map<String, dynamic> json) {
    return StorageProviderModel(
      id: json['id'],
      providerName: json['provider_name'],
      displayName: json['display_name'],
      description: json['description'],
      providerType: json['provider_type'],
      isActive: json['is_active'] ?? true,
      supportsCollections: json['supports_collections'] ?? true,
      configurationSchema: json['configuration_schema'],
    );
  }
}

class StorageConfigurationModel {
  final String id;
  final String tenantId;
  final int providerId;
  final String providerName;
  final String providerDisplayName;
  final String configName;
  final bool isDefault;
  final bool isActive;
  final String? host;
  final int? port;
  final String? databaseName;
  final String? username;
  final String? passwordText;
  final String? apiKey;
  final String? secretKey;
  final String? baseUrl;
  final String? bucketName;
  final String? region;
  final String? projectId;
  final Map<String, dynamic> additionalConfig;
  final Map<String, dynamic> moduleMappings;

  StorageConfigurationModel({
    required this.id,
    required this.tenantId,
    required this.providerId,
    required this.providerName,
    required this.providerDisplayName,
    required this.configName,
    required this.isDefault,
    required this.isActive,
    this.host,
    this.port,
    this.databaseName,
    this.username,
    this.passwordText,
    this.apiKey,
    this.secretKey,
    this.baseUrl,
    this.bucketName,
    this.region,
    this.projectId,
    required this.additionalConfig,
    required this.moduleMappings,
  });

  factory StorageConfigurationModel.fromJson(Map<String, dynamic> json) {
    return StorageConfigurationModel(
      id: json['id'],
      tenantId: json['tenant_id'],
      providerId: json['provider_id'],
      providerName: json['provider_name'] ?? '',
      providerDisplayName: json['provider_display_name'] ?? '',
      configName: json['config_name'],
      isDefault: json['is_default'] ?? false,
      isActive: json['is_active'] ?? true,
      host: json['host'],
      port: json['port'],
      databaseName: json['database_name'],
      username: json['username'],
      passwordText: json['password_text'],
      apiKey: json['api_key'],
      secretKey: json['secret_key'],
      baseUrl: json['base_url'],
      bucketName: json['bucket_name'],
      region: json['region'],
      projectId: json['project_id'],
      additionalConfig: json['additional_config'] ?? {},
      moduleMappings: json['module_mappings'] ?? {},
    );
  }
}
