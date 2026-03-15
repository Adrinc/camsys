import 'package:flutter/material.dart';

/// Diálogo para cambiar el estado de un ticket
class StatusChangeDialog extends StatefulWidget {
  final String currentStatus;

  const StatusChangeDialog({super.key, required this.currentStatus});

  @override
  State<StatusChangeDialog> createState() => _StatusChangeDialogState();
}

class _StatusChangeDialogState extends State<StatusChangeDialog> {
  late String _selectedStatus;

  // Definición de estados disponibles
  static const _statuses = [
    {'value': 'open', 'label': 'Abierto', 'color': Colors.blue},
    {'value': 'assigned', 'label': 'Asignado', 'color': Colors.cyan},
    {'value': 'in_progress', 'label': 'En Progreso', 'color': Colors.orange},
    {
      'value': 'pending_parts',
      'label': 'Pendiente Partes',
      'color': Colors.amber
    },
    {
      'value': 'pending_client',
      'label': 'Pendiente Cliente',
      'color': Colors.amber
    },
    {'value': 'completed', 'label': 'Completado', 'color': Colors.green},
    {'value': 'closed', 'label': 'Cerrado', 'color': Colors.grey},
    {'value': 'cancelled', 'label': 'Cancelado', 'color': Colors.red},
  ];

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.currentStatus;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cambiar Estado'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Selecciona el nuevo estado del ticket:',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ...(_statuses.map((status) => _buildStatusOption(
                  status['value'] as String,
                  status['label'] as String,
                  status['color'] as Color,
                ))),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _selectedStatus != widget.currentStatus
              ? () => Navigator.pop(context, _selectedStatus)
              : null,
          child: const Text('Cambiar'),
        ),
      ],
    );
  }

  Widget _buildStatusOption(String value, String label, Color color) {
    final isSelected = _selectedStatus == value;
    final isCurrent = widget.currentStatus == value;

    return InkWell(
      onTap: () => setState(() => _selectedStatus = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : null,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : null,
                ),
              ),
            ),
            if (isCurrent)
              const Chip(
                label: Text(
                  'Actual',
                  style: TextStyle(fontSize: 10),
                ),
                visualDensity: VisualDensity.compact,
              ),
            if (isSelected && !isCurrent)
              Icon(Icons.check_circle, color: color),
          ],
        ),
      ),
    );
  }
}
