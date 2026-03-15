import 'package:flutter/material.dart';
import '../../data/models/ticket_model.dart';

/// Widget que muestra el timeline de eventos de un ticket
class TicketTimelineWidget extends StatelessWidget {
  final List<TicketTimelineModel> timeline;

  const TicketTimelineWidget({super.key, required this.timeline});

  @override
  Widget build(BuildContext context) {
    if (timeline.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No hay eventos registrados',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: timeline.length,
      itemBuilder: (context, index) {
        final event = timeline[index];
        final isFirst = index == 0;
        final isLast = index == timeline.length - 1;

        return _TimelineItem(
          event: event,
          isFirst: isFirst,
          isLast: isLast,
        );
      },
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final TicketTimelineModel event;
  final bool isFirst;
  final bool isLast;

  const _TimelineItem({
    required this.event,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline indicator
          SizedBox(
            width: 48,
            child: Column(
              children: [
                // Top line
                if (!isFirst)
                  Container(
                    width: 2,
                    height: 16,
                    color: Colors.grey.shade300,
                  ),
                // Circle with icon
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _getEventColor(event.eventType),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _getEventIcon(event.eventType),
                    size: 16,
                    color: Colors.white,
                  ),
                ),
                // Bottom line
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: Colors.grey.shade300,
                    ),
                  ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _getEventTitle(event.eventType),
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        Text(
                          _formatDate(event.createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    if (event.userName != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'por ${event.userName}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                    // Description or values change
                    if (event.description != null) ...[
                      const SizedBox(height: 8),
                      Text(event.description!),
                    ],
                    if (event.oldValue != null && event.newValue != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Chip(
                            label: Text(
                              event.oldValue!,
                              style: const TextStyle(fontSize: 12),
                            ),
                            backgroundColor: Colors.grey.shade200,
                            visualDensity: VisualDensity.compact,
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(Icons.arrow_forward, size: 16),
                          ),
                          Chip(
                            label: Text(
                              event.newValue!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                            backgroundColor: Theme.of(context).primaryColor,
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getEventIcon(String eventType) {
    switch (eventType) {
      case 'created':
        return Icons.add_circle;
      case 'status_change':
        return Icons.swap_horiz;
      case 'assignment':
        return Icons.person_add;
      case 'comment':
        return Icons.comment;
      case 'update':
        return Icons.edit;
      default:
        return Icons.info;
    }
  }

  Color _getEventColor(String eventType) {
    switch (eventType) {
      case 'created':
        return Colors.green;
      case 'status_change':
        return Colors.blue;
      case 'assignment':
        return Colors.orange;
      case 'comment':
        return Colors.purple;
      case 'update':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  String _getEventTitle(String eventType) {
    switch (eventType) {
      case 'created':
        return 'Ticket Creado';
      case 'status_change':
        return 'Cambio de Estado';
      case 'assignment':
        return 'Asignación';
      case 'comment':
        return 'Comentario';
      case 'update':
        return 'Actualización';
      default:
        return 'Evento';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
