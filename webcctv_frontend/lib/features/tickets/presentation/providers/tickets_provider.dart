import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../../data/datasources/ticket_remote_datasource.dart';
import '../../data/models/models.dart';

/// Provider para gestión de tickets de soporte
class TicketsProvider with ChangeNotifier {
  final TicketRemoteDataSource _dataSource;

  // Estado
  List<TicketModel> _tickets = [];
  TicketDetailModel? _selectedTicket;
  List<TicketTimelineModel> _timeline = [];
  List<TicketCommentModel> _comments = [];
  TicketStatsModel? _stats;
  List<TechnicianWorkloadModel> _techniciansWorkload = [];

  bool _isLoading = false;
  String? _error;

  // Filtros
  String? _statusFilter;
  String? _typeFilter;
  String? _priorityFilter;
  String? _slaStatusFilter;
  String? _coverageStatusFilter;

  TicketsProvider(Dio dio) : _dataSource = TicketRemoteDataSource(dio);

  // Getters
  List<TicketModel> get tickets => _tickets;
  TicketDetailModel? get selectedTicket => _selectedTicket;
  List<TicketTimelineModel> get timeline => _timeline;
  List<TicketCommentModel> get comments => _comments;
  TicketStatsModel? get stats => _stats;
  List<TechnicianWorkloadModel> get techniciansWorkload => _techniciansWorkload;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get statusFilter => _statusFilter;
  String? get typeFilter => _typeFilter;
  String? get priorityFilter => _priorityFilter;
  String? get slaStatusFilter => _slaStatusFilter;
  String? get coverageStatusFilter => _coverageStatusFilter;

  // ========== TICKETS ==========

  /// Carga la lista de tickets
  Future<void> loadTickets({int limit = 20, int offset = 0}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _tickets = await _dataSource.getTickets(
        limit: limit,
        offset: offset,
        status: _statusFilter,
        type: _typeFilter,
        priority: _priorityFilter,
        slaStatus: _slaStatusFilter,
        coverageStatus: _coverageStatusFilter,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Carga un ticket por ID con detalles completos
  Future<void> loadTicket(String id) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _selectedTicket = await _dataSource.getTicket(id);
      // También cargar timeline y comentarios
      await Future.wait([
        loadTimeline(id),
        loadComments(id),
      ]);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Crea un nuevo ticket
  Future<TicketModel?> createTicket({
    required String clientId,
    required String siteId,
    String? policyId,
    String? equipmentId,
    required String type,
    required String priority,
    required String title,
    String? description,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final ticket = await _dataSource.createTicket(
        clientId: clientId,
        siteId: siteId,
        policyId: policyId,
        equipmentId: equipmentId,
        type: type,
        priority: priority,
        title: title,
        description: description,
      );
      _tickets.insert(0, ticket);
      notifyListeners();
      return ticket;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Actualiza un ticket
  Future<bool> updateTicket(String id, Map<String, dynamic> data) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final updated = await _dataSource.updateTicket(id, data);
      final index = _tickets.indexWhere((t) => t.id == id);
      if (index != -1) {
        _tickets[index] = updated;
      }
      if (_selectedTicket?.id == id) {
        await loadTicket(id);
      }
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Elimina un ticket
  Future<bool> deleteTicket(String id) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.deleteTicket(id);
      _tickets.removeWhere((t) => t.id == id);
      if (_selectedTicket?.id == id) {
        _selectedTicket = null;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ========== WORKFLOW ==========

  /// Cambia el estado de un ticket
  Future<bool> changeStatus(String id, String status, {String? reason}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.changeTicketStatus(id, status, reason: reason);
      await loadTicket(id);
      await loadTickets();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Asigna un técnico a un ticket
  Future<bool> assignTicket(String id, String technicianId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _dataSource.assignTicket(id, technicianId);
      await loadTicket(id);
      await loadTickets();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ========== TIMELINE ==========

  /// Carga el timeline de un ticket
  Future<void> loadTimeline(String ticketId) async {
    try {
      _timeline = await _dataSource.getTicketTimeline(ticketId);
      notifyListeners();
    } catch (e) {
      // Silently fail for timeline
    }
  }

  // ========== COMMENTS ==========

  /// Carga los comentarios de un ticket
  Future<void> loadComments(String ticketId) async {
    try {
      _comments = await _dataSource.getTicketComments(ticketId);
      notifyListeners();
    } catch (e) {
      // Silently fail for comments
    }
  }

  /// Agrega un comentario a un ticket
  Future<bool> addComment(String ticketId, String comment,
      {bool isInternal = false}) async {
    try {
      final newComment = await _dataSource.addTicketComment(
        ticketId,
        comment: comment,
        isInternal: isInternal,
      );
      _comments.add(newComment);
      await loadTimeline(ticketId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ========== STATS ==========

  /// Carga estadísticas de tickets
  Future<void> loadStats() async {
    try {
      _stats = await _dataSource.getTicketStats();
      notifyListeners();
    } catch (e) {
      // Silently fail for stats
    }
  }

  /// Carga la carga de trabajo de los técnicos
  Future<void> loadTechniciansWorkload() async {
    try {
      _techniciansWorkload = await _dataSource.getTechniciansWorkload();
      notifyListeners();
    } catch (e) {
      // Silently fail for workload
    }
  }

  // ========== FILTERS ==========

  /// Establece el filtro de estado
  void setStatusFilter(String? status) {
    _statusFilter = status;
    loadTickets();
  }

  /// Establece el filtro de tipo
  void setTypeFilter(String? type) {
    _typeFilter = type;
    loadTickets();
  }

  /// Establece el filtro de prioridad
  void setPriorityFilter(String? priority) {
    _priorityFilter = priority;
    loadTickets();
  }

  /// Limpia todos los filtros
  void clearFilters() {
    _statusFilter = null;
    _typeFilter = null;
    _priorityFilter = null;
    _slaStatusFilter = null;
    _coverageStatusFilter = null;
    loadTickets();
  }

  void setSlaStatusFilter(String? value) {
    _slaStatusFilter = value;
    loadTickets();
  }

  void setCoverageStatusFilter(String? value) {
    _coverageStatusFilter = value;
    loadTickets();
  }

  // ========== UTILITIES ==========

  /// Limpia la selección actual
  void clearSelectedTicket() {
    _selectedTicket = null;
    _timeline = [];
    _comments = [];
    notifyListeners();
  }

  /// Limpia el error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Refresca todos los datos
  Future<void> refreshAll() async {
    await Future.wait([
      loadTickets(),
      loadStats(),
      loadTechniciansWorkload(),
    ]);
  }
}
