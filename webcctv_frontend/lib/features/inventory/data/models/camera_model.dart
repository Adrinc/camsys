/// Tipos de cámara soportados
enum CameraType {
  microDome,
  dome,
  dome360,
  ptz,
  bullet,
  box,
  fisheye,
  multisensor,
  thermal,
  encoder,
  other,
}

extension CameraTypeExtension on CameraType {
  String get value {
    switch (this) {
      case CameraType.microDome:
        return 'micro_dome';
      case CameraType.dome:
        return 'dome';
      case CameraType.dome360:
        return 'dome_360';
      case CameraType.ptz:
        return 'ptz';
      case CameraType.bullet:
        return 'bullet';
      case CameraType.box:
        return 'box';
      case CameraType.fisheye:
        return 'fisheye';
      case CameraType.multisensor:
        return 'multisensor';
      case CameraType.thermal:
        return 'thermal';
      case CameraType.encoder:
        return 'encoder';
      case CameraType.other:
        return 'other';
    }
  }

  String get displayName {
    switch (this) {
      case CameraType.microDome:
        return 'Micro Domo';
      case CameraType.dome:
        return 'Domo';
      case CameraType.dome360:
        return 'Domo 360';
      case CameraType.ptz:
        return 'PTZ';
      case CameraType.bullet:
        return 'Bala';
      case CameraType.box:
        return 'Box';
      case CameraType.fisheye:
        return 'Fisheye';
      case CameraType.multisensor:
        return 'Multisensor';
      case CameraType.thermal:
        return 'Térmica';
      case CameraType.encoder:
        return 'Encoder';
      case CameraType.other:
        return 'Otro';
    }
  }

  static CameraType fromString(String? value) {
    switch (value) {
      case 'micro_dome':
        return CameraType.microDome;
      case 'dome':
        return CameraType.dome;
      case 'dome_360':
        return CameraType.dome360;
      case 'ptz':
        return CameraType.ptz;
      case 'bullet':
        return CameraType.bullet;
      case 'box':
        return CameraType.box;
      case 'fisheye':
        return CameraType.fisheye;
      case 'multisensor':
        return CameraType.multisensor;
      case 'thermal':
        return CameraType.thermal;
      case 'encoder':
        return CameraType.encoder;
      default:
        return CameraType.other;
    }
  }
}

/// Modelo para cámaras
class CameraModel {
  final String id;
  final String tenantId;
  final String? nvrServerId;
  final String? siteId;
  final String? areaId;
  final String? modelId;
  final int? consecutive;
  final String name;
  final String? code;
  final CameraType cameraType;
  final String? cameraModelName;
  final String? generation;
  final String? ipAddress;
  final String? macAddress;
  final String? resolution;
  final double? megapixels;
  final int? ips;
  final int? bitrateKbps;
  final int? quality;
  final String? firmwareVersion;
  final String? serialNumber;
  final String? area;
  final String? zone;
  final String? locationDescription;
  final String? project;
  final bool hasCounting;
  final bool countingEnabled;
  final String status;
  final DateTime? installationDate;
  final DateTime? warrantyExpiryDate;
  final Map<String, dynamic>? specifications;
  final Map<String, dynamic>? analyticsConfig;
  final Map<String, dynamic>? metadata;
  final String? notes;
  final String? comments;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  // Campos relacionados
  final String? nvrName;
  final String? nvrIp;
  final String? modelName;
  final String? brandName;
  final String? brandLogo;
  final String? siteName;
  final String? areaName;

  CameraModel({
    required this.id,
    required this.tenantId,
    this.nvrServerId,
    this.siteId,
    this.areaId,
    this.modelId,
    this.consecutive,
    required this.name,
    this.code,
    this.cameraType = CameraType.dome,
    this.cameraModelName,
    this.generation,
    this.ipAddress,
    this.macAddress,
    this.resolution,
    this.megapixels,
    this.ips,
    this.bitrateKbps,
    this.quality,
    this.firmwareVersion,
    this.serialNumber,
    this.area,
    this.zone,
    this.locationDescription,
    this.project,
    this.hasCounting = false,
    this.countingEnabled = false,
    this.status = 'active',
    this.installationDate,
    this.warrantyExpiryDate,
    this.specifications,
    this.analyticsConfig,
    this.metadata,
    this.notes,
    this.comments,
    required this.createdAt,
    required this.updatedAt,
    this.nvrName,
    this.nvrIp,
    this.modelName,
    this.brandName,
    this.brandLogo,
    this.siteName,
    this.areaName,
  });

