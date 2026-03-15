/// Tipos de licencia
enum LicenseType {
  enterprise,
  standard,
  professional,
  cameraChannel,
  lprChannel,
  tpvChannel,
  analytics,
  integration,
  other,
}

extension LicenseTypeExtension on LicenseType {
  String get value {
    switch (this) {
      case LicenseType.enterprise:
        return 'enterprise';
      case LicenseType.standard:
        return 'standard';
      case LicenseType.professional:
        return 'professional';
      case LicenseType.cameraChannel:
        return 'camera_channel';
      case LicenseType.lprChannel:
        return 'lpr_channel';
      case LicenseType.tpvChannel:
        return 'tpv_channel';
      case LicenseType.analytics:
        return 'analytics';
      case LicenseType.integration:
        return 'integration';
      case LicenseType.other:
        return 'other';
    }
  }

  String get displayName {
    switch (this) {
      case LicenseType.enterprise:
        return 'Enterprise';
      case LicenseType.standard:
        return 'Standard';
      case LicenseType.professional:
        return 'Professional';
      case LicenseType.cameraChannel:
        return 'Canales de Cámara';
      case LicenseType.lprChannel:
        return 'Canales LPR';
      case LicenseType.tpvChannel:
        return 'Canales TPV';
      case LicenseType.analytics:
        return 'Analíticas';
      case LicenseType.integration:
        return 'Integración';
      case LicenseType.other:
        return 'Otro';
    }
  }

  static LicenseType fromString(String? value) {
    switch (value) {
      case 'enterprise':
        return LicenseType.enterprise;
      case 'standard':
        return LicenseType.standard;
      case 'professional':
        return LicenseType.professional;
      case 'camera_channel':
        return LicenseType.cameraChannel;
      case 'lpr_channel':
        return LicenseType.lprChannel;
      case 'tpv_channel':
        return LicenseType.tpvChannel;
      case 'analytics':
        return LicenseType.analytics;
      case 'integration':
        return LicenseType.integration;
      default:
        return LicenseType.other;
    }
  }
}

/// Modelo para licencias de NVR
class NvrLicenseModel {
  final String id;
  final String tenantId;
  final String nvrServerId;
  final String? licenseKey;
  final LicenseType licenseType;
  final String? edition;
  final int totalLicenses;
  final int usedLicenses;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final bool isPerpetual;
  final bool isActive;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  // Campos relacionados
  final String? nvrName;

  NvrLicenseModel({
    required this.id,
    required this.tenantId,
    required this.nvrServerId,
    this.licenseKey,
    required this.licenseType,
    this.edition,
    this.totalLicenses = 0,
    this.usedLicenses = 0,
    this.issueDate,
    this.expiryDate,
    this.isPerpetual = false,
    this.isActive = true,
    this.metadata,
    required this.createdAt,
    required this.updatedAt,
    this.nvrName,
  });

