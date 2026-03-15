/// Modelo de datos para un Modelo de IA
class AIModelModel {
  final String id;
  final String name;
  final String version;
  final String modelType; // weight_estimation, image_classification, etc.
  final String? description;
  final double? accuracyScore;
  final String? trainingDate;
  final bool isActive;
  final String? modelPath;
  final Map<String, dynamic>? parameters; // Parámetros del modelo
  final double? weightRangeMin;
  final double? weightRangeMax;
  final Map<String, dynamic>? breedCompatibility;
  final String? webhookUrl; // URL del webhook para llamar al modelo
  final String? promptTemplate; // Template del prompt
  final Map<String, dynamic>? requestParameters; // Parámetros adicionales de request
  final String createdAt;
  final String? updatedAt;

  AIModelModel({
    required this.id,
    required this.name,
    required this.version,
    required this.modelType,
    this.description,
    this.accuracyScore,
    this.trainingDate,
    required this.isActive,
    this.modelPath,
    this.parameters,
    this.weightRangeMin,
    this.weightRangeMax,
    this.breedCompatibility,
    this.webhookUrl,
    this.promptTemplate,
    this.requestParameters,
    required this.createdAt,
    this.updatedAt,
  });

  factory AIModelModel.fromJson(Map<String, dynamic> json) {
    return AIModelModel(
      id: json['id'] as String,
      name: json['name'] as String,
      version: json['version'] as String,
      modelType: json['model_type'] as String,
      description: json['description'] as String?,
      accuracyScore: json['accuracy_score'] != null
          ? (json['accuracy_score'] as num).toDouble()
          : null,
      trainingDate: json['training_date'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      modelPath: json['model_path'] as String?,
      parameters: json['parameters'] != null
          ? Map<String, dynamic>.from(json['parameters'] as Map)
          : null,
      weightRangeMin: json['weight_range_min'] != null
          ? (json['weight_range_min'] as num).toDouble()
          : null,
      weightRangeMax: json['weight_range_max'] != null
          ? (json['weight_range_max'] as num).toDouble()
          : null,
      breedCompatibility: json['breed_compatibility'] != null
          ? Map<String, dynamic>.from(json['breed_compatibility'] as Map)
          : null,
      webhookUrl: json['webhook_url'] as String?,
      promptTemplate: json['prompt_template'] as String?,
      requestParameters: json['request_parameters'] != null
          ? Map<String, dynamic>.from(json['request_parameters'] as Map)
          : null,
      createdAt: json['created_at'] as String,
      updatedAt: json['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'version': version,
      'model_type': modelType,
      'description': description,
      'accuracy_score': accuracyScore,
      'training_date': trainingDate,
      'is_active': isActive,
      'model_path': modelPath,
      'parameters': parameters,
      'weight_range_min': weightRangeMin,
      'weight_range_max': weightRangeMax,
      'breed_compatibility': breedCompatibility,
      'webhook_url': webhookUrl,
      'prompt_template': promptTemplate,
      'request_parameters': requestParameters,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

/// Request para crear un modelo de IA
class CreateAIModelRequest {
  final String name;
  final String version;
  final String modelType;
  final String? description;
  final double? accuracyScore;
  final String? trainingDate;
  final bool? isActive;
  final String? modelPath;
  final Map<String, dynamic>? parameters;
  final double? weightRangeMin;
  final double? weightRangeMax;
  final Map<String, dynamic>? breedCompatibility;
  final String? webhookUrl;
  final String? promptTemplate;
  final Map<String, dynamic>? requestParameters;

  CreateAIModelRequest({
    required this.name,
    required this.version,
    required this.modelType,
    this.description,
    this.accuracyScore,
    this.trainingDate,
    this.isActive,
    this.modelPath,
    this.parameters,
    this.weightRangeMin,
    this.weightRangeMax,
    this.breedCompatibility,
    this.webhookUrl,
    this.promptTemplate,
    this.requestParameters,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'name': name,
      'version': version,
      'model_type': modelType,
    };
    if (description != null) json['description'] = description;
    if (accuracyScore != null) json['accuracy_score'] = accuracyScore;
    if (trainingDate != null) json['training_date'] = trainingDate;
    if (isActive != null) json['is_active'] = isActive;
    if (modelPath != null) json['model_path'] = modelPath;
    if (parameters != null) json['parameters'] = parameters;
    if (weightRangeMin != null) json['weight_range_min'] = weightRangeMin;
    if (weightRangeMax != null) json['weight_range_max'] = weightRangeMax;
    if (breedCompatibility != null) json['breed_compatibility'] = breedCompatibility;
    if (webhookUrl != null) json['webhook_url'] = webhookUrl;
    if (promptTemplate != null) json['prompt_template'] = promptTemplate;
    if (requestParameters != null) json['request_parameters'] = requestParameters;
    return json;
  }
}

/// Request para actualizar un modelo de IA
class UpdateAIModelRequest {
  final String? name;
  final String? version;
  final String? modelType;
  final String? description;
  final double? accuracyScore;
  final String? trainingDate;
  final bool? isActive;
  final String? modelPath;
  final Map<String, dynamic>? parameters;
  final double? weightRangeMin;
  final double? weightRangeMax;
  final Map<String, dynamic>? breedCompatibility;
  final String? webhookUrl;
  final String? promptTemplate;
  final Map<String, dynamic>? requestParameters;

  UpdateAIModelRequest({
    this.name,
    this.version,
    this.modelType,
    this.description,
    this.accuracyScore,
    this.trainingDate,
    this.isActive,
    this.modelPath,
    this.parameters,
    this.weightRangeMin,
    this.weightRangeMax,
    this.breedCompatibility,
    this.webhookUrl,
    this.promptTemplate,
    this.requestParameters,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (name != null) json['name'] = name;
    if (version != null) json['version'] = version;
    if (modelType != null) json['model_type'] = modelType;
    if (description != null) json['description'] = description;
    if (accuracyScore != null) json['accuracy_score'] = accuracyScore;
    if (trainingDate != null) json['training_date'] = trainingDate;
    if (isActive != null) json['is_active'] = isActive;
    if (modelPath != null) json['model_path'] = modelPath;
    if (parameters != null) json['parameters'] = parameters;
    if (weightRangeMin != null) json['weight_range_min'] = weightRangeMin;
    if (weightRangeMax != null) json['weight_range_max'] = weightRangeMax;
    if (breedCompatibility != null) json['breed_compatibility'] = breedCompatibility;
    if (webhookUrl != null) json['webhook_url'] = webhookUrl;
    if (promptTemplate != null) json['prompt_template'] = promptTemplate;
    if (requestParameters != null) json['request_parameters'] = requestParameters;
    return json;
  }
}
