/// Modelo para tickets de soporte
class TicketModel {
  final String id;
  final String tenantId;
  final String ticketNumber;
  final String? clientId;
  final String? siteId;
  final String? equipmentId;
  final String type; // corrective, preventive, installation, other
  final String priority; // low, medium, high, urgent
  final String
      status; // open, assigned, in_progress, pending_parts, pending_client, completed, closed, cancelled
  final String title;
  final String? description;
  final String? assignedTo;
  final String? reportedBy;
  final String? clientName;
  final String? siteName;
  final String? assignedToName;
  final String? policyId;
  final String? policyNumber;
  final String? coverageStatus; // covered, partial, not_covered, unknown
  final String? slaStatus; // ok, at_risk, breached, unknown
  final bool? breachedSla;
  final DateTime createdAt;
  final DateTime updatedAt;

  TicketModel({
    required this.id,
    required this.tenantId,
    required this.ticketNumber,
    this.clientId,
    this.siteId,
    this.equipmentId,
    required this.type,
    required this.priority,
    required this.status,
    required this.title,
    this.description,
    this.assignedTo,
    this.reportedBy,
    this.clientName,
    this.siteName,
    this.assignedToName,
    this.policyId,
    this.policyNumber,
    this.coverageStatus,
    this.slaStatus,
    this.breachedSla,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    return TicketModel(
      id: json['id'] ?? '',
      tenantId: json['tenant_id'] ?? '',
      ticketNumber: json['ticket_number'] ?? '',
      clientId: json['client_id'],
      siteId: json['site_id'],
      equipmentId: json['equipment_id'],
      type: json['type'] ?? 'corrective',
      priority: json['priority'] ?? 'medium',
      status: json['status'] ?? 'open',
      title: json['title'] ?? '',
      description: json['description'],
      assignedTo: json['assigned_to'],
      reportedBy: json['reported_by'],
      clientName: json['client_name'],
      siteName: json['site_name'],
      assignedToName: json['assigned_to_name'],
      policyId: json['policy_id'],
      policyNumber: json['policy_number'],
      coverageStatus: json['coverage_status'],
      slaStatus: json['sla_status'],
      breachedSla: json['breached_sla'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tenant_id': tenantId,
      'ticket_number': ticketNumber,
      'client_id': clientId,
      'site_id': siteId,
      'equipment_id': equipmentId,
      'type': type,
      'priority': priority,
      'status': status,
      'title': title,
      'description': description,
      'assigned_to': assignedTo,
      'reported_by': reportedBy,
      'policy_id': policyId,
      'policy_number': policyNumber,
      'coverage_status': coverageStatus,
      'sla_status': slaStatus,
      'breached_sla': breachedSla,
    };
  }

  /// Color del estado
  String get statusColor {
    switch (status) {
      case 'open':
        return 'blue';
      case 'assigned':
        return 'cyan';
      case 'in_progress':
        return 'orange';
      case 'pending_parts':
      case 'pending_client':
        return 'amber';
      case 'completed':
        return 'green';
      case 'closed':
        return 'grey';
      case 'cancelled':
        return 'red';
      default:
        return 'grey';
    }
  }

  /// Color de la prioridad
  String get priorityColor {
    switch (priority) {
      case 'urgent':
        return 'red';
      case 'high':
        return 'orange';
      case 'medium':
        return 'blue';
      case 'low':
        return 'grey';
      default:
        return 'grey';
    }
  }

  /// Tipo legible
  String get typeLabel {
    switch (type) {
      case 'corrective':
        return 'Correctivo';
      case 'preventive':
        return 'Preventivo';
      case 'installation':
        return 'Instalación';
      default:
        return 'Otro';
    }
  }

  /// Estado legible
  String get statusLabel {
    switch (status) {
      case 'open':
        return 'Abierto';
      case 'assigned':
        return 'Asignado';
      case 'in_progress':
        return 'En Progreso';
      case 'pending_parts':
        return 'Pend. Partes';
      case 'pending_client':
        return 'Pend. Cliente';
      case 'completed':
        return 'Completado';
      case 'closed':
        return 'Cerrado';
      case 'cancelled':
        return 'Cancelado';
      default:
        return status;
    }
  }

  /// Prioridad legible
  String get priorityLabel {
    switch (priority) {
      case 'urgent':
        return 'Urgente';
      case 'high':
        return 'Alta';
      case 'medium':
        return 'Media';
      case 'low':
        return 'Baja';
      default:
        return priority;
    }
  }

  TicketModel copyWith({
    String? id,
    String? tenantId,
    String? ticketNumber,
    String? clientId,
    String? siteId,
    String? equipmentId,
    String? type,
    String? priority,
    String? status,
    String? title,
    String? description,
    String? assignedTo,
    String? reportedBy,
    String? clientName,
    String? siteName,
    String? assignedToName,
    String? policyId,
    String? policyNumber,
    String? coverageStatus,
    String? slaStatus,
    bool? breachedSla,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TicketModel(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      ticketNumber: ticketNumber ?? this.ticketNumber,
      clientId: clientId ?? this.clientId,
      siteId: siteId ?? this.siteId,
      equipmentId: equipmentId ?? this.equipmentId,
      type: type ?? this.type,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      title: title ?? this.title,
      description: description ?? this.description,
      assignedTo: assignedTo ?? this.assignedTo,
      reportedBy: reportedBy ?? this.reportedBy,
      clientName: clientName ?? this.clientName,
      siteName: siteName ?? this.siteName,
      assignedToName: assignedToName ?? this.assignedToName,
      policyId: policyId ?? this.policyId,
      policyNumber: policyNumber ?? this.policyNumber,
      coverageStatus: coverageStatus ?? this.coverageStatus,
      slaStatus: slaStatus ?? this.slaStatus,
      breachedSla: breachedSla ?? this.breachedSla,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Modelo para detalles completos del ticket
class TicketDetailModel extends TicketModel {
  final String? clientEmail;
  final String? clientPhone;
  final String? siteAddress;
  final String? siteCity;
  final String? equipmentSerial;
  final String? reportedByName;
  final String? reportedByEmail;
  final String? assignedToEmail;
  final String? assignedToPhone;
  final DateTime? scheduledDate;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final int? slaHours;
  final DateTime? slaDeadline;
  final bool? slaMet;
  final String? resolution;
  final int? rating;
  final String? ratingComment;
  final String? policyVendor;
  final String? policyContractType;
  final String? slaPolicyName;
  final DateTime? dueResponseAt;
  final DateTime? dueResolutionAt;
  final DateTime? respondedAt;
  final DateTime? resolvedAt;
  final bool? breachedResponse;
  final bool? breachedResolution;
  final int? timeToResponseMinutes;
  final int? timeToResolutionMinutes;

  TicketDetailModel({
    required super.id,
    required super.tenantId,
    required super.ticketNumber,
    super.clientId,
    super.siteId,
    super.equipmentId,
    required super.type,
    required super.priority,
    required super.status,
    required super.title,
    super.description,
    super.assignedTo,
    super.reportedBy,
    super.clientName,
    super.siteName,
    super.assignedToName,
    super.policyId,
    super.policyNumber,
    super.coverageStatus,
    super.slaStatus,
    super.breachedSla,
    required super.createdAt,
    required super.updatedAt,
    this.clientEmail,
    this.clientPhone,
    this.siteAddress,
    this.siteCity,
    this.equipmentSerial,
    this.reportedByName,
    this.reportedByEmail,
    this.assignedToEmail,
    this.assignedToPhone,
    this.scheduledDate,
    this.startedAt,
    this.completedAt,
    this.slaHours,
    this.slaDeadline,
    this.slaMet,
    this.resolution,
    this.rating,
    this.ratingComment,
    this.policyVendor,
    this.policyContractType,
    this.slaPolicyName,
    this.dueResponseAt,
    this.dueResolutionAt,
    this.respondedAt,
    this.resolvedAt,
    this.breachedResponse,
    this.breachedResolution,
    this.timeToResponseMinutes,
    this.timeToResolutionMinutes,
  });

  factory TicketDetailModel.fromJson(Map<String, dynamic> json) {
    final policy = (json['policy'] is Map<String, dynamic>)
        ? json['policy'] as Map<String, dynamic>
        : null;
    final sla = (json['sla'] is Map<String, dynamic>)
        ? json['sla'] as Map<String, dynamic>
        : null;

    return TicketDetailModel(
      id: json['id'] ?? '',
      tenantId: json['tenant_id'] ?? '',
      ticketNumber: json['ticket_number'] ?? '',
      clientId: json['client_id'],
      siteId: json['site_id'],
      equipmentId: json['equipment_id'],
      type: json['type'] ?? 'corrective',
      priority: json['priority'] ?? 'medium',
      status: json['status'] ?? 'open',
      title: json['title'] ?? '',
      description: json['description'],
      assignedTo: json['assigned_to'],
      reportedBy: json['reported_by'],
      clientName: json['client_name'],
      siteName: json['site_name'],
      assignedToName: json['assigned_to_name'],
      policyId: policy?['policy_id'] ?? json['policy_id'],
      policyNumber: policy?['policy_number'] ?? json['policy_number'],
      coverageStatus: policy?['coverage_status'] ?? json['coverage_status'],
      slaStatus: sla?['sla_status'] ?? json['sla_status'],
      breachedSla: (sla?['breached_response'] == true ||
          sla?['breached_resolution'] == true),
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '') ?? DateTime.now(),
      clientEmail: json['client_email'],
      clientPhone: json['client_phone'],
      siteAddress: json['site_address'],
      siteCity: json['site_city'],
      equipmentSerial: json['equipment_serial'],
      reportedByName: json['reported_by_name'],
      reportedByEmail: json['reported_by_email'],
      assignedToEmail: json['assigned_to_email'],
      assignedToPhone: json['assigned_to_phone'],
      scheduledDate: json['scheduled_date'] != null
          ? DateTime.tryParse(json['scheduled_date'])
          : null,
      startedAt: json['started_at'] != null
          ? DateTime.tryParse(json['started_at'])
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'])
          : null,
      slaHours: json['sla_hours'],
      slaDeadline: json['sla_deadline'] != null
          ? DateTime.tryParse(json['sla_deadline'])
          : null,
      slaMet: json['sla_met'],
      resolution: json['resolution'],
      rating: json['rating'],
      ratingComment: json['rating_comment'],
      policyVendor: policy?['policy_vendor'] ?? json['policy_vendor'],
      policyContractType:
          policy?['policy_contract_type'] ?? json['policy_contract_type'],
      slaPolicyName: sla?['sla_policy_name'],
      dueResponseAt: sla?['due_response_at'] != null
          ? DateTime.tryParse(sla?['due_response_at'])
          : null,
      dueResolutionAt: sla?['due_resolution_at'] != null
          ? DateTime.tryParse(sla?['due_resolution_at'])
          : null,
      respondedAt: sla?['responded_at'] != null
          ? DateTime.tryParse(sla?['responded_at'])
          : null,
      resolvedAt: sla?['resolved_at'] != null
          ? DateTime.tryParse(sla?['resolved_at'])
          : null,
      breachedResponse: sla?['breached_response'],
      breachedResolution: sla?['breached_resolution'],
      timeToResponseMinutes: sla?['time_to_response_minutes'],
      timeToResolutionMinutes: sla?['time_to_resolution_minutes'],
    );
  }

  /// Verifica si el SLA está en riesgo
  bool get isSlaAtRisk {
    if (slaDeadline == null) return false;
    if (status == 'completed' || status == 'closed') return false;
    final remaining = slaDeadline!.difference(DateTime.now());
    return remaining.inHours <= 2;
  }

  /// Tiempo restante de SLA
  String get slaRemainingTime {
    if (slaDeadline == null) return 'N/A';
    if (status == 'completed' || status == 'closed') {
      return slaMet == true ? 'Cumplido' : 'Incumplido';
    }
    final remaining = slaDeadline!.difference(DateTime.now());
    if (remaining.isNegative) {
      return 'Vencido';
    }
    if (remaining.inDays > 0) {
      return '${remaining.inDays}d ${remaining.inHours % 24}h';
    }
    return '${remaining.inHours}h ${remaining.inMinutes % 60}m';
  }
}

/// Estadísticas de tickets
class TicketStatsModel {
  final int total;
  final int openCount;
  final int assignedCount;
  final int inProgressCount;
  final int pendingPartsCount;
  final int pendingClientCount;
  final int completedCount;
  final int closedCount;
  final int cancelledCount;
  final int urgentCount;
  final int highCount;
  final int preventiveCount;
  final int correctiveCount;

  TicketStatsModel({
    this.total = 0,
    this.openCount = 0,
    this.assignedCount = 0,
    this.inProgressCount = 0,
    this.pendingPartsCount = 0,
    this.pendingClientCount = 0,
    this.completedCount = 0,
    this.closedCount = 0,
    this.cancelledCount = 0,
    this.urgentCount = 0,
    this.highCount = 0,
    this.preventiveCount = 0,
    this.correctiveCount = 0,
  });

  factory TicketStatsModel.fromJson(Map<String, dynamic> json) {
    return TicketStatsModel(
      total: json['total'] ?? 0,
      openCount: json['open_count'] ?? 0,
      assignedCount: json['assigned_count'] ?? 0,
      inProgressCount: json['in_progress_count'] ?? 0,
      pendingPartsCount: json['pending_parts_count'] ?? 0,
      pendingClientCount: json['pending_client_count'] ?? 0,
      completedCount: json['completed_count'] ?? 0,
      closedCount: json['closed_count'] ?? 0,
      cancelledCount: json['cancelled_count'] ?? 0,
      urgentCount: json['urgent_count'] ?? 0,
      highCount: json['high_count'] ?? 0,
      preventiveCount: json['preventive_count'] ?? 0,
      correctiveCount: json['corrective_count'] ?? 0,
    );
  }

  /// Tickets activos (no cerrados ni cancelados)
  int get activeCount => total - closedCount - cancelledCount;

  /// Tickets pendientes (open + assigned)
  int get pendingCount => openCount + assignedCount;
}

/// Entrada del timeline de un ticket
class TicketTimelineModel {
  final String id;
  final String eventType;
  final String? description;
  final String? userName;
  final String? oldValue;
  final String? newValue;
  final DateTime createdAt;

  TicketTimelineModel({
    required this.id,
    required this.eventType,
    this.description,
    this.userName,
    this.oldValue,
    this.newValue,
    required this.createdAt,
  });

  factory TicketTimelineModel.fromJson(Map<String, dynamic> json) {
    return TicketTimelineModel(
      id: json['id'] ?? '',
      eventType: json['event_type'] ?? '',
      description: json['description'],
      userName: json['user_name'],
      oldValue: json['old_value'],
      newValue: json['new_value'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }

  /// Icono según tipo de evento
  String get eventIcon {
    switch (eventType) {
      case 'created':
        return 'add_circle';
      case 'status_change':
        return 'swap_horiz';
      case 'assignment':
        return 'person_add';
      case 'comment':
        return 'comment';
      default:
        return 'info';
    }
  }
}

/// Comentario de un ticket
class TicketCommentModel {
  final String id;
  final String comment;
  final String? userName;
  final bool isInternal;
  final DateTime createdAt;

  TicketCommentModel({
    required this.id,
    required this.comment,
    this.userName,
    this.isInternal = false,
    required this.createdAt,
  });

  factory TicketCommentModel.fromJson(Map<String, dynamic> json) {
    return TicketCommentModel(
      id: json['id'] ?? '',
      comment: json['comment'] ?? '',
      userName: json['user_name'],
      isInternal: json['is_internal'] ?? false,
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'comment': comment,
      'is_internal': isInternal,
    };
  }
}

/// Carga de trabajo de técnico
class TechnicianWorkloadModel {
  final String technicianId;
  final String? technicianName;
  final String? technicianEmail;
  final int activeTickets;
  final int urgentTickets;
  final int highTickets;

  TechnicianWorkloadModel({
    required this.technicianId,
    this.technicianName,
    this.technicianEmail,
    this.activeTickets = 0,
    this.urgentTickets = 0,
    this.highTickets = 0,
  });

  factory TechnicianWorkloadModel.fromJson(Map<String, dynamic> json) {
    return TechnicianWorkloadModel(
      technicianId: json['technician_id'] ?? '',
      technicianName: json['technician_name'],
      technicianEmail: json['technician_email'],
      activeTickets: json['active_tickets'] ?? 0,
      urgentTickets: json['urgent_tickets'] ?? 0,
      highTickets: json['high_tickets'] ?? 0,
    );
  }
}
