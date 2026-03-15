/// Modelos de datos para el dashboard
library;

/// Resumen ejecutivo del dashboard
class DashboardSummary {
  final int openTickets;
  final int criticalTickets;
  final double slaCompliancePct;
  final int activeClients;
  final int activePolicies;
  final int policiesExpiringSoon;
  final double overdueAmount;
  final double currentMonthRevenue;
  final int activeUsers;
  final int usersOnlineToday;
  final int activeNvrs;
  final int activeCameras;
  final double totalStorageTb;
  final int totalFileSizeBytes;

  DashboardSummary({
    required this.openTickets,
    required this.criticalTickets,
    required this.slaCompliancePct,
    required this.activeClients,
    required this.activePolicies,
    required this.policiesExpiringSoon,
    required this.overdueAmount,
    required this.currentMonthRevenue,
    required this.activeUsers,
    required this.usersOnlineToday,
    required this.activeNvrs,
    required this.activeCameras,
    required this.totalStorageTb,
    required this.totalFileSizeBytes,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      openTickets: json['openTickets'] ?? 0,
      criticalTickets: json['criticalTickets'] ?? 0,
      slaCompliancePct: (json['slaCompliancePct'] ?? 0).toDouble(),
      activeClients: json['activeClients'] ?? 0,
      activePolicies: json['activePolicies'] ?? 0,
      policiesExpiringSoon: json['policiesExpiringSoon'] ?? 0,
      overdueAmount: (json['overdueAmount'] ?? 0).toDouble(),
      currentMonthRevenue: (json['currentMonthRevenue'] ?? 0).toDouble(),
      activeUsers: json['activeUsers'] ?? 0,
      usersOnlineToday: json['usersOnlineToday'] ?? 0,
      activeNvrs: json['activeNvrs'] ?? 0,
      activeCameras: json['activeCameras'] ?? 0,
      totalStorageTb: (json['totalStorageTb'] ?? 0).toDouble(),
      totalFileSizeBytes: json['totalFileSizeBytes'] ?? 0,
    );
  }
}

/// Estadísticas de tickets
class TicketStats {
  final int openCount;
  final int assignedCount;
  final int inProgressCount;
  final int completedCount;
  final int cancelledCount;
  final int criticalCount;
  final int highPriorityCount;
  final int preventiveCount;
  final int correctiveCount;
  final int emergencyCount;
  final int totalCount;
  final int slaMetCount;
  final int slaMissedCount;

  TicketStats({
    required this.openCount,
    required this.assignedCount,
    required this.inProgressCount,
    required this.completedCount,
    required this.cancelledCount,
    required this.criticalCount,
    required this.highPriorityCount,
    required this.preventiveCount,
    required this.correctiveCount,
    required this.emergencyCount,
    required this.totalCount,
    required this.slaMetCount,
    required this.slaMissedCount,
  });

  factory TicketStats.fromJson(Map<String, dynamic> json) {
    return TicketStats(
      openCount: json['openCount'] ?? 0,
      assignedCount: json['assignedCount'] ?? 0,
      inProgressCount: json['inProgressCount'] ?? 0,
      completedCount: json['completedCount'] ?? 0,
      cancelledCount: json['cancelledCount'] ?? 0,
      criticalCount: json['criticalCount'] ?? 0,
      highPriorityCount: json['highPriorityCount'] ?? 0,
      preventiveCount: json['preventiveCount'] ?? 0,
      correctiveCount: json['correctiveCount'] ?? 0,
      emergencyCount: json['emergencyCount'] ?? 0,
      totalCount: json['totalCount'] ?? 0,
      slaMetCount: json['slaMetCount'] ?? 0,
      slaMissedCount: json['slaMissedCount'] ?? 0,
    );
  }

  /// Total de tickets activos (no cerrados)
  int get activeTotal => openCount + assignedCount + inProgressCount;

  /// Porcentaje de SLA cumplido
  double get slaCompliancePercent {
    final total = slaMetCount + slaMissedCount;
    if (total == 0) return 100.0;
    return (slaMetCount / total) * 100;
  }
}

/// Tendencia de tickets por día
class TicketTrend {
  final DateTime date;
  final int opened;
  final int completed;
  final int total;

  TicketTrend({
    required this.date,
    required this.opened,
    required this.completed,
    required this.total,
  });

  factory TicketTrend.fromJson(Map<String, dynamic> json) {
    return TicketTrend(
      date: DateTime.parse(json['date']),
      opened: json['opened'] ?? 0,
      completed: json['completed'] ?? 0,
      total: json['total'] ?? 0,
    );
  }
}

/// Estadísticas de clientes
class ClientStats {
  final int totalClients;
  final int activeClients;
  final int inactiveClients;

  ClientStats({
    required this.totalClients,
    required this.activeClients,
    required this.inactiveClients,
  });

  factory ClientStats.fromJson(Map<String, dynamic> json) {
    return ClientStats(
      totalClients: json['totalClients'] ?? 0,
      activeClients: json['activeClients'] ?? 0,
      inactiveClients: json['inactiveClients'] ?? 0,
    );
  }
}

/// Estadísticas de pólizas
class PolicyStats {
  final int totalPolicies;
  final int activePolicies;
  final int expiredPolicies;
  final int suspendedPolicies;
  final int expiringSoon;
  final double totalMonthlyRevenue;

