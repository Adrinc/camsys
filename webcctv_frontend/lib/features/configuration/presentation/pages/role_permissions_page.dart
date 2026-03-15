import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/configuration_provider.dart';
import '../../data/models/role_model.dart';
import '../../data/models/permission_model.dart';

/// Página de gestión de permisos de un rol
class RolePermissionsPage extends StatefulWidget {
  final String roleId;

  const RolePermissionsPage({
    super.key,
    required this.roleId,
  });

  @override
  State<RolePermissionsPage> createState() => _RolePermissionsPageState();
}

class _RolePermissionsPageState extends State<RolePermissionsPage> {
  RoleModel? _role;
  final Set<String> _selectedPermissions = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<ConfigurationProvider>(context, listen: false);
      _loadData(provider);
    });
  }

  Future<void> _loadData(ConfigurationProvider provider) async {
    await provider.loadRoles();
    await provider.loadAllPermissions();
    await provider.loadRolePermissions(widget.roleId);

    final role = provider.roles.firstWhere(
      (r) => r.id == widget.roleId,
      orElse: () => throw Exception('Rol no encontrado'),
    );

    setState(() {
      _role = role;
      _selectedPermissions.clear();
      _selectedPermissions.addAll(
        provider.getRolePermissions(widget.roleId).map((p) => p.id),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Permisos: ${_role?.name ?? 'Cargando...'}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _savePermissions,
          ),
        ],
      ),
      body: Consumer<ConfigurationProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && _role == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null && _role == null) {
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
                    onPressed: () => _loadData(provider),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          final allPermissions = provider.allPermissions;
          final rolePermissions = provider.getRolePermissions(widget.roleId);

          // Agrupar permisos por módulo
          final permissionsByModule = <String, List<PermissionModel>>{};
          for (final permission in allPermissions) {
            final module = permission.module ?? 'Otros';
            permissionsByModule.putIfAbsent(module, () => []).add(permission);
          }

          return Column(
            children: [
              // Estadísticas
              _buildStats(rolePermissions.length, allPermissions.length),
              const Divider(),
              // Lista de permisos por módulo
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: permissionsByModule.length,
                  itemBuilder: (context, index) {
                    final module = permissionsByModule.keys.elementAt(index);
                    final permissions = permissionsByModule[module]!;
                    return _PermissionModuleSection(
                      module: module,
                      permissions: permissions,
                      selectedPermissions: _selectedPermissions,
                      onPermissionToggled: (permissionId) {
                        setState(() {
                          if (_selectedPermissions.contains(permissionId)) {
                            _selectedPermissions.remove(permissionId);
                          } else {
                            _selectedPermissions.add(permissionId);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStats(int assignedCount, int totalCount) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _StatCard(
            title: 'Asignados',
            value: assignedCount.toString(),
            icon: Icons.check_circle,
            color: Colors.green,
          ),
          const SizedBox(width: 16),
          _StatCard(
            title: 'Total',
            value: totalCount.toString(),
            icon: Icons.security,
            color: Colors.blue,
          ),
        ],
      ),
    );
  }

  Future<void> _savePermissions() async {
    final provider = Provider.of<ConfigurationProvider>(context, listen: false);
    final currentPermissions = provider.getRolePermissions(widget.roleId);
    final currentPermissionIds = currentPermissions.map((p) => p.id).toSet();

    // Permisos a agregar
    final toAdd = _selectedPermissions.difference(currentPermissionIds);
    // Permisos a eliminar (TODO: Implementar cuando el backend lo soporte)
    // final toRemove = currentPermissionIds.difference(_selectedPermissions);

    // Por ahora solo agregamos los nuevos

    bool hasError = false;
    for (final permissionId in toAdd) {
      final success = await provider.assignPermissionToRole(
        widget.roleId,
        AssignPermissionRequest(permissionId: permissionId),
      );
      if (!success) {
        hasError = true;
      }
    }

    if (mounted) {
      if (hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.error ?? 'Error al guardar permisos'),
            backgroundColor: Colors.red,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permisos guardados exitosamente')),
        );
        await _loadData(provider);
      }
    }
  }
}

/// Sección de permisos por módulo
class _PermissionModuleSection extends StatelessWidget {
  final String module;
  final List<PermissionModel> permissions;
  final Set<String> selectedPermissions;
  final Function(String) onPermissionToggled;

  const _PermissionModuleSection({
    required this.module,
    required this.permissions,
    required this.selectedPermissions,
    required this.onPermissionToggled,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: const Icon(Icons.folder),
        title: Text(
          module,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('${permissions.length} permisos'),
        children: permissions.map((permission) {
          final isSelected = selectedPermissions.contains(permission.id);
          return CheckboxListTile(
            title: Text(permission.code),
            subtitle: permission.description != null
                ? Text(permission.description!)
                : null,
            value: isSelected,
            onChanged: (value) {
              onPermissionToggled(permission.id);
            },
          );
        }).toList(),
      ),
    );
  }
}

/// Tarjeta de estadística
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
