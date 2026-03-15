import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../widgets/user_management_tab.dart';
import '../widgets/role_management_tab.dart';
import '../widgets/permission_management_tab.dart';
import '../widgets/theme_settings_tab.dart';
import '../widgets/menu_admin_tab_v2.dart';
import '../widgets/system_settings_tab.dart';
import '../widgets/tenant_management_tab.dart';
import '../widgets/storage_config_tab.dart';

/// Página de Administración Global del Sistema (Super Admin)
/// Contiene: Usuarios (global), Empresas, Roles, Permisos, Temas, Menú, Sistema
class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Mapa de nombres de tabs a índices
  final Map<String, int> _tabIndexMap = {
    'users': 0,
    'tenants': 1,
    'roles': 2,
    'permissions': 3,
    'themes': 4,
    'menu': 5,
    'system': 6,
    'storage': 7,
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 8, vsync: this);

    // Obtener el parámetro 'tab' de la URL
    final uri = Uri.base;
    final tabParam = uri.queryParameters['tab'];
    final tabIndex = _tabIndexMap[tabParam] ?? 0;

    // Inicializar en la pestaña especificada
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _tabController.index = tabIndex;
      }
    });

    // Escuchar cambios en el TabController para actualizar la URL
    _tabController.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging && mounted) {
      final currentIndex = _tabController.index;
      final tabName = _tabIndexMap.entries
          .firstWhere(
            (entry) => entry.value == currentIndex,
            orElse: () => const MapEntry('users', 0),
          )
          .key;

      // Actualizar la URL usando go_router
      final context = this.context;
      if (context.mounted) {
        context.go('/admin?tab=$tabName');
      }
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      body: Column(
        children: [
          // Header con pestañas
          Container(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Título principal
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primaryColor.withAlpha(30),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.admin_panel_settings,
                        color: primaryColor,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Administración Global',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Gestión centralizada del sistema',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: isDark
                                          ? Colors.grey[400]
                                          : Colors.grey[600],
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Pestañas
                TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  indicatorColor: primaryColor,
                  labelColor: primaryColor,
                  unselectedLabelColor: isDark ? Colors.grey[400] : Colors.grey,
                  tabs: const [
                    Tab(
                      icon: Icon(Icons.people),
                      text: 'Usuarios',
                    ),
                    Tab(
                      icon: Icon(Icons.business),
                      text: 'Empresas',
                    ),
                    Tab(
                      icon: Icon(Icons.admin_panel_settings),
                      text: 'Roles',
                    ),
                    Tab(
                      icon: Icon(Icons.security),
                      text: 'Permisos',
                    ),
                    Tab(
                      icon: Icon(Icons.palette),
                      text: 'Temas',
                    ),
                    Tab(
                      icon: Icon(Icons.menu),
                      text: 'Menú',
                    ),
                    Tab(
                      icon: Icon(Icons.settings_applications),
                      text: 'Sistema',
                    ),
                    Tab(
                      icon: Icon(Icons.cloud_queue),
                      text: 'Storage',
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Contenido de las pestañas
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                UserManagementTab(), // Mostrará todos los usuarios (global)
                TenantManagementTab(),
                RoleManagementTab(),
                PermissionManagementTab(),
                ThemeSettingsTab(),
                MenuAdminTabV2(),
                SystemSettingsTab(),
                StorageConfigTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
