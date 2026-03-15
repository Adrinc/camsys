import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/storage_provider.dart' as storage_provider;
import '../widgets/storage_provider_form_page.dart';
import '../widgets/storage_configurations_dialog.dart';
import '../../data/models/storage_provider_model.dart';

/// Página de gestión de proveedores de almacenamiento
class StorageProvidersPage extends StatefulWidget {
  const StorageProvidersPage({super.key});

  @override
  State<StorageProvidersPage> createState() => _StorageProvidersPageState();
}

class _StorageProvidersPageState extends State<StorageProvidersPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<storage_provider.StorageManagementProvider>(
        context,
        listen: false,
      );
      provider.loadProviders();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Proveedores de Almacenamiento'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<storage_provider.StorageManagementProvider>(
                context,
                listen: false,
              ).loadProviders();
            },
          ),
        ],
      ),
      body: Consumer<storage_provider.StorageManagementProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.providers.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null && provider.providers.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    provider.error!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => provider.loadProviders(),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Botón de nuevo proveedor
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Proveedores de Almacenamiento',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _showCreateProviderDialog(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Nuevo Proveedor'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              // Tabla de proveedores
              Expanded(
                child: provider.providers.isEmpty
                    ? const Center(
                        child: Text('No hay proveedores disponibles'),
                      )
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Proveedor')),
                            DataColumn(label: Text('Estado')),
                            DataColumn(label: Text('Conexión')),
                            DataColumn(label: Text('Predeterminado')),
                            DataColumn(label: Text('Estadísticas')),
                            DataColumn(label: Text('Configuraciones')),
                            DataColumn(label: Text('Acciones')),
                          ],
                          rows: provider.providers.map((provider) {
                            return _buildProviderRow(provider, context);
                          }).toList(),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  DataRow _buildProviderRow(
    StorageProviderModel provider,
    BuildContext context,
  ) {
    return DataRow(
      cells: [
        DataCell(Text(provider.name)),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: provider.isActive
                  ? Colors.green.shade100
                  : Colors.red.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              provider.isActive ? 'Activo' : 'Inactivo',
              style: TextStyle(
                color: provider.isActive
                    ? Colors.green.shade900
                    : Colors.red.shade900,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        DataCell(
          Row(
            children: [
              Icon(
                provider.isConnected
                    ? Icons.check_circle
                    : Icons.warning_amber_rounded,
                color: provider.isConnected ? Colors.green : Colors.red,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                provider.isConnected ? 'Conectado' : 'Desconectado',
                style: TextStyle(
                  color: provider.isConnected ? Colors.green : Colors.red,
                ),
              ),
            ],
          ),
        ),
        DataCell(
          provider.isDefault
              ? const Icon(Icons.star, color: Colors.amber, size: 20)
              : const SizedBox.shrink(),
        ),
        DataCell(
          Text(
            provider.statistics != null && provider.statistics!.isNotEmpty
                ? '${provider.statistics!['files_count'] ?? 0} archivos'
                : 'Sin datos',
          ),
        ),
        DataCell(
          ElevatedButton.icon(
            onPressed: () => _showConfigurationsDialog(context, provider),
            icon: const Icon(Icons.settings, size: 16),
            label: Text('${provider.configCount} configs'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.settings, color: Colors.green),
                onPressed: () => _showEditProviderDialog(context, provider),
                tooltip: 'Configurar',
              ),
              IconButton(
                icon: const Icon(Icons.visibility, color: Colors.green),
                onPressed: () => _showViewProviderDialog(context, provider),
                tooltip: 'Ver',
              ),
              IconButton(
                icon: Icon(
                  provider.isDefault
                      ? Icons.star
                      : Icons.star_border,
                  color: Colors.green,
                ),
                onPressed: () => _toggleDefault(context, provider),
                tooltip: 'Marcar como predeterminado',
              ),
              IconButton(
                icon: Icon(
                  provider.isActive
                      ? Icons.pause
                      : Icons.play_arrow,
                  color: Colors.green,
                ),
                onPressed: () => _toggleActive(context, provider),
                tooltip: provider.isActive ? 'Desactivar' : 'Activar',
              ),
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.green),
                onPressed: () => _showEditProviderDialog(context, provider),
                tooltip: 'Editar',
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _showDeleteConfirmation(context, provider),
                tooltip: 'Eliminar',
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showCreateProviderDialog(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const StorageProviderFormPage(),
      ),
    );
  }

  void _showEditProviderDialog(
    BuildContext context,
    StorageProviderModel provider,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StorageProviderFormPage(provider: provider),
      ),
    );
  }

  void _showViewProviderDialog(
    BuildContext context,
    StorageProviderModel provider,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(provider.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Código: ${provider.code}'),
              if (provider.description != null)
                Text('Descripción: ${provider.description}'),
              Text('Estado: ${provider.isActive ? "Activo" : "Inactivo"}'),
              Text(
                'Conexión: ${provider.isConnected ? "Conectado" : "Desconectado"}',
              ),
              Text('Predeterminado: ${provider.isDefault ? "Sí" : "No"}'),
              Text('Configuraciones: ${provider.configCount}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  void _showConfigurationsDialog(
    BuildContext context,
    StorageProviderModel provider,
  ) {
    showDialog(
      context: context,
      builder: (context) => StorageConfigurationsDialog(provider: provider),
    );
  }

  Future<void> _toggleDefault(
    BuildContext context,
    StorageProviderModel provider,
  ) async {
    final storageProvider = Provider.of<storage_provider.StorageManagementProvider>(
      context,
      listen: false,
    );
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    if (provider.isDefault) {
      // Ya es predeterminado, no hacer nada o mostrar mensaje
      scaffoldMessenger.showSnackBar(
        const SnackBar(
          content: Text('Este proveedor ya es el predeterminado'),
        ),
      );
      return;
    }

    final success = await storageProvider.setDefault(provider.id);

    if (!context.mounted) return;

    if (success) {
      scaffoldMessenger.showSnackBar(
        const SnackBar(
          content: Text('Proveedor marcado como predeterminado'),
        ),
      );
    } else {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            storageProvider.error ?? 'Error al establecer como predeterminado',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _toggleActive(
    BuildContext context,
    StorageProviderModel provider,
  ) async {
    final storageProvider = Provider.of<storage_provider.StorageManagementProvider>(
      context,
      listen: false,
    );
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    final success = await storageProvider.toggleActive(
      provider.id,
      !provider.isActive,
    );

    if (!context.mounted) return;

    if (success) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            provider.isActive
                ? 'Proveedor desactivado'
                : 'Proveedor activado',
          ),
        ),
      );
    } else {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            storageProvider.error ?? 'Error al cambiar estado',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDeleteConfirmation(
    BuildContext context,
    StorageProviderModel provider,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar Proveedor'),
        content: Text('¿Está seguro de eliminar "${provider.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final storageProvider = Provider.of<
                  storage_provider.StorageManagementProvider>(
                context,
                listen: false,
              );

              final success = await storageProvider.deleteProvider(provider.id);

              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }

              if (!context.mounted) return;

              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Proveedor eliminado exitosamente'),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      storageProvider.error ?? 'Error al eliminar proveedor',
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
