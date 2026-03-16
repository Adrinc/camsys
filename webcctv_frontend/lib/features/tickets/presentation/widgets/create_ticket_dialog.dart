import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tickets_provider.dart';

/// Diálogo modal para crear un nuevo ticket
class CreateTicketDialog extends StatefulWidget {
  const CreateTicketDialog({super.key});

  /// Muestra el diálogo y retorna true si se creó el ticket exitosamente
  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const CreateTicketDialog(),
    );
  }

  @override
  State<CreateTicketDialog> createState() => _CreateTicketDialogState();
}

class _CreateTicketDialogState extends State<CreateTicketDialog> {
  final _formKey = GlobalKey<FormState>();

  String _type = 'corrective';
  String _priority = 'medium';
  String _clientId = '';
  String _siteId = '';
  String? _policyId;
  String? _equipmentId;
  String _title = '';
  String _description = '';

  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth > 800 ? 700.0 : screenWidth * 0.9;

    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: dialogWidth,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.confirmation_number,
                    color: theme.colorScheme.onPrimary,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Nuevo Ticket',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.close, color: theme.colorScheme.onPrimary),
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ],
              ),
            ),

            // Form content (scrollable)
            Flexible(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tipo de ticket
                      Text(
                        'Tipo de Ticket',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      _buildTypeSelector(),
                      const SizedBox(height: 24),

                      // Prioridad
                      Text(
                        'Prioridad',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      _buildPrioritySelector(),
                      const SizedBox(height: 24),

                      // Cliente y Sitio en una fila (si hay espacio)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth > 500) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: _buildClientField()),
                                const SizedBox(width: 16),
                                Expanded(child: _buildSiteField()),
                              ],
                            );
                          } else {
                            return Column(
                              children: [
                                _buildClientField(),
                                const SizedBox(height: 16),
                                _buildSiteField(),
                              ],
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // Póliza (opcional)
                      _buildPolicyField(),
                      const SizedBox(height: 16),

                      // Equipment ID (opcional)
                      _buildEquipmentField(),
                      const SizedBox(height: 24),

                      // Título
                      _buildTitleField(),
                      const SizedBox(height: 16),

                      // Descripción
                      _buildDescriptionField(),
                    ],
                  ),
                ),
              ),
            ),

            // Actions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.2),
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.pop(context, false),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _isSubmitting ? null : _submitForm,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save),
                    label: Text(_isSubmitting ? 'Creando...' : 'Crear Ticket'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildTypeChip(
            'corrective', 'Correctivo', Icons.warning, Colors.orange),
        _buildTypeChip('preventive', 'Preventivo', Icons.build, Colors.blue),
        _buildTypeChip(
            'installation', 'Instalación', Icons.add_circle, Colors.green),
        _buildTypeChip('emergency', 'Emergencia', Icons.emergency, Colors.red),
      ],
    );
  }

  Widget _buildTypeChip(
      String value, String label, IconData icon, Color color) {
    final isSelected = _type == value;
    return FilterChip(
      selected: isSelected,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: isSelected ? Colors.white : color),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
      onSelected: (selected) {
        if (selected) setState(() => _type = value);
      },
      selectedColor: color,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : null,
      ),
    );
  }

  Widget _buildPrioritySelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildPriorityChip('low', 'Baja', Colors.grey),
        _buildPriorityChip('medium', 'Media', Colors.blue),
        _buildPriorityChip('high', 'Alta', Colors.orange),
        _buildPriorityChip('urgent', 'Urgente', Colors.red),
      ],
    );
  }

  Widget _buildPriorityChip(String value, String label, Color color) {
    final isSelected = _priority == value;
    return FilterChip(
      selected: isSelected,
      label: Text(label),
      onSelected: (selected) {
        if (selected) setState(() => _priority = value);
      },
      selectedColor: color,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : null,
      ),
    );
  }

  Widget _buildClientField() {
    return TextFormField(
      decoration: const InputDecoration(
        labelText: 'ID del Cliente *',
        hintText: 'UUID del cliente',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.business),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'El cliente es requerido';
        }
        return null;
      },
      onSaved: (value) => _clientId = value ?? '',
    );
  }

  Widget _buildSiteField() {
    return TextFormField(
      decoration: const InputDecoration(
        labelText: 'ID del Sitio *',
        hintText: 'UUID del sitio',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.location_on),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'El sitio es requerido';
        }
        return null;
      },
      onSaved: (value) => _siteId = value ?? '',
    );
  }

  Widget _buildEquipmentField() {
    return TextFormField(
      decoration: const InputDecoration(
        labelText: 'ID del Equipo (Opcional)',
        hintText: 'UUID del equipo',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.videocam),
      ),
      onSaved: (value) =>
          _equipmentId = value?.isNotEmpty == true ? value : null,
    );
  }

  Widget _buildPolicyField() {
    return TextFormField(
      decoration: const InputDecoration(
        labelText: 'ID de Póliza (Opcional)',
        hintText: 'UUID de la póliza',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.policy),
      ),
      onSaved: (value) => _policyId = value?.isNotEmpty == true ? value : null,
    );
  }

  Widget _buildTitleField() {
    return TextFormField(
      decoration: const InputDecoration(
        labelText: 'Título *',
        hintText: 'Descripción breve del problema',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.title),
      ),
      maxLength: 200,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'El título es requerido';
        }
        if (value.length < 5) {
          return 'El título debe tener al menos 5 caracteres';
        }
        return null;
      },
      onSaved: (value) => _title = value ?? '',
    );
  }

  Widget _buildDescriptionField() {
    return TextFormField(
      decoration: const InputDecoration(
        labelText: 'Descripción',
        hintText: 'Detalles adicionales del problema...',
        border: OutlineInputBorder(),
        alignLabelWithHint: true,
      ),
      maxLines: 4,
      maxLength: 2000,
      onSaved: (value) => _description = value ?? '',
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isSubmitting = true);

    final provider = context.read<TicketsProvider>();
    final ticket = await provider.createTicket(
      clientId: _clientId,
      siteId: _siteId,
      policyId: _policyId,
      equipmentId: _equipmentId,
      type: _type,
      priority: _priority,
      title: _title,
      description: _description.isNotEmpty ? _description : null,
    );

    setState(() => _isSubmitting = false);

    if (ticket != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ticket ${ticket.ticketNumber} creado exitosamente'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } else if (provider.error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${provider.error}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
