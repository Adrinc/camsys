import 'package:flutter/material.dart';
import '../../../../core/di/injection_container.dart';
import '../../services/system_settings_service.dart';
import '../../../../core/theme/app_color_scheme.dart';
import '../../data/models/system_settings_model.dart';

/// Widget para la pestaña de opciones de mantenimiento del sistema
class SystemSettingsTab extends StatefulWidget {
  const SystemSettingsTab({super.key});

  @override
  State<SystemSettingsTab> createState() => _SystemSettingsTabState();
}

class _SystemSettingsTabState extends State<SystemSettingsTab> {
  final TextEditingController _searchController = TextEditingController();
  final SystemSettingsService _settingsService = getIt<SystemSettingsService>();
  bool _isLoading = false;
  String _searchQuery = '';
  SystemSettingsCategory _selectedCategory = SystemSettingsCategory.general;

  // Configuraciones (cargadas desde el backend)
  final Map<SystemSettingsCategory, List<SystemSettingsModel>> _settings = {};

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _initializeSettings() {
    // Configuraciones generales
    _settings[SystemSettingsCategory.general] = [
      SystemSettingsModel(
        id: '1',
        key: 'app_name',
        value: 'SymTickets CCTV',
        description: 'Nombre de la aplicación',
        category: 'general',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '2',
        key: 'app_version',
        value: '1.0.0',
        description: 'Versión de la aplicación',
        category: 'general',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '3',
        key: 'timezone',
        value: 'America/Panama',
        description: 'Zona horaria del sistema',
        category: 'general',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '4',
        key: 'language',
        value: 'es',
        description: 'Idioma por defecto',
        category: 'general',
        createdAt: DateTime.now(),
      ),
    ];

    // Configuraciones de mantenimiento
    _settings[SystemSettingsCategory.maintenance] = [
      SystemSettingsModel(
        id: '5',
        key: 'maintenance_mode',
        value: 'false',
        description: 'Modo de mantenimiento activado',
        category: 'maintenance',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '6',
        key: 'maintenance_message',
        value:
            'El sistema está en mantenimiento. Por favor, intente más tarde.',
        description: 'Mensaje de mantenimiento',
        category: 'maintenance',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '7',
        key: 'auto_backup_enabled',
        value: 'true',
        description: 'Habilitar respaldo automático',
        category: 'maintenance',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '8',
        key: 'backup_frequency',
        value: 'daily',
        description: 'Frecuencia de respaldo (daily, weekly, monthly)',
        category: 'maintenance',
        createdAt: DateTime.now(),
      ),
    ];

    // Configuraciones de respaldo
    _settings[SystemSettingsCategory.backup] = [
      SystemSettingsModel(
        id: '9',
        key: 'backup_location',
        value: '/var/backups/symtickets',
        description: 'Ubicación de los respaldos',
        category: 'backup',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '10',
        key: 'backup_retention_days',
        value: '30',
        description: 'Días de retención de respaldos',
        category: 'backup',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '11',
        key: 'backup_compression',
        value: 'true',
        description: 'Comprimir respaldos',
        category: 'backup',
        createdAt: DateTime.now(),
      ),
    ];

    // Configuraciones de seguridad
    _settings[SystemSettingsCategory.security] = [
      SystemSettingsModel(
        id: '12',
        key: 'session_timeout',
        value: '3600',
        description: 'Tiempo de expiración de sesión (segundos)',
        category: 'security',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '13',
        key: 'max_login_attempts',
        value: '5',
        description: 'Máximo de intentos de login',
        category: 'security',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '14',
        key: 'password_min_length',
        value: '8',
        description: 'Longitud mínima de contraseña',
        category: 'security',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '15',
        key: 'require_2fa',
        value: 'false',
        description: 'Requerir autenticación de dos factores',
        category: 'security',
        createdAt: DateTime.now(),
      ),
    ];

    // Configuraciones de base de datos
    _settings[SystemSettingsCategory.database] = [
      SystemSettingsModel(
        id: '16',
        key: 'db_pool_size',
        value: '10',
        description: 'Tamaño del pool de conexiones',
        category: 'database',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '17',
        key: 'db_query_timeout',
        value: '30',
        description: 'Timeout de consultas (segundos)',
        category: 'database',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '18',
        key: 'db_log_queries',
        value: 'false',
        description: 'Registrar consultas SQL',
        category: 'database',
        createdAt: DateTime.now(),
      ),
    ];

    // Configuraciones de logs
    _settings[SystemSettingsCategory.logs] = [
      SystemSettingsModel(
        id: '19',
        key: 'log_level',
        value: 'info',
        description: 'Nivel de logging (debug, info, warn, error)',
        category: 'logs',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '20',
        key: 'log_retention_days',
        value: '90',
        description: 'Días de retención de logs',
        category: 'logs',
        createdAt: DateTime.now(),
      ),
      SystemSettingsModel(
        id: '21',
        key: 'audit_log_enabled',
        value: 'true',
        description: 'Habilitar auditoría',
        category: 'logs',
        createdAt: DateTime.now(),
      ),
    ];
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Cargar configuraciones desde el backend
      final settings = await _settingsService.getAllSettings();

      // Si no hay configuraciones en el backend, usar las de ejemplo
      if (settings.isEmpty) {
        _initializeSettings();
      } else {
        // Agrupar configuraciones por categoría
        for (final setting in settings) {
          final category = SystemSettingsCategory.values.firstWhere(
            (cat) => cat.value == setting.category,
            orElse: () => SystemSettingsCategory.general,
          );

          if (!_settings.containsKey(category)) {
            _settings[category] = [];
          }
          _settings[category]!.add(setting);
        }

        // Si alguna categoría no tiene configuraciones, inicializarla con valores por defecto
        for (final category in SystemSettingsCategory.values) {
          if (!_settings.containsKey(category) ||
              _settings[category]!.isEmpty) {
            _initializeCategoryDefaults(category);
          }
        }
      }
    } catch (e) {
      // Si hay error, usar configuraciones de ejemplo
      _initializeSettings();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar configuraciones: $e'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _initializeCategoryDefaults(SystemSettingsCategory category) {
    switch (category) {
      case SystemSettingsCategory.general:
        _settings[category] = [
          SystemSettingsModel(
            id: 'app_name',
            key: 'app_name',
            value: 'SymTickets CCTV',
            description: 'Nombre de la aplicación',
            category: 'general',
            createdAt: DateTime.now(),
          ),
          SystemSettingsModel(
            id: 'timezone',
            key: 'timezone',
            value: 'America/Panama',
            description: 'Zona horaria del sistema',
            category: 'general',
            createdAt: DateTime.now(),
          ),
        ];
        break;
      case SystemSettingsCategory.maintenance:
        _settings[category] = [
          SystemSettingsModel(
            id: 'maintenance_mode',
            key: 'maintenance_mode',
            value: 'false',
            description: 'Modo de mantenimiento activado',
            category: 'maintenance',
            createdAt: DateTime.now(),
          ),
        ];
        break;
      default:
        _settings[category] = [];
    }
  }

