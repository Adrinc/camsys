import 'package:flutter/material.dart';
import '../../data/models/models.dart';

/// Tarjeta de ticket para la lista
class TicketCard extends StatelessWidget {
  final TicketModel ticket;
  final VoidCallback? onTap;

  const TicketCard({
    super.key,
    required this.ticket,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header con número y estado
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color:
                          Theme.of(context).primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      ticket.ticketNumber,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildPriorityBadge(ticket.priority),
                  const Spacer(),
                  if (ticket.slaStatus != null) ...[
                    _buildMiniBadge(
                      _slaLabel(ticket.slaStatus!),
                      _slaColor(ticket.slaStatus!),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (ticket.coverageStatus != null) ...[
                    _buildMiniBadge(
                      _coverageLabel(ticket.coverageStatus!),
                      _coverageColor(ticket.coverageStatus!),
                    ),
                    const SizedBox(width: 6),
                  ],
                  _buildStatusBadge(ticket.status, ticket.statusLabel),
                ],
              ),
              const SizedBox(height: 12),

              // Título
              Text(
                ticket.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),

              // Descripción (si existe)
              if (ticket.description != null &&
                  ticket.description!.isNotEmpty) ...[
                Text(
                  ticket.description!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
              ],

              // Footer con información adicional
              Row(
                children: [
                  // Tipo
                  _buildIconLabel(
                    ticket.type == 'preventive' ? Icons.build : Icons.warning,
                    ticket.typeLabel,
                    ticket.type == 'preventive' ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 16),

                  // Cliente
                  if (ticket.clientName != null) ...[
                    _buildIconLabel(
                      Icons.business,
                      ticket.clientName!,
                      Colors.grey,
                    ),
                    const SizedBox(width: 16),
                  ],

                  const Spacer(),

                  // Asignado
                  if (ticket.assignedToName != null)
                    _buildIconLabel(
                      Icons.person,
                      ticket.assignedToName!,
                      Colors.blue,
                    ),

                  // Fecha
                  Text(
                    _formatDate(ticket.createdAt),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, String label) {
    Color backgroundColor;
    Color textColor = Colors.white;

    switch (status) {
      case 'open':
        backgroundColor = Colors.blue;
        break;
      case 'assigned':
        backgroundColor = Colors.cyan;
        break;
      case 'in_progress':
        backgroundColor = Colors.orange;
        break;
      case 'pending_parts':
      case 'pending_client':
        backgroundColor = Colors.amber;
        textColor = Colors.black87;
        break;
      case 'completed':
        backgroundColor = Colors.green;
        break;
      case 'closed':
        backgroundColor = Colors.grey;
        break;
      case 'cancelled':
        backgroundColor = Colors.red;
        break;
      default:
        backgroundColor = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildPriorityBadge(String priority) {
    Color color;
    IconData icon;

    switch (priority) {
      case 'urgent':
        color = Colors.red;
        icon = Icons.priority_high;
        break;
      case 'high':
        color = Colors.orange;
        icon = Icons.arrow_upward;
        break;
      case 'medium':
        color = Colors.blue;
        icon = Icons.remove;
        break;
      default:
        color = Colors.grey;
        icon = Icons.arrow_downward;
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Icon(icon, size: 16, color: color),
    );
  }

  Widget _buildIconLabel(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  String _slaLabel(String value) {
    switch (value) {
      case 'ok':
        return 'SLA OK';
      case 'at_risk':
        return 'SLA Riesgo';
      case 'breached':
        return 'SLA Vencido';
      default:
        return 'SLA N/A';
    }
  }

  Color _slaColor(String value) {
    switch (value) {
      case 'ok':
        return Colors.green;
      case 'at_risk':
        return Colors.orange;
      case 'breached':
        return Colors.red;
      default:
        return Colors.grey;
    }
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
        return 'Sin cobertura';
    }
  }

  Color _coverageColor(String value) {
    switch (value) {
      case 'covered':
        return Colors.green;
      case 'partial':
        return Colors.orange;
      case 'not_covered':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 60) {
      return 'Hace ${diff.inMinutes}m';
    } else if (diff.inHours < 24) {
      return 'Hace ${diff.inHours}h';
    } else if (diff.inDays < 7) {
      return 'Hace ${diff.inDays}d';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
