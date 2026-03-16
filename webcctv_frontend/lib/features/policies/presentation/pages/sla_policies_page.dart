import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/token_manager.dart';

class SlaPoliciesPage extends StatefulWidget {
  const SlaPoliciesPage({super.key});

  @override
  State<SlaPoliciesPage> createState() => _SlaPoliciesPageState();
}

class _SlaPoliciesPageState extends State<SlaPoliciesPage> {
  final Dio _dio = Dio();
  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final token = await TokenManager.getToken();
      final response = await _dio.get(
        '${AppConfig.baseUrl}/sla/policies',
        options: Options(headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        }),
      );

      final payload = response.data;
      setState(() {
        _items = payload is List
            ? payload
            : (payload['data'] as List<dynamic>? ?? []);
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _openCreateDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const _CreateSlaPolicyDialog(),
    );
    if (result == true) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  'Políticas SLA',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _openCreateDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Nueva Política SLA'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Expanded(child: Center(child: CircularProgressIndicator())),
            if (_error != null && !_loading)
              Expanded(
                child: Center(
                  child: Text('Error cargando SLA: $_error'),
                ),
              ),
            if (!_loading && _error == null)
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = _items[index] as Map<String, dynamic>;
                      return Card(
                        child: ListTile(
                          title: Text(item['name']?.toString() ?? 'Sin nombre'),
                          subtitle: Text(
                            'Prioridad: ${item['priority'] ?? 'N/A'} · Tipo: ${item['ticket_type'] ?? 'N/A'}',
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Resp: ${item['response_hours'] ?? 0}h'),
                              Text('Res: ${item['resolution_hours'] ?? 0}h'),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CreateSlaPolicyDialog extends StatefulWidget {
  const _CreateSlaPolicyDialog();

  @override
  State<_CreateSlaPolicyDialog> createState() => _CreateSlaPolicyDialogState();
}

class _CreateSlaPolicyDialogState extends State<_CreateSlaPolicyDialog> {
  final _form = GlobalKey<FormState>();
  final _dio = Dio();
  final _name = TextEditingController();
  String _priority = 'medium';
  String _ticketType = 'corrective';
  final _responseHours = TextEditingController(text: '4');
  final _resolutionHours = TextEditingController(text: '24');
  bool _isDefault = false;
  bool _submitting = false;

  String? _required(String? value) =>
      value == null || value.isEmpty ? 'Requerido' : null;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final token = await TokenManager.getToken();
      await _dio.post(
        '${AppConfig.baseUrl}/sla/policies',
        data: {
          'name': _name.text,
          'priority': _priority,
          'ticket_type': _ticketType,
          'response_hours': int.tryParse(_responseHours.text) ?? 0,
          'resolution_hours': int.tryParse(_resolutionHours.text) ?? 0,
          'is_default': _isDefault,
          'active': true,
        },
        options: Options(headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        }),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo crear la política SLA')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Crear Política SLA'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Nombre *'),
                  validator: _required,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _priority,
                  decoration: const InputDecoration(labelText: 'Prioridad *'),
                  items: const [
                    DropdownMenuItem(value: 'low', child: Text('Baja')),
                    DropdownMenuItem(value: 'medium', child: Text('Media')),
                    DropdownMenuItem(value: 'high', child: Text('Alta')),
                    DropdownMenuItem(value: 'urgent', child: Text('Urgente')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _priority = value);
                  },
                ),
                DropdownButtonFormField<String>(
                  initialValue: _ticketType,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de ticket *',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'corrective',
                      child: Text('Correctivo'),
                    ),
                    DropdownMenuItem(
                      value: 'preventive',
                      child: Text('Preventivo'),
                    ),
                    DropdownMenuItem(
                      value: 'installation',
                      child: Text('Instalación'),
                    ),
                    DropdownMenuItem(value: 'other', child: Text('Otro')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _ticketType = value);
                  },
                ),
                TextFormField(
                  controller: _responseHours,
                  decoration: const InputDecoration(
                    labelText: 'Horas de respuesta *',
                  ),
                  keyboardType: TextInputType.number,
                  validator: _required,
                ),
                TextFormField(
                  controller: _resolutionHours,
                  decoration: const InputDecoration(
                    labelText: 'Horas de resolución *',
                  ),
                  keyboardType: TextInputType.number,
                  validator: _required,
                ),
                SwitchListTile(
                  value: _isDefault,
                  onChanged: (value) => setState(() => _isDefault = value),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Política default del tenant'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Guardando...' : 'Guardar'),
        ),
      ],
    );
  }
}
