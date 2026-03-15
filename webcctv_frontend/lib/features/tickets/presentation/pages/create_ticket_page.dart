import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tickets_provider.dart';

/// Página para crear un nuevo ticket
class CreateTicketPage extends StatefulWidget {
  const CreateTicketPage({super.key});

  @override
  State<CreateTicketPage> createState() => _CreateTicketPageState();
}

class _CreateTicketPageState extends State<CreateTicketPage> {
  final _formKey = GlobalKey<FormState>();

  String _type = 'corrective';
  String _priority = 'medium';
  String _clientId = '';
  String _siteId = '';
  String? _equipmentId;
  String _title = '';
  String _description = '';

  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuevo Ticket'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tipo de ticket
              Text(
                'Tipo de Ticket',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'corrective',
                    label: Text('Correctivo'),
                    icon: Icon(Icons.warning),
                  ),
                  ButtonSegment(
                    value: 'preventive',
                    label: Text('Preventivo'),
                    icon: Icon(Icons.build),
                  ),
                  ButtonSegment(
                    value: 'installation',
                    label: Text('Instalación'),
                    icon: Icon(Icons.add_circle),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) {
                  setState(() => _type = selection.first);
                },
              ),
              const SizedBox(height: 24),

              // Prioridad
              Text(
                'Prioridad',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'low',
                    label: Text('Baja'),
                  ),
                  ButtonSegment(
                    value: 'medium',
                    label: Text('Media'),
                  ),
                  ButtonSegment(
                    value: 'high',
                    label: Text('Alta'),
                  ),
                  ButtonSegment(
                    value: 'urgent',
                    label: Text('Urgente'),
                  ),
                ],
                selected: {_priority},
                onSelectionChanged: (selection) {
                  setState(() => _priority = selection.first);
                },
              ),
              const SizedBox(height: 24),

              // Cliente ID (simplificado - en producción sería un dropdown)
              TextFormField(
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
              ),
              const SizedBox(height: 16),

              // Site ID
              TextFormField(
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
              ),
              const SizedBox(height: 16),

              // Equipment ID (opcional)
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'ID del Equipo (Opcional)',
                  hintText: 'UUID del equipo',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.videocam),
                ),
                onSaved: (value) =>
                    _equipmentId = value?.isNotEmpty == true ? value : null,
              ),
              const SizedBox(height: 24),

              // Título
              TextFormField(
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
              ),
              const SizedBox(height: 16),

              // Descripción
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  hintText: 'Detalles adicionales del problema...',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 5,
                maxLength: 2000,
                onSaved: (value) => _description = value ?? '',
              ),
              const SizedBox(height: 32),

              // Botones
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _isSubmitting ? null : _submitForm,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save),
                      label:
                          Text(_isSubmitting ? 'Creando...' : 'Crear Ticket'),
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

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isSubmitting = true);

    final provider = context.read<TicketsProvider>();
    final ticket = await provider.createTicket(
      clientId: _clientId,
      siteId: _siteId,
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
      Navigator.pop(context);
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
