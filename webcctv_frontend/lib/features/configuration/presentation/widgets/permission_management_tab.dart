import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/configuration_provider.dart';
import '../../data/models/permission_model.dart';
import '../../../../core/theme/app_color_scheme.dart';

/// Widget para la pestaña de gestión de permisos
class PermissionManagementTab extends StatefulWidget {
  const PermissionManagementTab({super.key});

  @override
  State<PermissionManagementTab> createState() =>
      _PermissionManagementTabState();
}

class _PermissionManagementTabState extends State<PermissionManagementTab> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider =
          Provider.of<ConfigurationProvider>(context, listen: false);
      provider.loadAllPermissions();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // final isDark = Theme.of(context).brightness == Brightness.dark; // Unused if replaced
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
                  flex: 2,
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Buscar permisos...',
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
                // Filtro por categoría
                Consumer<ConfigurationProvider>(
                  builder: (context, provider, child) {
                    final categories =
                        _getUniqueCategories(provider.allPermissions);
                    return DropdownButton<String>(
                      value: _selectedCategory,
                      items: [
                        const DropdownMenuItem(
                          value: 'all',
                          child: Text('Todas las categorías'),
                        ),
                        ...categories.map((category) => DropdownMenuItem(
                              value: category,
                              child: Text(_formatCategory(category)),
                            )),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedCategory = value ?? 'all';
                        });
                      },
                    );
                  },
                ),
                const SizedBox(width: 16),
                // Botón refrescar
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refrescar',
                  onPressed: () {
                    Provider.of<ConfigurationProvider>(context, listen: false)
                        .loadAllPermissions();
                  },
                ),
                const SizedBox(width: 8),
                // Botón agregar
                ElevatedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Nuevo Permiso'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  onPressed: () => _showCreatePermissionDialog(context),
                ),
              ],
            ),
          ),
          // Contenido
          Expanded(
            child: Consumer<ConfigurationProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading && provider.allPermissions.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (provider.error != null && provider.allPermissions.isEmpty) {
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
                          onPressed: () => provider.loadAllPermissions(),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  );
                }

                // Filtrar permisos
                final filteredPermissions = provider.allPermissions.where((p) {
                  final matchesSearch = _searchQuery.isEmpty ||
                      (p.name?.toLowerCase().contains(_searchQuery) ?? false) ||
                      p.code.toLowerCase().contains(_searchQuery) ||
                      (p.description?.toLowerCase().contains(_searchQuery) ??
                          false);
                  final matchesCategory = _selectedCategory == 'all' ||
                      p.category == _selectedCategory;
                  return matchesSearch && matchesCategory;
                }).toList();

                // Agrupar por categoría
                final groupedPermissions =
                    _groupByCategory(filteredPermissions);

                return Column(
                  children: [
                    // Estadísticas
                    _buildStats(provider),
                    const Divider(height: 1),
                    // Lista de permisos
                    Expanded(
                      child: filteredPermissions.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.security_outlined,
                                    size: 64,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .textDisabled,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _searchQuery.isEmpty &&
                                            _selectedCategory == 'all'
                                        ? 'No hay permisos registrados'
                                        : 'No se encontraron permisos',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .textSecondary,
                                    ),
                                  ),
                                  if (_searchQuery.isEmpty &&
                                      _selectedCategory == 'all') ...[
                                    const SizedBox(height: 16),
                                    ElevatedButton.icon(
                                      icon: const Icon(Icons.add),
                                      label: const Text('Crear primer permiso'),
                                      onPressed: () =>
                                          _showCreatePermissionDialog(context),
                                    ),
                                  ],
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: groupedPermissions.length,
                              itemBuilder: (context, index) {
                                final entry =
                                    groupedPermissions.entries.elementAt(index);
                                return _PermissionCategoryCard(
                                  category: entry.key,
                                  permissions: entry.value,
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
    );
  }

  Widget _buildStats(ConfigurationProvider provider) {
    final totalPermissions = provider.allPermissions.length;
    final categories = _getUniqueCategories(provider.allPermissions).length;

    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _StatCard(
            title: 'Total Permisos',
            value: totalPermissions.toString(),
            icon: Icons.security,
            color: Colors.blue,
          ),
          const SizedBox(width: 16),
          _StatCard(
            title: 'Categorías',
            value: categories.toString(),
            icon: Icons.category,
            color: Colors.purple,
          ),
        ],
      ),
    );
  }

  List<String> _getUniqueCategories(List<PermissionModel> permissions) {
    return permissions
        .map((p) => p.category)
        .whereType<String>()
        .toSet()
        .toList()
      ..sort();
  }

  Map<String, List<PermissionModel>> _groupByCategory(
      List<PermissionModel> permissions) {
    final grouped = <String, List<PermissionModel>>{};
    for (final permission in permissions) {
      final category = permission.category ?? 'general';
      grouped.putIfAbsent(category, () => []).add(permission);
    }
    return grouped;
  }

  String _formatCategory(String category) {
    return category
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) => word.isNotEmpty
            ? '${word[0].toUpperCase()}${word.substring(1)}'
            : '')
        .join(' ');
  }

  void _showCreatePermissionDialog(BuildContext context) {
    final codeController = TextEditingController();
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    String selectedCategory = 'general';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Crear Nuevo Permiso'),
        content: SizedBox(
          width: 450,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: codeController,
                decoration: const InputDecoration(
                  labelText: 'Código *',
                  hintText: 'Ej: users.create',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre *',
                  hintText: 'Ej: Crear usuarios',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              StatefulBuilder(
                builder: (context, setDialogState) {
                  return DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Categoría',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'general', child: Text('General')),
                      DropdownMenuItem(value: 'users', child: Text('Usuarios')),
                      DropdownMenuItem(value: 'roles', child: Text('Roles')),
                      DropdownMenuItem(
                          value: 'tenants', child: Text('Empresas')),
                      DropdownMenuItem(
                          value: 'tickets', child: Text('Tickets')),
                      DropdownMenuItem(value: 'assets', child: Text('Activos')),
                      DropdownMenuItem(
                          value: 'reports', child: Text('Reportes')),
                      DropdownMenuItem(
                          value: 'settings', child: Text('Configuración')),
                    ],
                    onChanged: (value) {
                      setDialogState(() {
                        selectedCategory = value ?? 'general';
                      });
                    },
                  );
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  hintText: 'Descripción del permiso',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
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
              if (codeController.text.trim().isEmpty ||
                  nameController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('El código y nombre son requeridos')),
                );
                return;
              }

              final provider = Provider.of<ConfigurationProvider>(
                context,
                listen: false,
              );
              final scaffoldMessenger = ScaffoldMessenger.of(context);

              final success = await provider.createPermission(
                code: codeController.text.trim(),
                name: nameController.text.trim(),
                description: descriptionController.text.trim().isEmpty
                    ? null
                    : descriptionController.text.trim(),
                category: selectedCategory,
              );

              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }

              if (success) {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('Permiso creado exitosamente'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(provider.error ?? 'Error al crear permiso'),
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

/// Tarjeta de categoría de permisos
class _PermissionCategoryCard extends StatelessWidget {
  final String category;
  final List<PermissionModel> permissions;

  const _PermissionCategoryCard({
    required this.category,
    required this.permissions,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: _getCategoryColor(category),
          child: Icon(
            _getCategoryIcon(category),
            color: Colors.white,
            size: 20,
          ),
        ),
        title: Text(
          _formatCategory(category),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('${permissions.length} permisos'),
        initiallyExpanded: false,
        children: [
          const Divider(height: 1),
          ...permissions.map((permission) => ListTile(
                leading: const Icon(Icons.key, size: 20),
                title: Text(permission.name ?? permission.code),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      permission.code,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.textSecondary,
                      ),
                    ),
                    if (permission.description != null)
                      Text(
                        permission.description!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.textDisabled,
                        ),
                      ),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      tooltip: 'Editar',
                      onPressed: () => _showEditDialog(context, permission),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  String _formatCategory(String category) {
    return category
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) => word.isNotEmpty
            ? '${word[0].toUpperCase()}${word.substring(1)}'
            : '')
        .join(' ');
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'users':
        return Colors.blue;
      case 'roles':
        return Colors.purple;
      case 'tenants':
        return Colors.orange;
      case 'tickets':
        return Colors.green;
      case 'assets':
        return Colors.teal;
      case 'reports':
        return Colors.indigo;
      case 'settings':
        return Colors.grey;
      default:
        return Colors.blueGrey;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'users':
        return Icons.people;
      case 'roles':
        return Icons.admin_panel_settings;
      case 'tenants':
        return Icons.business;
      case 'tickets':
        return Icons.confirmation_number;
      case 'assets':
        return Icons.videocam;
      case 'reports':
        return Icons.assessment;
      case 'settings':
        return Icons.settings;
      default:
        return Icons.category;
    }
  }

  void _showEditDialog(BuildContext context, PermissionModel permission) {
    final nameController = TextEditingController(text: permission.name);
    final descriptionController =
        TextEditingController(text: permission.description ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Editar Permiso'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                enabled: false,
                decoration: InputDecoration(
                  labelText: 'Código',
                  hintText: permission.code,
                  border: const OutlineInputBorder(),
                ),
                controller: TextEditingController(text: permission.code),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Nombre',
                  hintText: permission.name ?? '',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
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
              final navigator = Navigator.of(dialogContext);
              final messenger = ScaffoldMessenger.of(context);
              final provider =
                  Provider.of<ConfigurationProvider>(context, listen: false);

              final success = await provider.updatePermission(
                permission.id,
                name: nameController.text,
                description: descriptionController.text,
              );

              if (success) {
                navigator.pop();
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Permiso actualizado correctamente'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(provider.error ?? 'Error al actualizar'),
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
}
