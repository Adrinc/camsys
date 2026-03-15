import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/storage_provider.dart' as storage_provider;
import '../../data/models/storage_provider_model.dart';
import '../../data/models/storage_provider_model.dart' as models;

/// Diálogo para gestionar configuraciones de un storage provider
class StorageConfigurationsDialog extends StatefulWidget {
  final StorageProviderModel provider;

  const StorageConfigurationsDialog({
    super.key,
    required this.provider,
  });

  @override
  State<StorageConfigurationsDialog> createState() =>
      _StorageConfigurationsDialogState();
}

class _StorageConfigurationsDialogState
    extends State<StorageConfigurationsDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<storage_provider.StorageManagementProvider>(
        context,
        listen: false,
      );
      provider.loadConfigurations(widget.provider.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 800,
        height: 600,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Configuraciones de ${widget.provider.name}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: Consumer<storage_provider.StorageManagementProvider>(
                builder: (context, provider, child) {
                  final configs = provider.getConfigurations(widget.provider.id);

                  if (provider.isLoading && configs.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (configs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.settings, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text('No hay configuraciones'),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => _showCreateConfigDialog(context),
                            icon: const Icon(Icons.add),
                            label: const Text('Crear Configuración'),
                          ),
                        ],
                      ),
                    );
                  }

                  return Column(
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: () => _showCreateConfigDialog(context),
                          icon: const Icon(Icons.add),
                          label: const Text('Nueva Configuración'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: ListView.builder(
                          itemCount: configs.length,
                          itemBuilder: (context, index) {
                            final config = configs[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                title: Text(config.name),
                                subtitle: config.description != null
                                    ? Text(config.description!)
                                    : null,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (config.isDefault)
                                      const Chip(
                                        label: Text('Predeterminado'),
                                        backgroundColor: Colors.amber,
                                      ),
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () =>
                                          _showEditConfigDialog(context, config),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                      onPressed: () =>
                                          _showDeleteConfigConfirmation(
                                            context,
                                            config,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateConfigDialog(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StorageConfigurationFormPage(
          providerId: widget.provider.id,
        ),
      ),
    );
  }

  void _showEditConfigDialog(
    BuildContext context,
    models.StorageConfigurationModel config,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StorageConfigurationFormPage(
          providerId: widget.provider.id,
          configuration: config,
        ),
      ),
    );
  }

  void _showDeleteConfigConfirmation(
    BuildContext context,
    models.StorageConfigurationModel config,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar Configuración'),
        content: Text('¿Está seguro de eliminar "${config.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final provider = Provider.of<
                  storage_provider.StorageManagementProvider>(
                context,
                listen: false,
              );

              final success = await provider.deleteConfiguration(
                config.id,
                widget.provider.id,
              );

              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }

              if (!context.mounted) return;

              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Configuración eliminada exitosamente'),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      provider.error ?? 'Error al eliminar configuración',
                    ),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}

/// Página de formulario para crear/editar configuración de storage
class StorageConfigurationFormPage extends StatefulWidget {
  final String providerId;
  final models.StorageConfigurationModel? configuration;

  const StorageConfigurationFormPage({
    super.key,
    required this.providerId,
    this.configuration,
  });

  @override
  State<StorageConfigurationFormPage> createState() =>
      _StorageConfigurationFormPageState();
}

class _StorageConfigurationFormPageState
    extends State<StorageConfigurationFormPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  final Map<String, TextEditingController> _settingsControllers = {};

  bool _isActive = true;
  bool _isDefault = false;

  @override
  void initState() {
    super.initState();
    final config = widget.configuration;
    _nameController = TextEditingController(text: config?.name ?? '');
    _descriptionController = TextEditingController(
      text: config?.description ?? '',
    );

    if (config != null) {
      _isActive = config.isActive;
      _isDefault = config.isDefault;

      // Inicializar controllers con los settings existentes
      for (var entry in config.settings.entries) {
        _settingsControllers[entry.key] = TextEditingController(
          text: entry.value.toString(),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    for (var controller in _settingsControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.configuration == null
              ? 'Crear Configuración'
              : 'Editar Configuración',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nombre *',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'El nombre es requerido';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),
            const Text(
              'Configuración',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ..._buildSettingsFields(),
            const SizedBox(height: 24),
            SwitchListTile(
              title: const Text('Activo'),
              value: _isActive,
              onChanged: (value) {
                setState(() {
                  _isActive = value;
                });
              },
            ),
            SwitchListTile(
              title: const Text('Predeterminado'),
              value: _isDefault,
              onChanged: (value) {
                setState(() {
                  _isDefault = value;
                });
              },
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _handleSubmit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                widget.configuration == null
                    ? 'Crear Configuración'
                    : 'Guardar Cambios',
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSettingsFields() {
    if (_settingsControllers.isEmpty && widget.configuration == null) {
      // Si no hay configuración previa, mostrar campos básicos
      return [
        TextFormField(
          key: const ValueKey('setting_key_0'),
          decoration: const InputDecoration(
            labelText: 'Clave',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) {
            if (value.isNotEmpty && !_settingsControllers.containsKey(value)) {
              setState(() {
                _settingsControllers[value] = TextEditingController();
              });
            }
          },
        ),
      ];
    }

    return _settingsControllers.entries.map((entry) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(entry.key),
            ),
            Expanded(
              flex: 3,
              child: TextFormField(
                controller: entry.value,
                decoration: InputDecoration(
                  labelText: entry.key,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Construir settings
    final settings = <String, dynamic>{};
    for (var entry in _settingsControllers.entries) {
      if (entry.value.text.trim().isNotEmpty) {
        settings[entry.key] = entry.value.text.trim();
      }
    }

    final provider = Provider.of<storage_provider.StorageManagementProvider>(
      context,
      listen: false,
    );
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    final request = models.CreateStorageConfigurationRequest(
      providerId: widget.providerId,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      settings: settings,
      isActive: _isActive,
      isDefault: _isDefault,
    );

    bool success;
    if (widget.configuration == null) {
      success = await provider.createConfiguration(request);
    } else {
      success = await provider.updateConfiguration(
        widget.configuration!.id,
        request,
      );
    }

    if (!mounted) return;

    if (success) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.configuration == null
                ? 'Configuración creada exitosamente'
                : 'Configuración actualizada exitosamente',
          ),
        ),
      );
      Navigator.of(context).pop();
    } else {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(provider.error ?? 'Error al guardar configuración'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
