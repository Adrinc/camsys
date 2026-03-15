import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/camera_model.dart';
import '../providers/inventory_provider.dart';

/// Di?logo para agregar una nueva c?mara
class AddCameraDialog extends StatefulWidget {
  const AddCameraDialog({super.key});

  @override
  State<AddCameraDialog> createState() => _AddCameraDialogState();
}

class _AddCameraDialogState extends State<AddCameraDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _ipAddressController = TextEditingController();
  final _serialNumberController = TextEditingController();
  final _resolutionController = TextEditingController();
  final _ipsController = TextEditingController();
  final _areaController = TextEditingController();
  final _zoneController = TextEditingController();
  final _notesController = TextEditingController();

  CameraType _selectedType = CameraType.dome;
  String? _selectedNvrId;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _ipAddressController.dispose();
    _serialNumberController.dispose();
    _resolutionController.dispose();
    _ipsController.dispose();
    _areaController.dispose();
    _zoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryProvider>();
    
    return Dialog(
      child: Container(
        width: 600,
        constraints: const BoxConstraints(maxHeight: 650),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  Icon(Icons.videocam, color: Theme.of(context).colorScheme.onPrimaryContainer),
                  const SizedBox(width: 12),
                  Text(
                    'Agregar C?mara',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            
            // Form
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Informaci?n b?sica
                      Text('Informaci?n B?sica', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'Nombre *',
                                hintText: 'Ej: C?mara Entrada Principal',
                                border: OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'El nombre es requerido';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _codeController,
                              decoration: const InputDecoration(
                                labelText: 'C?digo',
                                hintText: 'Ej: CAM001',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<CameraType>(
                              initialValue: _selectedType,
                              decoration: const InputDecoration(
                                labelText: 'Tipo de C?mara',
                                border: OutlineInputBorder(),
                              ),
                              items: CameraType.values.map((type) {
                                return DropdownMenuItem(
                                  value: type,
                                  child: Text(type.displayName),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() => _selectedType = value!);
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedNvrId,
                              decoration: const InputDecoration(
                                labelText: 'Servidor NVR',
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                const DropdownMenuItem(value: null, child: Text('Sin asignar')),
                                ...provider.nvrServers.map((nvr) {
                                  return DropdownMenuItem(
                                    value: nvr.id,
                                    child: Text(nvr.name),
                                  );
                                }),
                              ],
                              onChanged: (value) {
                                setState(() => _selectedNvrId = value);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      
                      // Red
                      Text('Configuraci?n de Red', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _ipAddressController,
                              decoration: const InputDecoration(
                                labelText: 'Direcci?n IP',
                                hintText: 'Ej: 192.168.1.101',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _serialNumberController,
                              decoration: const InputDecoration(
                                labelText: 'N?mero de Serie',
                                hintText: 'Ej: SN123456789',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      
                      // Especificaciones
                      Text('Especificaciones', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _resolutionController,
                              decoration: const InputDecoration(
                                labelText: 'Resoluci?n',
                                hintText: 'Ej: 1920x1080',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _ipsController,
                              decoration: const InputDecoration(
                                labelText: 'IPS',
                                hintText: 'Ej: 30',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      
                      // Ubicaci?n
                      Text('Ubicaci?n', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _areaController,
                              decoration: const InputDecoration(
                                labelText: '?rea',
                                hintText: 'Ej: Almac?n',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _zoneController,
                              decoration: const InputDecoration(
                                labelText: 'Zona',
                                hintText: 'Ej: Zona Norte',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      
                      // Notas
                      TextFormField(
                        controller: _notesController,
                        decoration: const InputDecoration(
                          labelText: 'Notas',
                          hintText: 'Observaciones adicionales...',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            // Actions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _saveCamera,
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Guardar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveCamera() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final provider = context.read<InventoryProvider>();
      
      final data = {
        'name': _nameController.text,
        'code': _codeController.text.isEmpty ? null : _codeController.text,
        'camera_type': _selectedType.value,
        'nvr_server_id': _selectedNvrId,
        'ip_address': _ipAddressController.text.isEmpty ? null : _ipAddressController.text,
        'serial_number': _serialNumberController.text.isEmpty ? null : _serialNumberController.text,
        'resolution': _resolutionController.text.isEmpty ? null : _resolutionController.text,
        'ips': int.tryParse(_ipsController.text) ?? 0,
        'area': _areaController.text.isEmpty ? null : _areaController.text,
        'zone': _zoneController.text.isEmpty ? null : _zoneController.text,
        'notes': _notesController.text.isEmpty ? null : _notesController.text,
      };

      final success = await provider.createCamera(data);
      
      if (mounted) {
        if (success) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('C?mara creada exitosamente')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(provider.error ?? 'Error al crear c?mara')),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

/// Muestra el di?logo para agregar c?mara
Future<bool?> showAddCameraDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (context) => const AddCameraDialog(),
  );
}
