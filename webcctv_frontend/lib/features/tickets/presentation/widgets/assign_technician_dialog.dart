import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tickets_provider.dart';

/// Diálogo para asignar un técnico a un ticket
class AssignTechnicianDialog extends StatefulWidget {
  const AssignTechnicianDialog({super.key});

  @override
  State<AssignTechnicianDialog> createState() => _AssignTechnicianDialogState();
}

class _AssignTechnicianDialogState extends State<AssignTechnicianDialog> {
  String? _selectedTechnicianId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTechnicians();
  }

  Future<void> _loadTechnicians() async {
    await context.read<TicketsProvider>().loadTechniciansWorkload();
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Asignar Técnico'),
      content: SizedBox(
        width: 400,
        child: Consumer<TicketsProvider>(
          builder: (context, provider, _) {
            if (_isLoading) {
              return const SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final technicians = provider.techniciansWorkload;

            if (technicians.isEmpty) {
              return const SizedBox(
                height: 200,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.person_off, size: 48, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No hay técnicos disponibles',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selecciona un técnico para asignar el ticket:',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: technicians.length,
                    itemBuilder: (context, index) {
                      final tech = technicians[index];
                      final isSelected =
                          _selectedTechnicianId == tech.technicianId;

                      return _TechnicianCard(
                        technicianId: tech.technicianId,
                        name: tech.technicianName ?? 'Sin nombre',
                        email: tech.technicianEmail,
                        activeTickets: tech.activeTickets,
                        urgentTickets: tech.urgentTickets,
                        highTickets: tech.highTickets,
                        isSelected: isSelected,
                        onTap: () {
                          setState(() {
                            _selectedTechnicianId = tech.technicianId;
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _selectedTechnicianId != null
              ? () => Navigator.pop(context, _selectedTechnicianId)
              : null,
          child: const Text('Asignar'),
        ),
      ],
    );
  }
}

class _TechnicianCard extends StatelessWidget {
  final String technicianId;
  final String name;
  final String? email;
  final int activeTickets;
  final int urgentTickets;
  final int highTickets;
  final bool isSelected;
  final VoidCallback onTap;

  const _TechnicianCard({
    required this.technicianId,
    required this.name,
    this.email,
    required this.activeTickets,
    required this.urgentTickets,
    required this.highTickets,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Determinar la disponibilidad basada en la carga de trabajo
    final workloadLevel = _getWorkloadLevel();

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isSelected
          ? Theme.of(context).primaryColor.withValues(alpha: 0.1)
          : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color:
              isSelected ? Theme.of(context).primaryColor : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                backgroundColor: Theme.of(context).primaryColor,
                child: Text(
                  name[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (email != null)
                      Text(
                        email!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    const SizedBox(height: 4),
                    // Workload indicators
                    Row(
                      children: [
                        _buildBadge(
                          '$activeTickets activos',
                          workloadLevel.color,
                        ),
                        const SizedBox(width: 4),
                        if (urgentTickets > 0)
                          _buildBadge(
                            '$urgentTickets urgentes',
                            Colors.red,
                          ),
                        if (highTickets > 0)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: _buildBadge(
                              '$highTickets alta',
                              Colors.orange,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              // Workload indicator
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: workloadLevel.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  workloadLevel.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: workloadLevel.color,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Selection indicator
              if (isSelected)
                Icon(
                  Icons.check_circle,
                  color: Theme.of(context).primaryColor,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, color: color),
      ),
    );
  }

  ({String label, Color color}) _getWorkloadLevel() {
    if (activeTickets == 0) {
      return (label: 'Disponible', color: Colors.green);
    } else if (activeTickets <= 3) {
      return (label: 'Baja carga', color: Colors.teal);
    } else if (activeTickets <= 6) {
      return (label: 'Carga media', color: Colors.orange);
    } else {
      return (label: 'Carga alta', color: Colors.red);
    }
  }
}