  factory NvrLicenseModel.fromJson(Map<String, dynamic> json) {
    return NvrLicenseModel(
      id: json['id'] ?? '',
      tenantId: json['tenant_id'] ?? '',
      nvrServerId: json['nvr_server_id'] ?? '',
      licenseKey: json['license_key'],
      licenseType: LicenseTypeExtension.fromString(json['license_type']),
      edition: json['edition'],
      totalLicenses: json['total_licenses'] ?? 0,
      usedLicenses: json['used_licenses'] ?? 0,
      issueDate: json['issue_date'] != null 
          ? DateTime.tryParse(json['issue_date']) 
          : null,
      expiryDate: json['expiry_date'] != null 
          ? DateTime.tryParse(json['expiry_date']) 
          : null,
      isPerpetual: json['is_perpetual'] ?? false,
      isActive: json['is_active'] ?? true,
      metadata: json['metadata'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '') ?? DateTime.now(),
      nvrName: json['nvr_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tenant_id': tenantId,
      'nvr_server_id': nvrServerId,
      'license_key': licenseKey,
      'license_type': licenseType.value,
      'edition': edition,
      'total_licenses': totalLicenses,
      'used_licenses': usedLicenses,
      'issue_date': issueDate?.toIso8601String(),
      'expiry_date': expiryDate?.toIso8601String(),
      'is_perpetual': isPerpetual,
      'is_active': isActive,
      'metadata': metadata,
    };
  }

  /// Licencias disponibles
  int get availableLicenses => totalLicenses - usedLicenses;

  /// Porcentaje de uso
  double get usagePercentage {
    if (totalLicenses == 0) return 0;
    return usedLicenses / totalLicenses * 100;
  }

  /// Días restantes hasta expiración
  int? get daysUntilExpiry {
    if (isPerpetual || expiryDate == null) return null;
    return expiryDate!.difference(DateTime.now()).inDays;
  }

  /// Estado de expiración
  bool get isExpired {
    if (isPerpetual) return false;
    if (expiryDate == null) return false;
    return expiryDate!.isBefore(DateTime.now());
  }

  /// A punto de expirar (dentro de 30 días)
  bool get isExpiringSoon {
    if (isPerpetual) return false;
    final days = daysUntilExpiry;
    if (days == null) return false;
    return days > 0 && days <= 30;
  }

  /// Color del estado de la licencia
  String get statusColor {
    if (!isActive) return 'grey';
    if (isExpired) return 'red';
    if (isExpiringSoon) return 'orange';
    if (usagePercentage > 90) return 'yellow';
    return 'green';
  }

  NvrLicenseModel copyWith({
    String? id,
    String? tenantId,
    String? nvrServerId,
    String? licenseKey,
    LicenseType? licenseType,
    String? edition,
    int? totalLicenses,
    int? usedLicenses,
    DateTime? issueDate,
    DateTime? expiryDate,
    bool? isPerpetual,
    bool? isActive,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? nvrName,
  }) {
    return NvrLicenseModel(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      nvrServerId: nvrServerId ?? this.nvrServerId,
      licenseKey: licenseKey ?? this.licenseKey,
      licenseType: licenseType ?? this.licenseType,
      edition: edition ?? this.edition,
      totalLicenses: totalLicenses ?? this.totalLicenses,
      usedLicenses: usedLicenses ?? this.usedLicenses,
      issueDate: issueDate ?? this.issueDate,
      expiryDate: expiryDate ?? this.expiryDate,
      isPerpetual: isPerpetual ?? this.isPerpetual,
      isActive: isActive ?? this.isActive,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      nvrName: nvrName ?? this.nvrName,
    );
  }
}

/// Historial de cambios en licencias
class NvrLicenseHistoryModel {
  final String id;
  final String tenantId;
  final String nvrLicenseId;
  final String nvrServerId;
  final String changeType;
  final String? fieldChanged;
  final String? oldValue;
  final String? newValue;
  final String? description;
  final DateTime changedAt;
  final String? changedById;
  final String? changedByName;

  NvrLicenseHistoryModel({
    required this.id,
    required this.tenantId,
    required this.nvrLicenseId,
    required this.nvrServerId,
    required this.changeType,
    this.fieldChanged,
    this.oldValue,
    this.newValue,
    this.description,
    required this.changedAt,
    this.changedById,
    this.changedByName,
  });

  factory NvrLicenseHistoryModel.fromJson(Map<String, dynamic> json) {
    return NvrLicenseHistoryModel(
      id: json['id'] ?? '',
      tenantId: json['tenant_id'] ?? '',
      nvrLicenseId: json['nvr_license_id'] ?? '',
      nvrServerId: json['nvr_server_id'] ?? '',
      changeType: json['change_type'] ?? '',
      fieldChanged: json['field_changed'],
      oldValue: json['old_value'],
      newValue: json['new_value'],
      description: json['description'],
      changedAt: DateTime.tryParse(json['changed_at'] ?? '') ?? DateTime.now(),
      changedById: json['changed_by'],
      changedByName: json['changed_by_name'],
    );
  }

  /// Nombre legible del tipo de cambio
  String get changeTypeDisplayName {
    switch (changeType) {
      case 'created':
        return 'Creada';
      case 'updated':
        return 'Actualizada';
      case 'renewed':
        return 'Renovada';
      case 'expired':
        return 'Expirada';
      case 'activated':
        return 'Activada';
      case 'deactivated':
        return 'Desactivada';
      case 'revoked':
        return 'Revocada';
      default:
        return changeType;
    }
  }
}

/// Estadísticas de licencias
class LicenseStatsModel {
  final int totalLicenses;
  final int activeLicenses;
  final int perpetualLicenses;
  final int expiredLicenses;
  final int totalLicenseCount;
  final int usedLicenseCount;

  LicenseStatsModel({
    this.totalLicenses = 0,
    this.activeLicenses = 0,
    this.perpetualLicenses = 0,
    this.expiredLicenses = 0,
    this.totalLicenseCount = 0,
    this.usedLicenseCount = 0,
  });

  factory LicenseStatsModel.fromJson(Map<String, dynamic> json) {
    return LicenseStatsModel(
      totalLicenses: json['total_licenses'] ?? 0,
      activeLicenses: json['active_licenses'] ?? 0,
      perpetualLicenses: json['perpetual_licenses'] ?? 0,
      expiredLicenses: json['expired_licenses'] ?? 0,
      totalLicenseCount: json['total_license_count'] ?? 0,
      usedLicenseCount: json['used_license_count'] ?? 0,
    );
  }

  int get availableLicenseCount => totalLicenseCount - usedLicenseCount;

  double get usagePercentage {
    if (totalLicenseCount == 0) return 0;
    return usedLicenseCount / totalLicenseCount * 100;
  }
}
