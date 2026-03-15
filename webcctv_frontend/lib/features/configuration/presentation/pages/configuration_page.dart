import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../widgets/user_management_tab.dart';
import '../widgets/theme_settings_tab.dart';
import '../widgets/system_settings_tab.dart';
import '../../../../core/theme/app_color_scheme.dart';

/// Página de configuración del sistema (nivel tenant)
/// Solo muestra: Usuarios, Temas, Sistema
/// Las demás opciones (globales) están en Administración Global
class ConfigurationPage extends StatefulWidget {
  const ConfigurationPage({super.key});

  @override
  State<ConfigurationPage> createState() => _ConfigurationPageState();
}

class _ConfigurationPageState extends State<ConfigurationPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Mapa de nombres de tabs a índices (simplificado)
  final Map<String, int> _tabIndexMap = {
    'users': 0,
    'themes': 1,
    'system': 2,
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // Obtener el parámetro 'tab' de la URL
    final uri = Uri.base;
    final tabParam = uri.queryParameters['tab'];
    final tabIndex = _tabIndexMap[tabParam] ?? 0;

    // Inicializar en la pestaña especificada o en "Usuarios" por defecto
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
        context.go('/configuration?tab=$tabName');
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
    // final isDark = Theme.of(context).brightness == Brightness.dark; // Unused if replaced
    final primaryColor = Theme.of(context).primaryColor;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Column(
        children: [
          // Header con pestañas
          Container(
            color: colorScheme.surfaceElevated,
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Título principal
                Row(
                  children: [
                    Icon(
                      Icons.settings,
                      color: primaryColor,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        'Configuración',
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Pestañas simplificadas
                TabBar(
                  controller: _tabController,
                  isScrollable: false,
                  indicatorColor: primaryColor,
                  labelColor: primaryColor,
                  unselectedLabelColor: colorScheme.textSecondary,
                  tabs: const [
                    Tab(
                      icon: Icon(Icons.people),
                      text: 'Usuarios',
                    ),
                    Tab(
                      icon: Icon(Icons.palette),
                      text: 'Tema',
                    ),
                    Tab(
                      icon: Icon(Icons.settings_applications),
                      text: 'Sistema',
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
                UserManagementTab(),
                ThemeSettingsTab(),
                SystemSettingsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
