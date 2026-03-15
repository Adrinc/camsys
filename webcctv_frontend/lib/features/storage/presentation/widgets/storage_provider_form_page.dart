import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/storage_provider.dart' as storage_provider;
import '../../data/models/storage_provider_model.dart';

/// Página de formulario para crear/editar storage provider
class StorageProviderFormPage extends StatefulWidget {
  final StorageProviderModel? provider;

  const StorageProviderFormPage({super.key, this.provider});

  @override
  State<StorageProviderFormPage> createState() =>
      _StorageProviderFormPageState();
}

class _StorageProviderFormPageState extends State<StorageProviderFormPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _codeController;
  late TextEditingController _descriptionController;

  bool _isActive = true;
  Map<String, dynamic> _configuration = {};

  // Controllers para configuración específica según el tipo
  final Map<String, TextEditingController> _configControllers = {};

  @override
  void initState() {
    super.initState();
    final provider = widget.provider;
    _nameController = TextEditingController(text: provider?.name ?? '');
    _codeController = TextEditingController(text: provider?.code ?? '');
    _descriptionController =
        TextEditingController(text: provider?.description ?? '');

    if (provider != null) {
      _isActive = provider.isActive;
      _configuration = provider.configuration ?? {};
    }

    // Inicializar controllers de configuración según el código del proveedor
    _initializeConfigControllers();
  }

  void _initializeConfigControllers() {
    final code = _codeController.text.toLowerCase();

    // Limpiar controllers existentes
    for (var controller in _configControllers.values) {
      controller.dispose();
    }
    _configControllers.clear();

    // Configuraciones comunes para diferentes proveedores
    if (code == 'minio' || code == 'aws_s3' || code == 'google_cloud') {
      _configControllers['endpoint'] = TextEditingController(
        text: _configuration['endpoint'] ?? '',
      );
      _configControllers['access_key'] = TextEditingController(
        text: _configuration['access_key'] ?? '',
      );
      _configControllers['secret_key'] = TextEditingController(
        text: _configuration['secret_key'] ?? '',
      );
      _configControllers['bucket'] = TextEditingController(
        text: _configuration['bucket'] ?? '',
      );
      _configControllers['region'] = TextEditingController(
        text: _configuration['region'] ?? '',
      );
    } else if (code == 'pocketbase') {
      _configControllers['base_url'] = TextEditingController(
        text: _configuration['base_url'] ?? '',
      );
      _configControllers['email'] = TextEditingController(
        text: _configuration['email'] ?? '',
      );
      _configControllers['password'] = TextEditingController(
        text: _configuration['password'] ?? '',
      );
      _configControllers['database_name'] = TextEditingController(
        text: _configuration['database_name'] ?? '',
      );
      _configControllers['bucket_name'] = TextEditingController(
        text: _configuration['bucket_name'] ?? '',
      );
    } else if (code == 'cloudinary') {
      _configControllers['cloud_name'] = TextEditingController(
        text: _configuration['cloud_name'] ?? '',
      );
      _configControllers['api_key'] = TextEditingController(
        text: _configuration['api_key'] ?? '',
      );
      _configControllers['api_secret'] = TextEditingController(
        text: _configuration['api_secret'] ?? '',
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _descriptionController.dispose();
    for (var controller in _configControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.provider == null ? 'Crear Proveedor' : 'Editar Proveedor',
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
                hintText: 'Ej: MinIO Object Storage',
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
              controller: _codeController,
              decoration: const InputDecoration(
                labelText: 'Código *',
                hintText: 'minio, pocketbase, aws_s3, etc.',
                border: OutlineInputBorder(),
              ),
              enabled: widget.provider == null,
              onChanged: (value) {
                // Reinicializar controllers cuando cambia el código
                setState(() {
                  _initializeConfigControllers();
                });
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'El código es requerido';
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
            // Configuración específica según el tipo
            _buildConfigurationFields(),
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
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _handleSubmit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                widget.provider == null ? 'Crear Proveedor' : 'Guardar Cambios',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfigurationFields() {
    final code = _codeController.text.toLowerCase();

    if (code.isEmpty) {
      return const SizedBox.shrink();
    }

    if (code == 'minio' || code == 'aws_s3' || code == 'google_cloud') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Configuración',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['endpoint'],
            decoration: const InputDecoration(
              labelText: 'Endpoint',
              hintText: 'https://s3.amazonaws.com',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['access_key'],
            decoration: const InputDecoration(
              labelText: 'Access Key',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['secret_key'],
            decoration: const InputDecoration(
              labelText: 'Secret Key',
              border: OutlineInputBorder(),
            ),
            obscureText: true,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['bucket'],
            decoration: const InputDecoration(
              labelText: 'Bucket',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['region'],
            decoration: const InputDecoration(
              labelText: 'Región',
              hintText: 'us-east-1',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      );
    } else if (code == 'pocketbase') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Configuración',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['base_url'],
            decoration: const InputDecoration(
              labelText: 'Base URL',
              hintText: 'http://localhost:8090',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['database_name'],
            decoration: const InputDecoration(
              labelText: 'Collection/Bucket',
              hintText: 'userscctvphotos',
              border: OutlineInputBorder(),
              helperText:
                  'Nombre de la colección en PocketBase para los avatares',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['bucket_name'],
            decoration: const InputDecoration(
              labelText: 'Bucket (opcional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['email'],
            decoration: const InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['password'],
            decoration: const InputDecoration(
              labelText: 'Password',
              border: OutlineInputBorder(),
            ),
            obscureText: true,
          ),
        ],
      );
    } else if (code == 'cloudinary') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Configuración',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['cloud_name'],
            decoration: const InputDecoration(
              labelText: 'Cloud Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['api_key'],
            decoration: const InputDecoration(
              labelText: 'API Key',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _configControllers['api_secret'],
            decoration: const InputDecoration(
              labelText: 'API Secret',
              border: OutlineInputBorder(),
            ),
            obscureText: true,
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Construir configuración
    final config = <String, dynamic>{};
    for (var entry in _configControllers.entries) {
      if (entry.value.text.trim().isNotEmpty) {
        config[entry.key] = entry.value.text.trim();
      }
    }

    final provider = Provider.of<storage_provider.StorageManagementProvider>(
      context,
      listen: false,
    );
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    final request = CreateStorageProviderRequest(
      name: _nameController.text.trim(),
      code: _codeController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      isActive: _isActive,
      configuration: config.isEmpty ? null : config,
    );

    bool success;
    if (widget.provider == null) {
      success = await provider.createProvider(request);
    } else {
      success = await provider.updateProvider(widget.provider!.id, request);
    }

    if (!mounted) return;

    if (success) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.provider == null
                ? 'Proveedor creado exitosamente'
                : 'Proveedor actualizado exitosamente',
          ),
        ),
      );
      Navigator.of(context).pop();
    } else {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(provider.error ?? 'Error al guardar proveedor'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
