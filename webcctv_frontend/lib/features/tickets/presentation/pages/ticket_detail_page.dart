import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tickets_provider.dart';
import '../widgets/ticket_timeline_widget.dart';
import '../widgets/ticket_comments_widget.dart';
import '../widgets/status_change_dialog.dart';
import '../widgets/assign_technician_dialog.dart';

/// Página de detalle de un ticket
class TicketDetailPage extends StatefulWidget {
  final String ticketId;

  const TicketDetailPage({super.key, required this.ticketId});

  @override
  State<TicketDetailPage> createState() => _TicketDetailPageState();
}

class _TicketDetailPageState extends State<TicketDetailPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TicketsProvider>().loadTicket(widget.ticketId);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Consumer<TicketsProvider>(
          builder: (context, provider, _) {
            final ticket = provider.selectedTicket;
            return Text(ticket?.ticketNumber ?? 'Cargando...');
          },
        ),
        actions: [
          Consumer<TicketsProvider>(
            builder: (context, provider, _) {
              final ticket = provider.selectedTicket;
              if (ticket == null) return const SizedBox.shrink();

              return PopupMenuButton<String>(
                onSelected: (value) => _handleAction(context, value),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'status',
                    child: ListTile(
                      leading: Icon(Icons.swap_horiz),
                      title: Text('Cambiar Estado'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'assign',
                    child: ListTile(
                      leading: Icon(Icons.person_add),
                      title: Text('Asignar Técnico'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete, color: Colors.red),
                      title:
                          Text('Eliminar', style: TextStyle(color: Colors.red)),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Detalles', icon: Icon(Icons.info_outline)),
            Tab(text: 'Timeline', icon: Icon(Icons.history)),
            Tab(text: 'Comentarios', icon: Icon(Icons.comment)),
          ],
        ),
      ),
      body: Consumer<TicketsProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.selectedTicket == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final ticket = provider.selectedTicket;
          if (ticket == null) {
            return const Center(child: Text('Ticket no encontrado'));
          }

          return TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Detalles
              _buildDetailsTab(context, ticket),

              // Tab 2: Timeline
              TicketTimelineWidget(timeline: provider.timeline),

              // Tab 3: Comentarios
              TicketCommentsWidget(
                ticketId: widget.ticketId,
                comments: provider.comments,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetailsTab(BuildContext context, dynamic ticket) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header con estado y prioridad
          Row(
            children: [
              _buildStatusChip(ticket.status, ticket.statusLabel),
              const SizedBox(width: 8),
              _buildPriorityChip(ticket.priority, ticket.priorityLabel),
              const Spacer(),
              _buildTypeChip(ticket.type, ticket.typeLabel),
            ],
          ),
          const SizedBox(height: 24),

          // Título
          Text(
            ticket.title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),

          // Descripción
          if (ticket.description != null && ticket.description!.isNotEmpty) ...[
            Text(
              'Descripción',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(height: 8),
            Text(ticket.description!),
            const SizedBox(height: 24),
          ],

          // Información del cliente
          _buildInfoCard(
            context,
            title: 'Cliente',
            icon: Icons.business,
            children: [
              _buildInfoRow('Nombre', ticket.clientName ?? 'N/A'),
              if (ticket.clientEmail != null)
                _buildInfoRow('Email', ticket.clientEmail!),
              if (ticket.clientPhone != null)
                _buildInfoRow('Teléfono', ticket.clientPhone!),
            ],
          ),
          const SizedBox(height: 16),

          // Información del sitio
          _buildInfoCard(
            context,
            title: 'Sitio',
            icon: Icons.location_on,
            children: [
              _buildInfoRow('Nombre', ticket.siteName ?? 'N/A'),
              if (ticket.siteAddress != null)
                _buildInfoRow('Dirección', ticket.siteAddress!),
              if (ticket.siteCity != null)
                _buildInfoRow('Ciudad', ticket.siteCity!),
            ],
          ),
          const SizedBox(height: 16),

          // Asignación
          _buildInfoCard(
            context,
            title: 'Asignación',
            icon: Icons.person,
            children: [
              _buildInfoRow('Reportado por', ticket.reportedByName ?? 'N/A'),
              _buildInfoRow(
                  'Asignado a', ticket.assignedToName ?? 'Sin asignar'),
              if (ticket.assignedToEmail != null)
                _buildInfoRow('Email técnico', ticket.assignedToEmail!),
            ],
          ),
          const SizedBox(height: 16),

          // Fechas
          _buildInfoCard(
            context,
            title: 'Fechas',
            icon: Icons.calendar_today,
            children: [
              _buildInfoRow('Creado', _formatDate(ticket.createdAt)),
              _buildInfoRow('Actualizado', _formatDate(ticket.updatedAt)),
              if (ticket.scheduledDate != null)
                _buildInfoRow('Programado', _formatDate(ticket.scheduledDate!)),
              if (ticket.startedAt != null)
                _buildInfoRow('Iniciado', _formatDate(ticket.startedAt!)),
              if (ticket.completedAt != null)
                _buildInfoRow('Completado', _formatDate(ticket.completedAt!)),
            ],
          ),

          // Póliza / cobertura
          if (ticket.policyId != null || ticket.policyNumber != null) ...[
            const SizedBox(height: 16),
            _buildInfoCard(
              context,
              title: 'Póliza',
              icon: Icons.policy,
              children: [
                _buildInfoRow('ID', ticket.policyId ?? 'N/A'),
                _buildInfoRow('Número', ticket.policyNumber ?? 'N/A'),
                _buildInfoRow('Proveedor', ticket.policyVendor ?? 'N/A'),
                _buildInfoRow(
                  'Tipo contrato',
                  ticket.policyContractType ?? 'N/A',
                ),
                _buildInfoRow(
                  'Cobertura',
                  _coverageLabel(ticket.coverageStatus ?? 'unknown'),
                ),
              ],
            ),
          ],

          // SLA
          if (ticket.slaHours != null ||
              ticket.slaPolicyName != null ||
              ticket.slaStatus != null ||
              ticket.dueResponseAt != null ||
              ticket.dueResolutionAt != null) ...[
            const SizedBox(height: 16),
            _buildInfoCard(
              context,
              title: 'SLA',
              icon: Icons.timer,
              children: [
                _buildInfoRow('Política', ticket.slaPolicyName ?? 'N/A'),
                _buildInfoRow(
                  'Estado',
                  _slaLabel(ticket.slaStatus ?? 'unknown'),
                ),
                if (ticket.slaHours != null)
                  _buildInfoRow('Horas SLA legacy', '${ticket.slaHours}h'),
                if (ticket.dueResponseAt != null)
                  _buildInfoRow(
                    'Límite respuesta',
                    _formatDate(ticket.dueResponseAt!),
                  ),
                if (ticket.dueResolutionAt != null)
                  _buildInfoRow(
                    'Límite resolución',
                    _formatDate(ticket.dueResolutionAt!),
                  ),
                if (ticket.respondedAt != null)
                  _buildInfoRow(
                    'Respondido en',
                    _formatDate(ticket.respondedAt!),
                  ),
                if (ticket.resolvedAt != null)
                  _buildInfoRow(
                    'Resuelto en',
                    _formatDate(ticket.resolvedAt!),
                  ),
                if (ticket.timeToResponseMinutes != null)
                  _buildInfoRow(
                    'Tiempo respuesta',
                    '${ticket.timeToResponseMinutes} min',
                  ),
                if (ticket.timeToResolutionMinutes != null)
                  _buildInfoRow(
                    'Tiempo resolución',
                    '${ticket.timeToResolutionMinutes} min',
                  ),
                if (ticket.breachedResponse != null)
                  _buildInfoRow(
                    'Brecha respuesta',
                    ticket.breachedResponse! ? 'Sí' : 'No',
                  ),
                if (ticket.breachedResolution != null)
                  _buildInfoRow(
                    'Brecha resolución',
                    ticket.breachedResolution! ? 'Sí' : 'No',
                  ),
                if (ticket.slaDeadline != null)
                  _buildInfoRow(
                    'Vencimiento legacy',
                    _formatDate(ticket.slaDeadline!),
                  ),
                if (ticket.slaDeadline != null)
                  _buildInfoRow('Estado legacy', ticket.slaRemainingTime),
              ],
            ),
          ],

          // Resolución
          if (ticket.resolution != null) ...[
            const SizedBox(height: 16),
            _buildInfoCard(
              context,
              title: 'Resolución',
              icon: Icons.check_circle,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(ticket.resolution!),
                ),
                if (ticket.rating != null)
                  _buildInfoRow('Calificación', '${ticket.rating}/5 ⭐'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status, String label) {
    Color color;
    switch (status) {
      case 'open':
        color = Colors.blue;
        break;
      case 'assigned':
        color = Colors.cyan;
        break;
      case 'in_progress':
        color = Colors.orange;
        break;
      case 'pending_parts':
      case 'pending_client':
        color = Colors.amber;
        break;
      case 'completed':
        color = Colors.green;
        break;
      case 'closed':
        color = Colors.grey;
        break;
      case 'cancelled':
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
    }

    return Chip(
      label: Text(label, style: const TextStyle(color: Colors.white)),
      backgroundColor: color,
    );
  }

  Widget _buildPriorityChip(String priority, String label) {
    Color color;
    switch (priority) {
      case 'urgent':
        color = Colors.red;
        break;
      case 'high':
        color = Colors.orange;
        break;
      case 'medium':
        color = Colors.blue;
        break;
      default:
        color = Colors.grey;
    }

    return Chip(
      label: Text(label),
      side: BorderSide(color: color),
    );
  }

  Widget _buildTypeChip(String type, String label) {
    IconData icon;
    switch (type) {
      case 'preventive':
        icon = Icons.build;
        break;
      case 'corrective':
        icon = Icons.warning;
        break;
      case 'installation':
        icon = Icons.add_circle;
        break;
      default:
        icon = Icons.help;
    }

    return Chip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
    );
  }

  Widget _buildInfoCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Theme.of(context).primaryColor),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const Divider(),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _coverageLabel(String value) {
    switch (value) {
      case 'covered':
        return 'Cubierto';
      case 'partial':
        return 'Parcial';
      case 'not_covered':
        return 'No cubierto';
      default:
        return 'Sin definir';
    }
  }

  String _slaLabel(String value) {
    switch (value) {
      case 'ok':
        return 'OK';
      case 'at_risk':
        return 'En riesgo';
      case 'breached':
        return 'Vencido';
      default:
        return 'Desconocido';
    }
  }

  void _handleAction(BuildContext context, String action) async {
    final provider = context.read<TicketsProvider>();
    final ticket = provider.selectedTicket;
    if (ticket == null) return;

    switch (action) {
      case 'status':
        final newStatus = await showDialog<String>(
          context: context,
          builder: (_) => StatusChangeDialog(currentStatus: ticket.status),
        );
        if (newStatus != null && mounted) {
          provider.changeStatus(ticket.id, newStatus);
        }
        break;

      case 'assign':
        final technicianId = await showDialog<String>(
          context: context,
          builder: (_) => const AssignTechnicianDialog(),
        );
        if (technicianId != null && mounted) {
          provider.assignTicket(ticket.id, technicianId);
        }
        break;

      case 'delete':
        final navigator = Navigator.of(context);
        final confirm = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('¿Eliminar ticket?'),
            content: const Text('Esta acción no se puede deshacer.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Eliminar'),
              ),
            ],
          ),
        );
        if (confirm == true && mounted) {
          final success = await provider.deleteTicket(ticket.id);
          if (success && mounted) {
            navigator.pop();
          }
        }
        break;
    }
  }
}