  factory CameraModel.fromJson(Map<String, dynamic> json) {
    return CameraModel(
      id: json['id'] ?? '',
      tenantId: json['tenant_id'] ?? '',
      nvrServerId: json['nvr_server_id'],
      siteId: json['site_id'],
      areaId: json['area_id'],
      modelId: json['model_id'],
      consecutive: json['consecutive'],
      name: json['name'] ?? '',
      code: json['code'],
      cameraType: CameraTypeExtension.fromString(json['camera_type']),
      cameraModelName: json['camera_model_name'],
      generation: json['generation'],
      ipAddress: json['ip_address'],
      macAddress: json['mac_address'],
      resolution: json['resolution'],
      megapixels: json['megapixels']?.toDouble(),
      ips: json['ips'],
      bitrateKbps: json['bitrate_kbps'],
      quality: json['quality'],
      firmwareVersion: json['firmware_version'],
      serialNumber: json['serial_number'],
      area: json['area'],
      zone: json['zone'],
      locationDescription: json['location_description'],
      project: json['project'],
      hasCounting: json['has_counting'] ?? false,
      countingEnabled: json['counting_enabled'] ?? false,
      status: json['status'] ?? 'active',
      installationDate: json['installation_date'] != null 
          ? DateTime.tryParse(json['installation_date']) 
          : null,
      warrantyExpiryDate: json['warranty_expiry_date'] != null 
          ? DateTime.tryParse(json['warranty_expiry_date']) 
          : null,
      specifications: json['specifications'],
      analyticsConfig: json['analytics_config'],
      metadata: json['metadata'],
      notes: json['notes'],
      comments: json['comments'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '') ?? DateTime.now(),
      nvrName: json['nvr_name'],
      nvrIp: json['nvr_ip'],
      modelName: json['model_name'],
      brandName: json['brand_name'],
      brandLogo: json['brand_logo'],
      siteName: json['site_name'],
      areaName: json['area_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tenant_id': tenantId,
      'nvr_server_id': nvrServerId,
      'site_id': siteId,
      'area_id': areaId,
      'model_id': modelId,
      'consecutive': consecutive,
      'name': name,
      'code': code,
      'camera_type': cameraType.value,
      'camera_model_name': cameraModelName,
      'generation': generation,
      'ip_address': ipAddress,
      'mac_address': macAddress,
      'resolution': resolution,
      'megapixels': megapixels,
      'ips': ips,
      'bitrate_kbps': bitrateKbps,
      'quality': quality,
      'firmware_version': firmwareVersion,
      'serial_number': serialNumber,
      'area': area,
      'zone': zone,
      'location_description': locationDescription,
      'project': project,
      'has_counting': hasCounting,
      'counting_enabled': countingEnabled,
      'status': status,
      'installation_date': installationDate?.toIso8601String(),
      'warranty_expiry_date': warrantyExpiryDate?.toIso8601String(),
      'specifications': specifications,
      'analytics_config': analyticsConfig,
      'metadata': metadata,
      'notes': notes,
      'comments': comments,
    };
  }

  /// Estado de la garantía
  bool get isUnderWarranty {
    if (warrantyExpiryDate == null) return false;
    return warrantyExpiryDate!.isAfter(DateTime.now());
  }

  /// Color del estado
  String get statusColor {
    switch (status) {
      case 'active':
        return 'green';
      case 'inactive':
        return 'grey';
      case 'faulty':
        return 'red';
      case 'under_maintenance':
        return 'orange';
      case 'retired':
        return 'grey';
      default:
        return 'grey';
    }
  }

  /// Bitrate formateado
  String get formattedBitrate {
    if (bitrateKbps == null) return 'N/A';
    if (bitrateKbps! >= 1000) {
      return '${(bitrateKbps! / 1000).toStringAsFixed(1)} Mbps';
    }
    return '$bitrateKbps kbps';
  }

  CameraModel copyWith({
    String? id,
    String? tenantId,
    String? nvrServerId,
    String? siteId,
    String? areaId,
    String? modelId,
    int? consecutive,
    String? name,
    String? code,
    CameraType? cameraType,
    String? cameraModelName,
    String? generation,
    String? ipAddress,
    String? macAddress,
    String? resolution,
    double? megapixels,
    int? ips,
    int? bitrateKbps,
    int? quality,
    String? firmwareVersion,
    String? serialNumber,
    String? area,
    String? zone,
    String? locationDescription,
    String? project,
    bool? hasCounting,
    bool? countingEnabled,
    String? status,
    DateTime? installationDate,
    DateTime? warrantyExpiryDate,
    Map<String, dynamic>? specifications,
    Map<String, dynamic>? analyticsConfig,
    Map<String, dynamic>? metadata,
    String? notes,
    String? comments,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? nvrName,
    String? nvrIp,
    String? modelName,
    String? brandName,
    String? brandLogo,
    String? siteName,
    String? areaName,
  }) {
    return CameraModel(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      nvrServerId: nvrServerId ?? this.nvrServerId,
      siteId: siteId ?? this.siteId,
      areaId: areaId ?? this.areaId,
      modelId: modelId ?? this.modelId,
      consecutive: consecutive ?? this.consecutive,
      name: name ?? this.name,
      code: code ?? this.code,
      cameraType: cameraType ?? this.cameraType,
      cameraModelName: cameraModelName ?? this.cameraModelName,
      generation: generation ?? this.generation,
      ipAddress: ipAddress ?? this.ipAddress,
      macAddress: macAddress ?? this.macAddress,
      resolution: resolution ?? this.resolution,
      megapixels: megapixels ?? this.megapixels,
      ips: ips ?? this.ips,
      bitrateKbps: bitrateKbps ?? this.bitrateKbps,
      quality: quality ?? this.quality,
      firmwareVersion: firmwareVersion ?? this.firmwareVersion,
      serialNumber: serialNumber ?? this.serialNumber,
      area: area ?? this.area,
      zone: zone ?? this.zone,
      locationDescription: locationDescription ?? this.locationDescription,
      project: project ?? this.project,
      hasCounting: hasCounting ?? this.hasCounting,
      countingEnabled: countingEnabled ?? this.countingEnabled,
      status: status ?? this.status,
      installationDate: installationDate ?? this.installationDate,
      warrantyExpiryDate: warrantyExpiryDate ?? this.warrantyExpiryDate,
      specifications: specifications ?? this.specifications,
      analyticsConfig: analyticsConfig ?? this.analyticsConfig,
      metadata: metadata ?? this.metadata,
      notes: notes ?? this.notes,
      comments: comments ?? this.comments,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      nvrName: nvrName ?? this.nvrName,
      nvrIp: nvrIp ?? this.nvrIp,
      modelName: modelName ?? this.modelName,
      brandName: brandName ?? this.brandName,
      brandLogo: brandLogo ?? this.brandLogo,
      siteName: siteName ?? this.siteName,
      areaName: areaName ?? this.areaName,
    );
  }
}

/// Estadísticas de cámaras
class CameraStatsModel {
  final int totalCameras;
  final int activeCameras;
  final int inactiveCameras;
  final int faultyCameras;
  final int maintenanceCameras;
  final int cameraTypes;
  final int nvrCount;
  final int areaCount;

