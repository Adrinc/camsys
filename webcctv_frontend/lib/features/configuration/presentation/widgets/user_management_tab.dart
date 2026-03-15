import 'package:flutter/material.dart';
import 'package:data_table_2/data_table_2.dart';
import '../../data/models/system_user_model.dart';
import '../../services/user_service.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_color_scheme.dart';
import 'user_form_dialog.dart';

/// Widget para la pestaña de gestión de usuarios
class UserManagementTab extends StatefulWidget {
  const UserManagementTab({super.key});

  @override
  State<UserManagementTab> createState() => _UserManagementTabState();
}

class _UserManagementTabState extends State<UserManagementTab> {
  final TextEditingController _searchController = TextEditingController();
  final _userService = getIt<UserService>();

  List<SystemUser> _users = [];
  UserStats? _userStats;
  bool _isLoading = false;
  String _searchQuery = '';
  String? _selectedStatus;
  String? _selectedTenant;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final users = await _userService.getAllUsers(limit: 1000);
      final stats = await _userService.getUserStats();

      setState(() {
        _users = users;
        _userStats = stats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar usuarios: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SystemUser> get _filteredUsers {
    var filtered = _users;

    // Filtrar por búsqueda
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((user) {
        return user.email.toLowerCase().contains(query) ||
            user.firstName.toLowerCase().contains(query) ||
            user.lastName.toLowerCase().contains(query) ||
            user.fullName.toLowerCase().contains(query);
      }).toList();
    }

    // Filtrar por estado
    if (_selectedStatus != null) {
      filtered = filtered.where((user) {
        if (_selectedStatus == 'active') return user.isActive;
        if (_selectedStatus == 'inactive') return !user.isActive;
        return true;
      }).toList();
    }

    // Filtrar por tenant
    if (_selectedTenant != null) {
      filtered = filtered.where((user) {
        return user.tenantId == _selectedTenant;
      }).toList();
    }

    return filtered;
  }

  void _showCreateUserDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => UserFormDialog(
        onSuccess: () => _loadData(),
      ),
    );
  }

  void _showEditUserDialog(SystemUser user) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => UserFormDialog(
        user: user,
        onSuccess: () => _loadData(),
      ),
    );
  }

  Future<void> _handleDeactivateUser(SystemUser user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Desactivar Usuario'),
        content: Text(
          '¿Está seguro de que desea desactivar a ${user.fullName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Desactivar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _userService.deactivateUser(user.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Usuario desactivado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          _loadData();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      color: colorScheme.backgroundPrimary,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Barra de búsqueda y filtros
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar por nombre, usuario o email...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: colorScheme.surfaceContainer,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
              ),
              const SizedBox(width: 16),
              // Filtro de tenant/compañía
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButton<String>(
                    value: _selectedTenant,
                    hint: const Text('Compañía'),
                    underline: const SizedBox(),
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Todas'),
                      ),
                      ..._users
                          .map((u) => u.tenantName ?? 'Sin compañía')
                          .toSet()
                          .map((name) => DropdownMenuItem(
                                value: _users
                                    .firstWhere((u) =>
                                        (u.tenantName ?? 'Sin compañía') ==
                                        name)
                                    .tenantId,
                                child: Text(name),
                              )),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedTenant = value;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Filtro de estado
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButton<String>(
                  value: _selectedStatus,
                  hint: const Text('Estado'),
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(
                      value: null,
                      child: Text('Todos'),
                    ),
                    DropdownMenuItem(
                      value: 'active',
                      child: Text('Activos'),
                    ),
                    DropdownMenuItem(
                      value: 'inactive',
                      child: Text('Inactivos'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedStatus = value;
                    });
                  },
                ),
              ),
              const SizedBox(width: 16),
              // Botón nuevo usuario
              ElevatedButton.icon(
                onPressed: _showCreateUserDialog,
                icon: const Icon(Icons.add),
                label: const Text('Nuevo Usuario'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Tarjetas de estadísticas
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'Total Usuarios',
                  value: _userStats?.total.toString() ?? '0',
                  icon: Icons.people,
                  color: primaryColor,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _StatCard(
                  title: 'Activos',
                  value: _userStats?.active.toString() ?? '0',
                  icon: Icons.check_circle,
                  color: Colors.green,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _StatCard(
                  title: 'Inactivos',
                  value: _userStats?.inactive.toString() ?? '0',
                  icon: Icons.cancel,
                  color: Colors.red,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _StatCard(
                  title: 'Verificados',
                  value: _userStats?.verified.toString() ?? '0',
                  icon: Icons.verified,
                  color: Colors.blue,
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Tabla de usuarios
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
              ),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredUsers.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.people_outline,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No se encontraron usuarios',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        )
                      : DataTable2(
                          columnSpacing: 12,
                          horizontalMargin: 12,
                          minWidth: 1000,
                          columns: const [
                            DataColumn2(
                              label: Text('Usuario'),
                              size: ColumnSize.L,
                            ),
                            DataColumn2(
                              label: Text('Correo'),
                              size: ColumnSize.L,
                            ),
                            DataColumn2(
                              label: Text('Compañía'),
                              size: ColumnSize.M,
                            ),
                            DataColumn2(
                              label: Text('Rol'),
                              size: ColumnSize.S,
                            ),
                            DataColumn2(
                              label: Text('Estado'),
                              size: ColumnSize.S,
                            ),
                            DataColumn2(
                              label: Text('Verificado'),
                              size: ColumnSize.S,
                            ),
                            DataColumn2(
                              label: Text('Último Acceso'),
                              size: ColumnSize.M,
                            ),
                            DataColumn2(
                              label: Text('Acciones'),
                              size: ColumnSize.S,
                            ),
                          ],
                          rows: _filteredUsers.map((user) {
                            return DataRow2(
                              cells: [
                                DataCell(
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor: primaryColor,
                                        backgroundImage: user.avatarUrl != null
                                            ? NetworkImage(user.avatarUrl!)
                                            : null,
                                        child: user.avatarUrl == null
                                            ? Text(
                                                user.firstName.isNotEmpty
                                                    ? user.firstName[0]
                                                        .toUpperCase()
                                                    : 'U',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              )
                                            : null,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              user.fullName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            if (user.phone != null)
                                              Text(
                                                user.phone!,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[600],
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                DataCell(Text(user.email)),
                                DataCell(
                                  Text(
                                    user.tenantName ?? 'Sin asignar',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: user.tenantName != null
                                          ? null
                                          : Colors.grey[600],
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Builder(builder: (context) {
                                    final roleName =
                                        user.roles?.isNotEmpty == true
                                            ? user.roles!.first.name
                                            : 'Sin rol';
                                    return Row(
                                      children: [
                                        Icon(
                                          _getRoleIcon(roleName),
                                          color: _getRoleColor(roleName),
                                          size: 18,
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            roleName,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color:
                                                  user.roles?.isNotEmpty == true
                                                      ? null
                                                      : Colors.grey[600],
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    );
                                  }),
                                ),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: user.isActive
                                          ? Colors.green.withValues(alpha: 0.1)
                                          : Colors.red.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      user.isActive ? 'Activo' : 'Inactivo',
                                      style: TextStyle(
                                        color: user.isActive
                                            ? Colors.green
                                            : Colors.red,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Icon(
                                    user.emailVerified
                                        ? Icons.verified
                                        : Icons.verified_outlined,
                                    color: user.emailVerified
                                        ? Colors.blue
                                        : Colors.grey,
                                    size: 20,
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    user.lastLoginAt != null
                                        ? _formatDate(user.lastLoginAt!)
                                        : 'Nunca',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        color: primaryColor,
                                        onPressed: () =>
                                            _showEditUserDialog(user),
                                        tooltip: 'Editar',
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete),
                                        color: Colors.red,
                                        onPressed: () =>
                                            _handleDeactivateUser(user),
                                        tooltip: 'Desactivar',
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getRoleIcon(String roleName) {
    switch (roleName.toLowerCase()) {
      case 'super_admin':
      case 'super admin':
      case 'superadmin':
        return Icons.security;
      case 'admin':
      case 'administrador':
        return Icons.admin_panel_settings;
      case 'operator':
      case 'operador':
        return Icons.engineering;
      case 'viewer':
      case 'visor':
        return Icons.visibility;
      default:
        return Icons.person;
    }
  }

  Color _getRoleColor(String roleName) {
    switch (roleName.toLowerCase()) {
      case 'super_admin':
      case 'super admin':
      case 'superadmin':
        return Colors.red;
      case 'admin':
      case 'administrador':
        return Colors.orange;
      case 'operator':
      case 'operador':
        return Colors.blue;
      case 'viewer':
      case 'visor':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) {
        if (difference.inHours == 0) {
          return 'Hace ${difference.inMinutes} min';
        }
        return 'Hace ${difference.inHours} h';
      } else if (difference.inDays < 7) {
        return 'Hace ${difference.inDays} días';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return dateString;
    }
  }
}

/// Widget para tarjeta de estadística
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDark;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
