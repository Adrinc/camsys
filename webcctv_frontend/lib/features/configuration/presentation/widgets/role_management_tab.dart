import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/configuration_provider.dart';
import '../../data/models/role_model.dart';
import '../../../../core/theme/app_color_scheme.dart';

/// Widget para la pestaña de gestión de roles
class RoleManagementTab extends StatefulWidget {
  const RoleManagementTab({super.key});

  @override
  State<RoleManagementTab> createState() => _RoleManagementTabState();
}

class _RoleManagementTabState extends State<RoleManagementTab> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider =
          Provider.of<ConfigurationProvider>(context, listen: false);
      provider.loadRoles();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      color: colorScheme.backgroundPrimary,
      child: Column(
        children: [
          // Barra de herramientas
          Container(
            padding: const EdgeInsets.all(16),
            color: colorScheme.surfaceElevated,
            child: Row(
              children: [
                // Búsqueda
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Buscar roles...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.toLowerCase();
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                // Botón refrescar
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refrescar',
                  onPressed: () {
                    Provider.of<ConfigurationProvider>(context, listen: false)
                        .loadRoles();
                  },
                ),
                const SizedBox(width: 8),
                // Botón agregar
                ElevatedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Nuevo Rol'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  onPressed: () => _showCreateRoleDialog(context),
                ),
              ],
            ),
          ),
          // Contenido
          Expanded(
            child: Consumer<ConfigurationProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading && provider.roles.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (provider.error != null && provider.roles.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(
                          provider.error!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => provider.loadRoles(),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  );
                }

                // Filtrar roles por búsqueda
                final filteredRoles = provider.roles.where((role) {
                  if (_searchQuery.isEmpty) return true;
                  return role.name.toLowerCase().contains(_searchQuery) ||
                      (role.description?.toLowerCase().contains(_searchQuery) ??
                          false);
                }).toList();

                return Column(
                  children: [
                    // Estadísticas
                    _buildStats(provider),
                    const Divider(height: 1),
                    // Lista de roles
                    Expanded(
                      child: filteredRoles.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.admin_panel_settings_outlined,
                                    size: 64,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .textDisabled,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _searchQuery.isEmpty
                                        ? 'No hay roles registrados'
                                        : 'No se encontraron roles',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .textSecondary,
                                    ),
                                  ),
                                  if (_searchQuery.isEmpty) ...[
                                    const SizedBox(height: 16),
                                    ElevatedButton.icon(
                                      icon: const Icon(Icons.add),
                                      label: const Text('Crear primer rol'),
                                      onPressed: () =>
                                          _showCreateRoleDialog(context),
                                    ),
                                  ],
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: filteredRoles.length,
                              itemBuilder: (context, index) {
                                final role = filteredRoles[index];
                                return _RoleCard(role: role);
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
    );
  }

  Widget _buildStats(ConfigurationProvider provider) {
    final totalRoles = provider.roles.length;
    final systemRoles = provider.roles.where((r) => r.isSystem).length;
    final customRoles = totalRoles - systemRoles;

    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _StatCard(
            title: 'Total Roles',
            value: totalRoles.toString(),
            icon: Icons.admin_panel_settings,
            color: Colors.blue,
          ),
          const SizedBox(width: 16),
          _StatCard(
            title: 'Sistema',
            value: systemRoles.toString(),
            icon: Icons.settings,
            color: Colors.orange,
          ),
          const SizedBox(width: 16),
          _StatCard(
            title: 'Personalizados',
            value: customRoles.toString(),
            icon: Icons.person,
            color: Colors.green,
          ),
        ],
      ),
    );
  }

  void _showCreateRoleDialog(BuildContext context) {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    bool isSystem = false;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Crear Nuevo Rol'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del Rol *',
                  hintText: 'Ej: Operador',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  hintText: 'Descripción del rol',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              StatefulBuilder(
                builder: (context, setState) {
                  return SwitchListTile(
                    title: const Text('¿Es rol de sistema?'),
                    subtitle: const Text(
                        'Los roles de sistema son visibles globalmente'),
                    value: isSystem,
                    onChanged: (value) {
                      setState(() {
                        isSystem = value;
                      });
                    },
                  );
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('El nombre es requerido')),
                );
                return;
              }

              final provider = Provider.of<ConfigurationProvider>(
                context,
                listen: false,
              );
              final scaffoldMessenger = ScaffoldMessenger.of(context);

              final success = await provider.createRole(
                CreateRoleRequest(
                  name: nameController.text.trim(),
                  description: descriptionController.text.trim().isEmpty
                      ? null
                      : descriptionController.text.trim(),
                  isSystem: isSystem,
                ),
              );

              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }

              if (success) {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('Rol creado exitosamente'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(provider.error ?? 'Error al crear rol'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Crear'),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de estadísticas
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.2),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                  ),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta de rol
class _RoleCard extends StatelessWidget {
  final RoleModel role;

  const _RoleCard({required this.role});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: role.isSystem ? Colors.orange : Colors.blue,
          child: Icon(
            role.isSystem ? Icons.settings : Icons.person,
            color: Colors.white,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                role.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            if (role.isSystem)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Sistema',
                  style: TextStyle(fontSize: 12, color: Colors.orange.shade900),
                ),
              ),
          ],
        ),
        subtitle: role.description != null
            ? Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(role.description!),
              )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.security, color: Colors.purple),
              tooltip: 'Gestionar Permisos',
              onPressed: () {
                context.go('/roles/${role.id}/permissions');
              },
            ),
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              tooltip: 'Editar',
              onPressed: () => _showEditRoleDialog(context, role),
            ),
            if (!role.isSystem)
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                tooltip: 'Eliminar',
                onPressed: () => _showDeleteConfirmation(context, role),
              ),
          ],
        ),
      ),
    );
  }

  void _showEditRoleDialog(BuildContext context, RoleModel role) {
    final nameController = TextEditingController(text: role.name);
    final descriptionController =
        TextEditingController(text: role.description ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Editar Rol'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del Rol',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final provider = Provider.of<ConfigurationProvider>(
                context,
                listen: false,
              );
              final scaffoldMessenger = ScaffoldMessenger.of(context);

              final success = await provider.updateRole(
                role.id,
                UpdateRoleRequest(
                  name: nameController.text.trim(),
                  description: descriptionController.text.trim().isEmpty
                      ? null
                      : descriptionController.text.trim(),
                ),
              );

              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }

              if (success) {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('Rol actualizado exitosamente'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(provider.error ?? 'Error al actualizar rol'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, RoleModel role) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text(
            '¿Está seguro de que desea eliminar el rol "${role.name}"?\n\nEsta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final provider = Provider.of<ConfigurationProvider>(
                context,
                listen: false,
              );
              final scaffoldMessenger = ScaffoldMessenger.of(context);

              final success = await provider.deleteRole(role.id);

              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }

              if (success) {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('Rol eliminado'),
                    backgroundColor: Colors.orange,
                  ),
                );
              } else {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(provider.error ?? 'Error al eliminar rol'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}
