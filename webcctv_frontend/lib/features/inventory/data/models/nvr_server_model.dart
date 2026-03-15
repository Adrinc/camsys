/// Modelo para servidores NVR/VMS
class NvrServerModel {
  final String id;
  final String tenantId;
  final String? siteId;
  final String? brandId;
  final String name;
  final String? code;
  final String? vmsServerId;
  final String? edition;
  final String? vmsVersion;
  final int cameraChannels;
  final int tpvChannels;
  final int lprChannels;
  final int integrationConnections;
  final String? model;
  final String? serviceTag;
  final String? serviceCode;
  final String? processor;
  final int? ramGb;
  final String? osName;
  final String? systemType;
  final String? ipAddress;
  final String? subnetMask;
  final String? gateway;
  final String? macAddress;
  final double? totalStorageTb;
  final int? recordingDays;
  final DateTime? launchDate;
  final DateTime? warrantyExpiryDate;
  final DateTime? installationDate;
  final String status;
  final Map<String, dynamic>? hardwareSpecs;
  final Map<String, dynamic>? networkConfig;
  final Map<String, dynamic>? metadata;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  // Campos calculados/relacionados
  final String? brandName;
  final String? brandLogo;
  final String? siteName;
  final String? siteAddress;
  final int? cameraCount;
  final int? totalLicenses;
  final int? usedLicenses;

  NvrServerModel({
    required this.id,
    required this.tenantId,
    this.siteId,
    this.brandId,
    required this.name,
    this.code,
    this.vmsServerId,
    this.edition,
    this.vmsVersion,
    this.cameraChannels = 0,
    this.tpvChannels = 0,
    this.lprChannels = 0,
    this.integrationConnections = 0,
    this.model,
    this.serviceTag,
    this.serviceCode,
    this.processor,
    this.ramGb,
    this.osName,
    this.systemType,
    this.ipAddress,
    this.subnetMask,
    this.gateway,
    this.macAddress,
    this.totalStorageTb,
    this.recordingDays,
    this.launchDate,
    this.warrantyExpiryDate,
    this.installationDate,
    this.status = 'active',
    this.hardwareSpecs,
    this.networkConfig,
    this.metadata,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.brandName,
    this.brandLogo,
    this.siteName,
    this.siteAddress,
    this.cameraCount,
    this.totalLicenses,
    this.usedLicenses,
  });

