import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tickets_provider.dart';

/// Widget para filtrar tickets por estado, tipo y prioridad
class TicketFilters extends StatelessWidget {
  const TicketFilters({super.key});

  // Opciones de estado
  static const _statusOptions = [
    {'value': null, 'label': 'Todos'},
    {'value': 'open', 'label': 'Abierto'},
    {'value': 'assigned', 'label': 'Asignado'},
    {'value': 'in_progress', 'label': 'En Progreso'},
    {'value': 'pending_parts', 'label': 'Pend. Partes'},
    {'value': 'pending_client', 'label': 'Pend. Cliente'},
    {'value': 'completed', 'label': 'Completado'},
    {'value': 'closed', 'label': 'Cerrado'},
    {'value': 'cancelled', 'label': 'Cancelado'},
  ];

  // Opciones de tipo
  static const _typeOptions = [
    {'value': null, 'label': 'Todos'},
    {'value': 'corrective', 'label': 'Correctivo'},
    {'value': 'preventive', 'label': 'Preventivo'},
    {'value': 'installation', 'label': 'Instalación'},
    {'value': 'other', 'label': 'Otro'},
  ];

  // Opciones de prioridad
  static const _priorityOptions = [
    {'value': null, 'label': 'Todas'},
    {'value': 'urgent', 'label': 'Urgente'},
    {'value': 'high', 'label': 'Alta'},
    {'value': 'medium', 'label': 'Media'},
    {'value': 'low', 'label': 'Baja'},
  ];

  static const _slaOptions = [
    {'value': null, 'label': 'Todos'},
    {'value': 'ok', 'label': 'OK'},
    {'value': 'at_risk', 'label': 'En Riesgo'},
    {'value': 'breached', 'label': 'Vencido'},
    {'value': 'unknown', 'label': 'Sin SLA'},
  ];

  static const _coverageOptions = [
    {'value': null, 'label': 'Todos'},
    {'value': 'covered', 'label': 'Cubierto'},
    {'value': 'partial', 'label': 'Parcial'},
    {'value': 'not_covered', 'label': 'No Cubierto'},
    {'value': 'unknown', 'label': 'Sin Definir'},
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<TicketsProvider>(
      builder: (context, provider, _) {
        final hasFilters = provider.statusFilter != null ||
            provider.typeFilter != null ||
            provider.priorityFilter != null ||
            provider.slaStatusFilter != null ||
            provider.coverageStatusFilter != null;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.filter_list, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Filtros',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const Spacer(),
                    if (hasFilters)
                      TextButton.icon(
                        onPressed: () => provider.clearFilters(),
                        icon: const Icon(Icons.clear, size: 16),
                        label: const Text('Limpiar'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  children: [
                    // Filtro de estado
                    _FilterDropdown(
                      label: 'Estado',
                      value: provider.statusFilter,
                      options: _statusOptions,
                      onChanged: (value) => provider.setStatusFilter(value),
                    ),
                    // Filtro de tipo
                    _FilterDropdown(
                      label: 'Tipo',
                      value: provider.typeFilter,
                      options: _typeOptions,
                      onChanged: (value) => provider.setTypeFilter(value),
                    ),
                    // Filtro de prioridad
                    _FilterDropdown(
                      label: 'Prioridad',
                      value: provider.priorityFilter,
                      options: _priorityOptions,
                      onChanged: (value) => provider.setPriorityFilter(value),
                    ),
                    _FilterDropdown(
                      label: 'SLA',
                      value: provider.slaStatusFilter,
                      options: _slaOptions,
                      onChanged: (value) => provider.setSlaStatusFilter(value),
                    ),
                    _FilterDropdown(
                      label: 'Cobertura',
                      value: provider.coverageStatusFilter,
                      options: _coverageOptions,
                      onChanged: (value) =>
                          provider.setCoverageStatusFilter(value),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  final String label;
  final String? value;
  final List<Map<String, String?>> options;
  final ValueChanged<String?> onChanged;

  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 4),
        DropdownButton<String?>(
          value: value,
          items: options.map((option) {
            return DropdownMenuItem<String?>(
              value: option['value'],
              child: Text(option['label'] ?? ''),
            );
          }).toList(),
          onChanged: onChanged,
          underline: Container(
            height: 1,
            color: Colors.grey.shade300,
          ),
          isDense: true,
        ),
      ],
    );
  }
}