  PolicyStats({
    required this.totalPolicies,
    required this.activePolicies,
    required this.expiredPolicies,
    required this.suspendedPolicies,
    required this.expiringSoon,
    required this.totalMonthlyRevenue,
  });

  factory PolicyStats.fromJson(Map<String, dynamic> json) {
    return PolicyStats(
      totalPolicies: json['totalPolicies'] ?? 0,
      activePolicies: json['activePolicies'] ?? 0,
      expiredPolicies: json['expiredPolicies'] ?? 0,
      suspendedPolicies: json['suspendedPolicies'] ?? 0,
      expiringSoon: json['expiringSoon'] ?? 0,
      totalMonthlyRevenue: (json['totalMonthlyRevenue'] ?? 0).toDouble(),
    );
  }
}

/// Estadísticas de facturación
class InvoiceStats {
  final int totalInvoices;
  final int pendingCount;
  final int paidCount;
  final int overdueCount;
  final double pendingAmount;
  final double paidAmount;
  final double overdueAmount;
  final double currentMonthTotal;
  final double lastMonthTotal;

  InvoiceStats({
    required this.totalInvoices,
    required this.pendingCount,
    required this.paidCount,
    required this.overdueCount,
    required this.pendingAmount,
    required this.paidAmount,
    required this.overdueAmount,
    required this.currentMonthTotal,
    required this.lastMonthTotal,
  });

  factory InvoiceStats.fromJson(Map<String, dynamic> json) {
    return InvoiceStats(
      totalInvoices: json['totalInvoices'] ?? 0,
      pendingCount: json['pendingCount'] ?? 0,
      paidCount: json['paidCount'] ?? 0,
      overdueCount: json['overdueCount'] ?? 0,
      pendingAmount: (json['pendingAmount'] ?? 0).toDouble(),
      paidAmount: (json['paidAmount'] ?? 0).toDouble(),
      overdueAmount: (json['overdueAmount'] ?? 0).toDouble(),
      currentMonthTotal: (json['currentMonthTotal'] ?? 0).toDouble(),
      lastMonthTotal: (json['lastMonthTotal'] ?? 0).toDouble(),
    );
  }

  /// Variación porcentual vs mes anterior
  double get monthOverMonthChange {
    if (lastMonthTotal == 0) return 0;
    return ((currentMonthTotal - lastMonthTotal) / lastMonthTotal) * 100;
  }
}

/// Estadísticas de usuarios
class UserStats {
  final int totalUsers;
  final int activeUsers;
  final int inactiveUsers;
  final int loggedInToday;
  final int loggedInWeek;
  final int loggedInMonth;

  UserStats({
    required this.totalUsers,
    required this.activeUsers,
    required this.inactiveUsers,
    required this.loggedInToday,
    required this.loggedInWeek,
    required this.loggedInMonth,
  });

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      totalUsers: json['totalUsers'] ?? 0,
      activeUsers: json['activeUsers'] ?? 0,
      inactiveUsers: json['inactiveUsers'] ?? 0,
      loggedInToday: json['loggedInToday'] ?? 0,
      loggedInWeek: json['loggedInWeek'] ?? 0,
      loggedInMonth: json['loggedInMonth'] ?? 0,
    );
  }
}

/// Estadísticas de inventario
class InventoryStats {
  final int totalNvrs;
  final int activeNvrs;
  final int totalCameras;
  final int activeCameras;
  final double totalStorageTb;

  InventoryStats({
    required this.totalNvrs,
    required this.activeNvrs,
    required this.totalCameras,
    required this.activeCameras,
    required this.totalStorageTb,
  });

  factory InventoryStats.fromJson(Map<String, dynamic> json) {
    return InventoryStats(
      totalNvrs: json['totalNvrs'] ?? 0,
      activeNvrs: json['activeNvrs'] ?? 0,
      totalCameras: json['totalCameras'] ?? 0,
      activeCameras: json['activeCameras'] ?? 0,
      totalStorageTb: (json['totalStorageTb'] ?? 0).toDouble(),
    );
  }
}

/// Carga de trabajo de técnico
class TechnicianWorkload {
  final String technicianId;
  final String technicianName;
  final int activeTickets;
  final int completedTickets;
  final int totalTickets;
  final double avgRating;

  TechnicianWorkload({
    required this.technicianId,
    required this.technicianName,
    required this.activeTickets,
    required this.completedTickets,
    required this.totalTickets,
    required this.avgRating,
  });

  factory TechnicianWorkload.fromJson(Map<String, dynamic> json) {
    return TechnicianWorkload(
      technicianId: json['technicianId'] ?? '',
      technicianName: json['technicianName'] ?? 'Sin asignar',
      activeTickets: json['activeTickets'] ?? 0,
      completedTickets: json['completedTickets'] ?? 0,
      totalTickets: json['totalTickets'] ?? 0,
      avgRating: (json['avgRating'] ?? 0).toDouble(),
    );
  }
}

/// Usuarios por rol
class UsersByRole {
  final String roleName;
  final int userCount;

  UsersByRole({
    required this.roleName,
    required this.userCount,
  });

  factory UsersByRole.fromJson(Map<String, dynamic> json) {
    return UsersByRole(
      roleName: json['roleName'] ?? '',
      userCount: json['userCount'] ?? 0,
    );
  }
}