  factory NvrServerModel.fromJson(Map<String, dynamic> json) {
    return NvrServerModel(
      id: json['id'] ?? '',
      tenantId: json['tenant_id'] ?? '',
      siteId: json['site_id'],
      brandId: json['brand_id'],
      name: json['name'] ?? '',
      code: json['code'],
      vmsServerId: json['vms_server_id'],
      edition: json['edition'],
      vmsVersion: json['vms_version'],
      cameraChannels: json['camera_channels'] ?? 0,
      tpvChannels: json['tpv_channels'] ?? 0,
      lprChannels: json['lpr_channels'] ?? 0,
      integrationConnections: json['integration_connections'] ?? 0,
      model: json['model'],
      serviceTag: json['service_tag'],
      serviceCode: json['service_code'],
      processor: json['processor'],
      ramGb: json['ram_gb'],
      osName: json['os_name'],
      systemType: json['system_type'],
      ipAddress: json['ip_address'],
      subnetMask: json['subnet_mask'],
      gateway: json['gateway'],
      macAddress: json['mac_address'],
      totalStorageTb: json['total_storage_tb']?.toDouble(),
      recordingDays: json['recording_days'],
      launchDate: json['launch_date'] != null 
          ? DateTime.tryParse(json['launch_date']) 
          : null,
      warrantyExpiryDate: json['warranty_expiry_date'] != null 
          ? DateTime.tryParse(json['warranty_expiry_date']) 
          : null,
      installationDate: json['installation_date'] != null 
          ? DateTime.tryParse(json['installation_date']) 
          : null,
      status: json['status'] ?? 'active',
      hardwareSpecs: json['hardware_specs'],
      networkConfig: json['network_config'],
      metadata: json['metadata'],
      notes: json['notes'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '') ?? DateTime.now(),
      brandName: json['brand_name'],
      brandLogo: json['brand_logo'],
      siteName: json['site_name'],
      siteAddress: json['site_address'],
      cameraCount: json['camera_count'],
      totalLicenses: json['total_licenses'],
      usedLicenses: json['used_licenses'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tenant_id': tenantId,
      'site_id': siteId,
      'brand_id': brandId,
      'name': name,
      'code': code,
      'vms_server_id': vmsServerId,
      'edition': edition,
      'vms_version': vmsVersion,
      'camera_channels': cameraChannels,
      'tpv_channels': tpvChannels,
      'lpr_channels': lprChannels,
      'integration_connections': integrationConnections,
      'model': model,
      'service_tag': serviceTag,
      'service_code': serviceCode,
      'processor': processor,
      'ram_gb': ramGb,
      'os_name': osName,
      'system_type': systemType,
      'ip_address': ipAddress,
      'subnet_mask': subnetMask,
      'gateway': gateway,
      'mac_address': macAddress,
      'total_storage_tb': totalStorageTb,
      'recording_days': recordingDays,
      'launch_date': launchDate?.toIso8601String(),
      'warranty_expiry_date': warrantyExpiryDate?.toIso8601String(),
      'installation_date': installationDate?.toIso8601String(),
      'status': status,
      'hardware_specs': hardwareSpecs,
      'network_config': networkConfig,
      'metadata': metadata,
      'notes': notes,
    };
  }

  /// Porcentaje de uso de licencias
  double get licenseUsagePercentage {
    if (totalLicenses == null || totalLicenses == 0) return 0;
    return (usedLicenses ?? 0) / totalLicenses! * 100;
  }

  /// Licencias disponibles
  int get availableLicenses {
    return (totalLicenses ?? 0) - (usedLicenses ?? 0);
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

  NvrServerModel copyWith({
    String? id,
    String? tenantId,
    String? siteId,
    String? brandId,
    String? name,
    String? code,
    String? vmsServerId,
    String? edition,
    String? vmsVersion,
    int? cameraChannels,
    int? tpvChannels,
    int? lprChannels,
    int? integrationConnections,
    String? model,
    String? serviceTag,
    String? serviceCode,
    String? processor,
    int? ramGb,
    String? osName,
    String? systemType,
    String? ipAddress,
    String? subnetMask,
    String? gateway,
    String? macAddress,
    double? totalStorageTb,
    int? recordingDays,
    DateTime? launchDate,
    DateTime? warrantyExpiryDate,
    DateTime? installationDate,
    String? status,
    Map<String, dynamic>? hardwareSpecs,
    Map<String, dynamic>? networkConfig,
    Map<String, dynamic>? metadata,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? brandName,
    String? brandLogo,
    String? siteName,
    String? siteAddress,
    int? cameraCount,
    int? totalLicenses,
    int? usedLicenses,
  }) {
    return NvrServerModel(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      siteId: siteId ?? this.siteId,
      brandId: brandId ?? this.brandId,
      name: name ?? this.name,
      code: code ?? this.code,
      vmsServerId: vmsServerId ?? this.vmsServerId,
      edition: edition ?? this.edition,
      vmsVersion: vmsVersion ?? this.vmsVersion,
      cameraChannels: cameraChannels ?? this.cameraChannels,
      tpvChannels: tpvChannels ?? this.tpvChannels,
      lprChannels: lprChannels ?? this.lprChannels,
      integrationConnections: integrationConnections ?? this.integrationConnections,
      model: model ?? this.model,
      serviceTag: serviceTag ?? this.serviceTag,
      serviceCode: serviceCode ?? this.serviceCode,
      processor: processor ?? this.processor,
      ramGb: ramGb ?? this.ramGb,
      osName: osName ?? this.osName,
      systemType: systemType ?? this.systemType,
      ipAddress: ipAddress ?? this.ipAddress,
      subnetMask: subnetMask ?? this.subnetMask,
      gateway: gateway ?? this.gateway,
      macAddress: macAddress ?? this.macAddress,
      totalStorageTb: totalStorageTb ?? this.totalStorageTb,
      recordingDays: recordingDays ?? this.recordingDays,
      launchDate: launchDate ?? this.launchDate,
      warrantyExpiryDate: warrantyExpiryDate ?? this.warrantyExpiryDate,
      installationDate: installationDate ?? this.installationDate,
      status: status ?? this.status,
      hardwareSpecs: hardwareSpecs ?? this.hardwareSpecs,
      networkConfig: networkConfig ?? this.networkConfig,
      metadata: metadata ?? this.metadata,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      brandName: brandName ?? this.brandName,
      brandLogo: brandLogo ?? this.brandLogo,
      siteName: siteName ?? this.siteName,
      siteAddress: siteAddress ?? this.siteAddress,
      cameraCount: cameraCount ?? this.cameraCount,
      totalLicenses: totalLicenses ?? this.totalLicenses,
      usedLicenses: usedLicenses ?? this.usedLicenses,
    );
  }
}

/// Estadísticas de servidores NVR
class NvrServerStatsModel {
  final int totalServers;
  final int activeServers;
  final int inactiveServers;
  final int maintenanceServers;
  final int totalCameraChannels;
  final double totalStorageTb;
  final int totalRamGb;

  NvrServerStatsModel({
    this.totalServers = 0,
    this.activeServers = 0,
    this.inactiveServers = 0,
    this.maintenanceServers = 0,
    this.totalCameraChannels = 0,
    this.totalStorageTb = 0,
    this.totalRamGb = 0,
  });

  factory NvrServerStatsModel.fromJson(Map<String, dynamic> json) {
    return NvrServerStatsModel(
      totalServers: json['total_servers'] ?? 0,
      activeServers: json['active_servers'] ?? 0,
      inactiveServers: json['inactive_servers'] ?? 0,
      maintenanceServers: json['maintenance_servers'] ?? 0,
      totalCameraChannels: json['total_camera_channels'] ?? 0,
      totalStorageTb: (json['total_storage_tb'] ?? 0).toDouble(),
      totalRamGb: json['total_ram_gb'] ?? 0,
    );
  }
}
