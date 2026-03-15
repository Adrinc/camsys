import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/token_manager.dart';
import '../../data/models/storage_model.dart';

class StorageConfigTab extends StatefulWidget {
  const StorageConfigTab({super.key});

  @override
  State<StorageConfigTab> createState() => _StorageConfigTabState();
}

class _StorageConfigTabState extends State<StorageConfigTab> {
  final Dio _dio = Dio();
  List<StorageProviderModel> _providers = [];
  List<StorageConfigurationModel> _configurations = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final token = await TokenManager.getToken();
      final options = Options(headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      });

      final providersResponse = await _dio.get(
        '${AppConfig.baseUrl}/storage/providers',
        options: options,
      );

      final configsResponse = await _dio.get(
        '${AppConfig.baseUrl}/storage/configurations',
        options: options,
      );

      if (mounted) {
        setState(() {
          _providers = (providersResponse.data as List)
              .map((json) => StorageProviderModel.fromJson(json))
              .toList();
          _configurations = (configsResponse.data as List)
              .map((json) => StorageConfigurationModel.fromJson(json))
              .toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error al cargar datos de almacenamiento: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _providers.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _providers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
                onPressed: _loadData, child: const Text('Reintentar')),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Configuración de Almacenamiento',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Gestiona tus proveedores y conexiones de storage',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () => _showConfigDialog(),
                  icon: const Icon(Icons.add),
                  label: const Text('Nueva Configuración'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Expanded(
              child: _configurations.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      itemCount: _configurations.length,
                      itemBuilder: (context, index) {
                        return _buildConfigCard(_configurations[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text(
            'No hay configuraciones de almacenamiento',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          const Text(
            'Agrega una conexión a PocketBase o MinIO para comenzar',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildConfigCard(StorageConfigurationModel config) {
    final isPocketBase = config.providerName == 'pocketbase';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor:
              isPocketBase ? Colors.blue.shade100 : Colors.orange.shade100,
          child: Icon(
            isPocketBase ? Icons.storage : Icons.cloud_queue,
            color: isPocketBase ? Colors.blue : Colors.orange,
          ),
        ),
        title: Text(config.configName,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
            '${config.providerDisplayName} • ${config.isDefault ? 'Por defecto' : 'Activa'}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (config.isDefault)
              const Chip(
                label: Text('Default',
                    style: TextStyle(fontSize: 10, color: Colors.white)),
                backgroundColor: Colors.green,
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _showConfigDialog(config: config),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _confirmDelete(config),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                const SizedBox(height: 8),
                _buildInfoRow(
                    'Host / Base URL', config.host ?? config.baseUrl ?? 'N/A'),
                if (config.port != null)
                  _buildInfoRow('Puerto', config.port.toString()),
                if (config.username != null)
                  _buildInfoRow('Usuario', config.username!),
                if (config.bucketName != null)
                  _buildInfoRow('Bucket / Colección', config.bucketName!),
                if (config.region != null)
                  _buildInfoRow('Región', config.region!),
                const SizedBox(height: 8),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(
                  fontWeight: FontWeight.w500, color: Colors.grey),
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  void _showConfigDialog({StorageConfigurationModel? config}) {
    final isEditing = config != null;
    StorageProviderModel? selectedProvider = isEditing
        ? _providers.firstWhere((p) => p.id == config.providerId)
        : (_providers.isNotEmpty ? _providers.first : null);

    final nameController =
        TextEditingController(text: config?.configName ?? '');
    final hostController =
        TextEditingController(text: config?.host ?? config?.baseUrl ?? '');
    final portController =
        TextEditingController(text: config?.port?.toString() ?? '');
    final userController = TextEditingController(text: config?.username ?? '');
    final passController = TextEditingController(
        text: config?.passwordText ?? config?.apiKey ?? '');
    final secretController =
        TextEditingController(text: config?.secretKey ?? '');
    final bucketController =
        TextEditingController(text: config?.bucketName ?? '');
    bool isDefault = config?.isDefault ?? false;
    bool isObscure = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title:
              Text(isEditing ? 'Editar Configuración' : 'Nueva Configuración'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 500,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<StorageProviderModel>(
                    initialValue: selectedProvider,
                    decoration: const InputDecoration(labelText: 'Proveedor'),
                    items: _providers
                        .map((p) => DropdownMenuItem(
                              value: p,
                              child: Text(p.displayName),
                            ))
                        .toList(),
                    onChanged: isEditing
                        ? null
                        : (val) {
                            setDialogState(() {
                              selectedProvider = val;
                              if (val?.providerName == 'pocketbase') {
                                hostController.text = '127.0.0.1';
                                portController.text = '8090';
                                nameController.text = 'PocketBase Local';
                              } else {
                                hostController.clear();
                                portController.clear();
                                nameController.clear();
                              }
                            });
                          },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                        labelText: 'Nombre de la conexión',
                        hintText: 'Ej: PocketBase Principal'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: hostController,
                          decoration: InputDecoration(
                            labelText:
                                selectedProvider?.providerName == 'pocketbase'
                                    ? 'Host'
                                    : 'Base URL',
                            hintText:
                                selectedProvider?.providerName == 'pocketbase'
                                    ? '127.0.0.1'
                                    : 'https://...',
                          ),
                        ),
                      ),
                      if (selectedProvider?.providerName == 'pocketbase') ...[
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: portController,
                            decoration: const InputDecoration(
                                labelText: 'Puerto', hintText: '8090'),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (selectedProvider?.providerName != 'pocketbase') ...[
                    TextField(
                      controller: userController,
                      decoration: const InputDecoration(
                        labelText: 'Access Key / API Key',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: passController,
                      decoration: InputDecoration(
                        labelText: 'Secret Key',
                        suffixIcon: IconButton(
                          icon: Icon(isObscure
                              ? Icons.visibility
                              : Icons.visibility_off),
                          onPressed: () =>
                              setDialogState(() => isObscure = !isObscure),
                        ),
                      ),
                      obscureText: isObscure,
                    ),
                  ] else ...[
                    TextField(
                      controller: userController,
                      decoration: const InputDecoration(
                        labelText: 'Usuario Admin (Email)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: passController,
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        suffixIcon: IconButton(
                          icon: Icon(isObscure
                              ? Icons.visibility
                              : Icons.visibility_off),
                          onPressed: () =>
                              setDialogState(() => isObscure = !isObscure),
                        ),
                      ),
                      obscureText: isObscure,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: bucketController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre de Colección (Opcional)',
                        hintText: 'users',
                        helperText:
                            'Dejar vacío para usar colecciones por defecto',
                      ),
                    ),
                  ],
                  if (selectedProvider?.providerName == 'minio') ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: bucketController,
                      decoration:
                          const InputDecoration(labelText: 'Bucket Name'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Configuración por defecto'),
                    value: isDefault,
                    onChanged: (val) => setDialogState(() => isDefault = val),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () => _saveConfig(
                config?.id,
                selectedProvider!.id,
                nameController.text,
                hostController.text,
                portController.text,
                userController.text,
                passController.text,
                secretController.text,
                bucketController.text,
                isDefault,
                selectedProvider!.providerName,
              ),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveConfig(
    String? id,
    int providerId,
    String name,
    String host,
    String port,
    String user,
    String pass,
    String secret,
    String bucket,
    bool isDefault,
    String providerName,
  ) async {
    try {
      final token = await TokenManager.getToken();
      final data = {
        'provider_id': providerId,
        'config_name': name,
        'is_default': isDefault,
        'is_active': true,
      };

      if (providerName == 'pocketbase') {
        data['host'] = host;
        data['port'] = int.tryParse(port) ?? 8090;
        data['username'] = user;
        data['password_text'] = pass;
        data['bucket_name'] = bucket;
      } else {
        data['base_url'] = host;
        data['api_key'] = user;
        data['secret_key'] = pass;
        data['bucket_name'] = bucket;
      }

      if (id != null) {
        await _dio.put(
          '${AppConfig.baseUrl}/storage/configurations/$id',
          data: data,
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
      } else {
        await _dio.post(
          '${AppConfig.baseUrl}/storage/configurations',
          data: data,
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
      }

      if (mounted) {
        Navigator.pop(context);
        _loadData();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Configuración guardada exitosamente'),
              backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error al guardar: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _confirmDelete(StorageConfigurationModel config) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Configuración'),
        content: Text(
            '¿Estás seguro de que quieres eliminar "${config.configName}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child:
                  const Text('Eliminar', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final token = await TokenManager.getToken();
        await _dio.delete(
          '${AppConfig.baseUrl}/storage/configurations/${config.id}',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
        _loadData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Error al eliminar: $e'),
                backgroundColor: Colors.red),
          );
        }
      }
    }
  }
}