  List<SystemSettingsModel> get _filteredSettings {
    final categorySettings = _settings[_selectedCategory] ?? [];
    if (_searchQuery.isEmpty) {
      return categorySettings;
    }
    return categorySettings
        .where((setting) =>
            setting.key.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            (setting.description
                    ?.toLowerCase()
                    .contains(_searchQuery.toLowerCase()) ??
                false))
        .toList();
  }

  void _showEditSettingDialog(SystemSettingsModel setting) {
    final controller = TextEditingController(text: setting.value);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Editar: ${setting.key}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (setting.description != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  setting.description!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Valor',
                border: OutlineInputBorder(),
              ),
              maxLines: setting.key.contains('message') ? 3 : 1,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Obtener referencias antes del await
              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);

              // Implementar actualización en backend
              try {
                final updatedSetting = await _settingsService.updateSetting(
                  setting.key,
                  controller.text,
                  description: setting.description,
                );

                if (!mounted) return;

                setState(() {
                  final index = _settings[_selectedCategory]!.indexWhere(
                      (s) => s.id == setting.id || s.key == setting.key);
                  if (index != -1) {
                    _settings[_selectedCategory]![index] = updatedSetting;
                  } else {
                    // Si no existe, agregarlo
                    _settings[_selectedCategory]!.add(updatedSetting);
                  }
                });

                navigator.pop();
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Configuración actualizada correctamente'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                if (!mounted) return;

                navigator.pop();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Error al actualizar configuración: $e'),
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // final isDark = Theme.of(context).brightness == Brightness.dark; // Unused if replaces match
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
                    hintText: 'Buscar configuraciones...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surfaceElevated,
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
              // Filtro de categoría
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButton<SystemSettingsCategory>(
                  value: _selectedCategory,
                  underline: const SizedBox(),
                  items: SystemSettingsCategory.values.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(category.label),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedCategory = value;
                        _searchQuery = '';
                        _searchController.clear();
                      });
                    }
                  },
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
                  title: 'Total Configuraciones',
                  value:
                      '${_settings.values.fold<int>(0, (sum, list) => sum + list.length)}',
                  icon: Icons.settings,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _StatCard(
                  title: 'Categoría Actual',
                  value: _selectedCategory.label,
                  icon: _getCategoryIcon(_selectedCategory),
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _StatCard(
                  title: 'Configuraciones en Categoría',
                  value: '${_filteredSettings.length}',
                  icon: Icons.list,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _StatCard(
                  title: 'Modo Mantenimiento',
                  value: _getMaintenanceMode() ? 'Activo' : 'Inactivo',
                  icon: Icons.build,
                  color: _getMaintenanceMode() ? Colors.orange : Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Lista de configuraciones
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredSettings.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.settings_outlined,
                              size: 64,
                              color: Theme.of(context).colorScheme.textDisabled,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No se encontraron configuraciones',
                              style: TextStyle(
                                fontSize: 16,
                                color:
                                    Theme.of(context).colorScheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filteredSettings.length,
                          itemBuilder: (context, index) {
                            final setting = _filteredSettings[index];
                            return _SettingCard(
                              setting: setting,
                              primaryColor: primaryColor,
                              onEdit: () => _showEditSettingDialog(setting),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  bool _getMaintenanceMode() {
    final maintenanceSettings = _settings[SystemSettingsCategory.maintenance];
    final modeSetting = maintenanceSettings?.firstWhere(
      (s) => s.key == 'maintenance_mode',
      orElse: () => SystemSettingsModel(
        id: '',
        key: 'maintenance_mode',
        value: 'false',
        category: 'maintenance',
        createdAt: DateTime.now(),
      ),
    );
    return modeSetting?.value.toLowerCase() == 'true';
  }

  IconData _getCategoryIcon(SystemSettingsCategory category) {
    switch (category) {
      case SystemSettingsCategory.general:
        return Icons.settings;
      case SystemSettingsCategory.maintenance:
        return Icons.build;
      case SystemSettingsCategory.backup:
        return Icons.backup;
      case SystemSettingsCategory.security:
        return Icons.security;
      case SystemSettingsCategory.database:
        return Icons.storage;
      case SystemSettingsCategory.logs:
        return Icons.description;
    }
  }
}

/// Widget para tarjeta de configuración
class _SettingCard extends StatelessWidget {
  final SystemSettingsModel setting;
  final Color primaryColor;
  final VoidCallback onEdit;

  const _SettingCard({
    required this.setting,
    required this.primaryColor,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Theme.of(context).colorScheme.surfaceElevated,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        title: Text(
          setting.key,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (setting.description != null) ...[
              const SizedBox(height: 4),
              Text(
                setting.description!,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                setting.value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: primaryColor,
                ),
              ),
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.edit),
          color: primaryColor,
          onPressed: onEdit,
          tooltip: 'Editar configuración',
        ),
      ),
    );
  }
}

/// Widget para tarjeta de estadística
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
                    color: Theme.of(context).colorScheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
