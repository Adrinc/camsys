/// Modelo de datos para una configuración de modelo de IA
class AIModelModel {
  final String id;
  final String tenantId;
  final String name;
  final String provider;
  final String modelName;
  final String? apiEndpoint;
  final String? apiVersion;
  final bool hasApiKey;
  final double? defaultTemperature;
  final int? defaultMaxTokens;
  final double? defaultTopP;
  final int? maxTokensPerRequest;
  final int? maxRequestsPerDay;
  final int? maxRequestsPerHour;
  final double? monthlyBudgetUsd;
  final bool isActive;
  final bool isDefault;
  final String? description;
  final Map<String, dynamic> capabilities;
  final Map<String, dynamic> settings;
  final String createdAt;
  final String updatedAt;

  const AIModelModel({
    required this.id,
    required this.tenantId,
    required this.name,
    required this.provider,
    required this.modelName,
    this.apiEndpoint,
    this.apiVersion,
    required this.hasApiKey,
    this.defaultTemperature,
    this.defaultMaxTokens,
    this.defaultTopP,
    this.maxTokensPerRequest,
    this.maxRequestsPerDay,
    this.maxRequestsPerHour,
    this.monthlyBudgetUsd,
    required this.isActive,
    required this.isDefault,
    this.description,
    required this.capabilities,
    required this.settings,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AIModelModel.fromJson(Map<String, dynamic> json) {
    return AIModelModel(
      id: json['id'] as String,
      tenantId: json['tenant_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      provider: json['provider'] as String? ?? '',
      modelName: json['model_name'] as String? ?? '',
      apiEndpoint: json['api_endpoint'] as String?,
      apiVersion: json['api_version'] as String?,
      hasApiKey: json['has_api_key'] as bool? ?? false,
      defaultTemperature: _toDouble(json['default_temperature']),
      defaultMaxTokens: _toInt(json['default_max_tokens']),
      defaultTopP: _toDouble(json['default_top_p']),
      maxTokensPerRequest: _toInt(json['max_tokens_per_request']),
      maxRequestsPerDay: _toInt(json['max_requests_per_day']),
      maxRequestsPerHour: _toInt(json['max_requests_per_hour']),
      monthlyBudgetUsd: _toDouble(json['monthly_budget_usd']),
      isActive: json['is_active'] as bool? ?? true,
      isDefault: json['is_default'] as bool? ?? false,
      description: json['description'] as String?,
      capabilities: json['capabilities'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['capabilities'] as Map)
          : <String, dynamic>{},
      settings: json['settings'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['settings'] as Map)
          : <String, dynamic>{},
      createdAt: json['created_at'] as String? ?? '',
      updatedAt: json['updated_at'] as String? ?? '',
    );
  }

  String? get systemPrompt {
    final value = settings['system_prompt'] ?? settings['systemPrompt'];
    return value is String && value.trim().isNotEmpty ? value : null;
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }
}

class CreateAIModelRequest {
  final String name;
  final String provider;
  final String modelName;
  final String? apiKeyEncrypted;
  final String? apiEndpoint;
  final String? apiVersion;
  final double? defaultTemperature;
  final int? defaultMaxTokens;
  final double? defaultTopP;
  final int? maxTokensPerRequest;
  final int? maxRequestsPerDay;
  final int? maxRequestsPerHour;
  final double? monthlyBudgetUsd;
  final String? description;
  final Map<String, dynamic>? capabilities;
  final Map<String, dynamic>? settings;
  final bool? isActive;
  final bool? isDefault;

  const CreateAIModelRequest({
    required this.name,
    required this.provider,
    required this.modelName,
    this.apiKeyEncrypted,
    this.apiEndpoint,
    this.apiVersion,
    this.defaultTemperature,
    this.defaultMaxTokens,
    this.defaultTopP,
    this.maxTokensPerRequest,
    this.maxRequestsPerDay,
    this.maxRequestsPerHour,
    this.monthlyBudgetUsd,
    this.description,
    this.capabilities,
    this.settings,
    this.isActive,
    this.isDefault,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'name': name,
      'provider': provider,
      'model_name': modelName,
    };
    if (apiKeyEncrypted != null) json['api_key_encrypted'] = apiKeyEncrypted;
    if (apiEndpoint != null) json['api_endpoint'] = apiEndpoint;
    if (apiVersion != null) json['api_version'] = apiVersion;
    if (defaultTemperature != null) {
      json['default_temperature'] = defaultTemperature;
    }
    if (defaultMaxTokens != null) {
      json['default_max_tokens'] = defaultMaxTokens;
    }
    if (defaultTopP != null) {
      json['default_top_p'] = defaultTopP;
    }
    if (maxTokensPerRequest != null) {
      json['max_tokens_per_request'] = maxTokensPerRequest;
    }
    if (maxRequestsPerDay != null) {
      json['max_requests_per_day'] = maxRequestsPerDay;
    }
    if (maxRequestsPerHour != null) {
      json['max_requests_per_hour'] = maxRequestsPerHour;
    }
    if (monthlyBudgetUsd != null) {
      json['monthly_budget_usd'] = monthlyBudgetUsd;
    }
    if (description != null) {
      json['description'] = description;
    }
    if (capabilities != null) {
      json['capabilities'] = capabilities;
    }
    if (settings != null) {
      json['settings'] = settings;
    }
    if (isActive != null) {
      json['is_active'] = isActive;
    }
    if (isDefault != null) {
      json['is_default'] = isDefault;
    }
    return json;
  }
}

class UpdateAIModelRequest extends CreateAIModelRequest {
  const UpdateAIModelRequest({
    required super.name,
    required super.provider,
    required super.modelName,
    super.apiKeyEncrypted,
    super.apiEndpoint,
    super.apiVersion,
    super.defaultTemperature,
    super.defaultMaxTokens,
    super.defaultTopP,
    super.maxTokensPerRequest,
    super.maxRequestsPerDay,
    super.maxRequestsPerHour,
    super.monthlyBudgetUsd,
    super.description,
    super.capabilities,
    super.settings,
    super.isActive,
    super.isDefault,
  });
}