  CameraStatsModel({
    this.totalCameras = 0,
    this.activeCameras = 0,
    this.inactiveCameras = 0,
    this.faultyCameras = 0,
    this.maintenanceCameras = 0,
    this.cameraTypes = 0,
    this.nvrCount = 0,
    this.areaCount = 0,
  });

  factory CameraStatsModel.fromJson(Map<String, dynamic> json) {
    return CameraStatsModel(
      totalCameras: json['total_cameras'] ?? 0,
      activeCameras: json['active_cameras'] ?? 0,
      inactiveCameras: json['inactive_cameras'] ?? 0,
      faultyCameras: json['faulty_cameras'] ?? 0,
      maintenanceCameras: json['maintenance_cameras'] ?? 0,
      cameraTypes: json['camera_types'] ?? 0,
      nvrCount: json['nvr_count'] ?? 0,
      areaCount: json['area_count'] ?? 0,
    );
  }
}

/// Resumen de tipo de cámara
class CameraTypeSummaryModel {
  final CameraType cameraType;
  final String? model;
  final int quantity;
  final int? avgQuality;
  final int? avgIps;

  CameraTypeSummaryModel({
    required this.cameraType,
    this.model,
    required this.quantity,
    this.avgQuality,
    this.avgIps,
  });

  factory CameraTypeSummaryModel.fromJson(Map<String, dynamic> json) {
    return CameraTypeSummaryModel(
      cameraType: CameraTypeExtension.fromString(json['camera_type']),
      model: json['model'],
      quantity: json['quantity'] ?? 0,
      avgQuality: json['avg_quality'],
      avgIps: json['avg_ips'],
    );
  }
}
