import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/inventory_provider.dart';

/// Diálogo para agregar un nuevo servidor NVR
class AddNvrDialog extends StatefulWidget {
  const AddNvrDialog({super.key});

  @override
  State<AddNvrDialog> createState() => _AddNvrDialogState();
}

class _AddNvrDialogState extends State<AddNvrDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _ipAddressController = TextEditingController();
  final _modelController = TextEditingController();
  final _serviceTagController = TextEditingController();
  final _processorController = TextEditingController();
  final _ramController = TextEditingController();
  final _osController = TextEditingController();
  final _vmsVersionController = TextEditingController();
  final _storageController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedEdition = 'Standard';
  int _cameraChannels = 0;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _ipAddressController.dispose();
    _modelController.dispose();
    _serviceTagController.dispose();
    _processorController.dispose();
    _ramController.dispose();
    _osController.dispose();
    _vmsVersionController.dispose();
    _storageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 600,
        constraints: const BoxConstraints(maxHeight: 700),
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
                  Icon(Icons.dns, color: Theme.of(context).colorScheme.onPrimaryContainer),
                  const SizedBox(width: 12),
                  Text(
                    'Agregar Servidor NVR',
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
                      // Información básica
                      Text('Información Básica', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'Nombre *',
                                hintText: 'Ej: NVR-1-HDNVR',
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
                                labelText: 'Código',
                                hintText: 'Ej: NVR001',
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
                            child: TextFormField(
                              controller: _ipAddressController,
                              decoration: const InputDecoration(
                                labelText: 'Dirección IP',
                                hintText: 'Ej: 192.168.1.100',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedEdition,
                              decoration: const InputDecoration(
                                labelText: 'Edición',
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(value: 'Standard', child: Text('Standard')),
                                DropdownMenuItem(value: 'Professional', child: Text('Professional')),
                                DropdownMenuItem(value: 'Enterprise', child: Text('Enterprise')),
                              ],
                              onChanged: (value) {
                                setState(() => _selectedEdition = value!);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      
                      // Hardware
                      Text('Hardware', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _modelController,
                              decoration: const InputDecoration(
                                labelText: 'Modelo',
                                hintText: 'Ej: PowerEdge R720',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _serviceTagController,
                              decoration: const InputDecoration(
                                labelText: 'Service Tag',
                                hintText: 'Ej: ABC1234',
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
                            flex: 2,
                            child: TextFormField(
                              controller: _processorController,
                              decoration: const InputDecoration(
                                labelText: 'Procesador',
                                hintText: 'Ej: Intel Xeon E5-2407',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _ramController,
                              decoration: const InputDecoration(
                                labelText: 'RAM (GB)',
                                hintText: 'Ej: 32',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _osController,
                              decoration: const InputDecoration(
                                labelText: 'Sistema Operativo',
                                hintText: 'Ej: Windows Server 2019',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _storageController,
                              decoration: const InputDecoration(
                                labelText: 'Almacenamiento (TB)',
                                hintText: 'Ej: 24',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      
                      // Software
                      Text('Software VMS', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _vmsVersionController,
                              decoration: const InputDecoration(
                                labelText: 'Versión VMS',
                                hintText: 'Ej: 7.14.0',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              initialValue: _cameraChannels.toString(),
                              decoration: const InputDecoration(
                                labelText: 'Canales de Cámara',
                                hintText: 'Ej: 64',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                              onChanged: (value) {
                                _cameraChannels = int.tryParse(value) ?? 0;
                              },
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
                        maxLines: 3,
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
                    onPressed: _isLoading ? null : _saveNvr,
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

  Future<void> _saveNvr() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final provider = context.read<InventoryProvider>();
      
      final data = {
        'name': _nameController.text,
        'code': _codeController.text.isEmpty ? null : _codeController.text,
        'ip_address': _ipAddressController.text.isEmpty ? null : _ipAddressController.text,
        'edition': _selectedEdition,
        'model': _modelController.text.isEmpty ? null : _modelController.text,
        'service_tag': _serviceTagController.text.isEmpty ? null : _serviceTagController.text,
        'processor': _processorController.text.isEmpty ? null : _processorController.text,
        'ram_gb': int.tryParse(_ramController.text) ?? 0,
        'os_name': _osController.text.isEmpty ? null : _osController.text,
        'vms_version': _vmsVersionController.text.isEmpty ? null : _vmsVersionController.text,
        'camera_channels': _cameraChannels,
        'total_storage_tb': double.tryParse(_storageController.text) ?? 0,
        'notes': _notesController.text.isEmpty ? null : _notesController.text,
      };

      final success = await provider.createNvrServer(data);
      
      if (mounted) {
        if (success) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Servidor NVR creado exitosamente')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(provider.error ?? 'Error al crear servidor NVR')),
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

/// Muestra el diálogo para agregar NVR
Future<bool?> showAddNvrDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (context) => const AddNvrDialog(),
  );
}
