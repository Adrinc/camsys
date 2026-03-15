import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/models/company.dart';
import '../../../tenants/presentation/providers/tenant_provider.dart'
    as tenants_provider;
import '../../../tenants/data/models/tenant_model.dart';
import '../../../tenants/data/datasources/tenant_remote_datasource.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_color_scheme.dart';

import '../../../../core/theme/app_theme.dart';

/// Widget para la pestaña de configuración de temas
/// Permite configurar colores, modo del tema y fuente para el tenant actual
class ThemeSettingsTab extends StatefulWidget {
  const ThemeSettingsTab({super.key});

  @override
  State<ThemeSettingsTab> createState() => _ThemeSettingsTabState();
}

class _ThemeSettingsTabState extends State<ThemeSettingsTab>
    with SingleTickerProviderStateMixin {
  // Tab Controller for the 4 tabs
  late TabController _tabController;

  Color _primaryColor = Colors.blue;
  Color _secondaryColor = Colors.blueAccent;
  Color _tertiaryColor = Colors.grey;
  CompanyThemeMode _themeMode = CompanyThemeMode.light;
  ThemeDarkLevel _darkLevel = ThemeDarkLevel.soft;
  String _selectedFont = 'Roboto';
  String? _selectedPresetId;
  bool _isSaving = false;
  bool _hasChanges = false;

  // Empresa seleccionada para configurar el tema
  String? _selectedCompanyId;
  List<TenantModel> _availableTenants = [];
  bool _isLoadingTenants = false;

  // Colores preset disponibles
  final List<Color> _presetColors = [
    const Color(0xFF1976D2), // Azul
    const Color(0xFF3F51B5), // Índigo
    const Color(0xFF9C27B0), // Púrpura
    const Color(0xFFE91E63), // Rosa
    const Color(0xFFF44336), // Rojo
    const Color(0xFFFF9800), // Naranja
    const Color(0xFFFFC107), // Ámbar
    const Color(0xFF4CAF50), // Verde
    const Color(0xFF009688), // Teal
    const Color(0xFF00BCD4), // Cyan
    const Color(0xFF607D8B), // Gris azulado
    const Color(0xFF795548), // Marrón
  ];

  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadAvailableTenants().then((_) {
        _loadCurrentTheme();
      });
    }
  }

  /// Carga todos los tenants disponibles
  Future<void> _loadAvailableTenants() async {
    setState(() => _isLoadingTenants = true);
    try {
      final tenantDataSource = getIt<TenantRemoteDataSource>();
      final tenants = await tenantDataSource.getTenants();

      setState(() {
        _availableTenants = tenants;
        // Si no hay empresa seleccionada, usar la empresa actual
        if (_selectedCompanyId == null) {
          final tenantProvider =
              Provider.of<TenantProvider>(context, listen: false);
          _selectedCompanyId = tenantProvider.currentCompanyId;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar empresas: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingTenants = false);
      }
    }
  }

  /// Carga el tema de una empresa específica
  Future<void> _loadThemeForCompany(String companyId) async {
    try {
      final tenantDataSource = getIt<TenantRemoteDataSource>();
      final tenant = await tenantDataSource.getTenant(companyId);

      setState(() {
        // Cargar colores
        if (tenant.primaryColor.isNotEmpty) {
          _primaryColor = _hexToColor(tenant.primaryColor);
        }
        if (tenant.secondaryColor != null &&
            tenant.secondaryColor!.isNotEmpty) {
          _secondaryColor = _hexToColor(tenant.secondaryColor!);
        }
        if (tenant.tertiaryColor != null && tenant.tertiaryColor!.isNotEmpty) {
          _tertiaryColor = _hexToColor(tenant.tertiaryColor!);
        }

        // Cargar modo del tema
        _themeMode = CompanyThemeMode.fromString(tenant.themeMode);
        _darkLevel = tenant.darkLevel != null
            ? ThemeDarkLevel.fromString(tenant.darkLevel)
            : ThemeDarkLevel.soft;

        // Cargar fuente
        if (tenant.fontFamily != null && tenant.fontFamily!.isNotEmpty) {
          _selectedFont = tenant.fontFamily!;
        }

        // Resetear preset seleccionado
        _selectedPresetId = null;
        _hasChanges = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar tema de la empresa: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Convierte un string hex a Color
  Color _hexToColor(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  void _loadCurrentTheme() {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final tenantProvider = Provider.of<TenantProvider>(context, listen: false);
    final company = tenantProvider.currentCompany;

    // Si hay una empresa seleccionada, cargar su tema
    if (_selectedCompanyId != null) {
      _loadThemeForCompany(_selectedCompanyId!);
      return;
    }

    // Cargar desde el ThemeProvider (que ya está sincronizado con el tenant)
    _primaryColor = themeProvider.primaryColor;
    _secondaryColor = themeProvider.secondaryColor;
    _tertiaryColor = themeProvider.tertiaryColor;
    _secondaryColor = themeProvider.secondaryColor;
    _tertiaryColor = themeProvider.tertiaryColor;
    _darkLevel = themeProvider.darkLevel;
    _selectedFont = themeProvider.fontFamily;

    // Determinar el modo del tema
    switch (themeProvider.themeMode) {
      case ThemeMode.dark:
        _themeMode = CompanyThemeMode.dark;
        break;
      case ThemeMode.system:
        _themeMode = CompanyThemeMode.system;
        break;
      default:
        _themeMode = CompanyThemeMode.light;
    }

    // Si hay una empresa, intentar cargar sus valores específicos
    if (company != null) {
      _themeMode = company.themeMode;
      _darkLevel = company.darkLevel;
      if (company.fontFamily != null) {
        _selectedFont = company.fontFamily!;
      }
    }

    // Encontrar el preset seleccionado
    _selectedPresetId = themeProvider.selectedThemeId;

    setState(() {});
  }

  /// Convierte un Color a formato hex (#RRGGBB)
  String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  }

  /// Guarda la configuración del tema en el backend
  Future<void> _saveThemeSettings() async {
    if (_selectedCompanyId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor selecciona una empresa'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Obtener el provider de gestión de tenants
      final tenantsManagementProvider =
          Provider.of<tenants_provider.TenantsManagementProvider>(
        context,
        listen: false,
      );

      // Buscar el tenant seleccionado para obtener su nombre (requerido por backend)
      final selectedTenant = _availableTenants.firstWhere(
        (t) => t.id == _selectedCompanyId,
        orElse: () => _availableTenants.first,
      );

      // Crear el request de actualización con todos los campos del tema
      final updateRequest = UpdateTenantRequest(
        name: selectedTenant.name,
        primaryColor: _colorToHex(_primaryColor),
        secondaryColor: _colorToHex(_secondaryColor),
        tertiaryColor: _colorToHex(_tertiaryColor),
        themeMode: _themeMode.toValue(),
        darkLevel: _darkLevel.toValue(),
        fontFamily: _selectedFont,
      );

      // Actualizar el tenant en el backend
      final success = await tenantsManagementProvider.updateTenant(
        _selectedCompanyId!,
        updateRequest,
      );

      if (!mounted) return;

      // Capturar referencia antes de operaciones asíncronas adicionales
      final scaffoldMessenger = ScaffoldMessenger.of(context);

      if (success) {
        // Aplicar el tema localmente
        final themeProvider =
            Provider.of<ThemeProvider>(context, listen: false);
        await themeProvider.setThemeColors(
          primaryColor: _primaryColor,
          secondaryColor: _secondaryColor,
          tertiaryColor: _tertiaryColor,
        );
        await themeProvider.setThemeMode(_themeMode.toFlutterThemeMode());
        await themeProvider.setDarkLevel(_darkLevel);
        await themeProvider.setFontFamily(_selectedFont);

        if (!mounted) return;

        setState(() {
          _hasChanges = false;
        });

        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Configuración de tema guardada exitosamente'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Error al guardar: ${tenantsManagementProvider.error ?? "Error desconocido"}',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Column(
      children: [
        // Header with save button
        Padding(
          padding: const EdgeInsets.all(24),
          child: _buildHeader(isDark),
        ),

        // Loading or empty state
        if (_isLoadingTenants)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (_availableTenants.isEmpty)
          Expanded(child: Center(child: _buildEmptyState()))
        else ...[
          // Live Demo Preview Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _buildDemoPreview(isDark),
          ),
          const SizedBox(height: 16),

          // Tab Bar
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: _primaryColor,
              unselectedLabelColor:
                  Theme.of(context).colorScheme.onSurfaceVariant,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: _primaryColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(text: 'Empresa', icon: Icon(Icons.business, size: 20)),
                Tab(text: 'Presets', icon: Icon(Icons.palette, size: 20)),
                Tab(text: 'Colores', icon: Icon(Icons.color_lens, size: 20)),
                Tab(
                    text: 'Apariencia',
                    icon: Icon(Icons.brightness_6, size: 20)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Empresa
                SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _buildEmpresaTab(isDark),
                ),
                // Tab 2: Presets
                SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _buildPresetsTab(isDark, themeProvider),
                ),
                // Tab 3: Colores
                SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _buildColoresTab(isDark),
                ),
                // Tab 4: Apariencia
                SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _buildAparienciaTab(isDark, themeProvider),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Live Demo Preview showing how the theme looks
  Widget _buildDemoPreview(bool isDark) {
    // Determine if the preview should be shown in dark mode
    final previewIsDark = _themeMode == CompanyThemeMode.dark ||
        (_themeMode == CompanyThemeMode.system &&
            PlatformDispatcher.instance.platformBrightness == Brightness.dark);

    return Theme(
      data: previewIsDark
          ? AppTheme.darkTheme(
              primaryColor: _primaryColor,
              secondaryColor: _secondaryColor,
              accentColor: _tertiaryColor,
              fontFamily: _selectedFont,
              darkLevel: _darkLevel,
            )
          : AppTheme.lightTheme(
              primaryColor: _primaryColor,
              secondaryColor: _secondaryColor,
              accentColor: _tertiaryColor,
              fontFamily: _selectedFont,
            ),
      child: Builder(
        builder: (context) {
          final scaffoldBg = Theme.of(context).scaffoldBackgroundColor;
          final surfaceColor = Theme.of(context).colorScheme.surface;

          return Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header bar
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  color: _primaryColor,
                  child: Row(
                    children: [
                      const Icon(Icons.visibility,
                          color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Vista Previa en Vivo',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: _selectedFont,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          previewIsDark ? 'Modo Oscuro' : 'Modo Claro',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
                // Preview content
                Container(
                  height: 160,
                  color: scaffoldBg,
                  child: Row(
                    children: [
                      // Mini sidebar
                      Container(
                        width: 56,
                        color: surfaceColor,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 8),
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: _primaryColor,
                              child: const Icon(Icons.business,
                                  color: Colors.white, size: 14),
                            ),
                            const SizedBox(height: 8),
                            _buildMiniNavItem(Icons.dashboard, true),
                            _buildMiniNavItem(Icons.people, false),
                            _buildMiniNavItem(Icons.settings, false),
                          ],
                        ),
                      ),
                      // Main content area
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dashboard',
                                style: TextStyle(
                                  fontFamily: _selectedFont,
                                  fontWeight: FontWeight.bold,
                                  color: _primaryColor,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  _buildMiniStatCard('125', 'Activos',
                                      Colors.green, previewIsDark),
                                  const SizedBox(width: 8),
                                  _buildMiniStatCard('42', 'Tickets',
                                      _primaryColor, previewIsDark),
                                  const SizedBox(width: 8),
                                  _buildMiniStatCard('8', 'Usuarios',
                                      _secondaryColor, previewIsDark),
                                ],
                              ),
                              const Spacer(),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: _primaryColor,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Acción',
                                      style: TextStyle(
                                        fontFamily: _selectedFont,
                                        color: Colors.white,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMiniNavItem(IconData icon, bool selected) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: selected
            ? _primaryColor.withValues(alpha: 0.15)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Icon(icon,
          size: 16, color: selected ? _primaryColor : Colors.grey[500]),
    );
  }

  Widget _buildMiniStatCard(
      String value, String label, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.bold, fontSize: 14),
            ),
            Text(
              label,
              style:
                  TextStyle(color: color.withValues(alpha: 0.8), fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }

  /// Tab 1: Empresa configuration
  Widget _buildEmpresaTab(bool isDark) {
    return Column(
      children: [
        _buildCompanySelector(isDark),
        const SizedBox(height: 24),
        _buildTenantInfoCard(isDark),
        const SizedBox(height: 24),
      ],
    );
  }

  /// Tab 2: Presets configuration
  Widget _buildPresetsTab(bool isDark, ThemeProvider themeProvider) {
    return Column(
      children: [
        _buildPresetsSection(isDark, themeProvider),
        const SizedBox(height: 24),
      ],
    );
  }

  /// Tab 3: Custom colors configuration
  Widget _buildColoresTab(bool isDark) {
    return Column(
      children: [
        _buildColorsSection(isDark),
        const SizedBox(height: 24),
      ],
    );
  }

  /// Tab 4: Appearance configuration (Light/Dark/System + Dark Levels + Fonts)
  Widget _buildAparienciaTab(bool isDark, ThemeProvider themeProvider) {
    return Column(
      children: [
        _buildAppearanceSection(isDark, themeProvider),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.orange),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'No hay empresas disponibles para configurar',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanySelector(bool isDark) {
    if (_isLoadingTenants) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              Text(
                'Cargando empresas...',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_availableTenants.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.orange),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'No hay empresas disponibles para configurar',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.business, color: _primaryColor),
                const SizedBox(width: 12),
                const Text(
                  'Seleccionar Empresa',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Elige la empresa para la cual deseas configurar el tema',
              style: TextStyle(
                color: Theme.of(context).colorScheme.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).colorScheme.borderDefault,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedCompanyId,
                  isExpanded: true,
                  hint: const Text('Selecciona una empresa'),
                  items: _availableTenants.map((tenant) {
                    return DropdownMenuItem<String>(
                      value: tenant.id,
                      child: Row(
                        children: [
                          if (tenant.logoUrl != null &&
                              tenant.logoUrl!.isNotEmpty) ...[
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .borderDefault,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Image.network(
                                  tenant.logoUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.business,
                                    size: 20,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  tenant.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  'Código: ${tenant.code}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (tenant.primaryColor.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: _hexToColor(tenant.primaryColor),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                            if (tenant.secondaryColor != null &&
                                tenant.secondaryColor!.isNotEmpty) ...[
                              const SizedBox(width: 4),
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: _hexToColor(tenant.secondaryColor!),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ],
                            if (tenant.tertiaryColor != null &&
                                tenant.tertiaryColor!.isNotEmpty) ...[
                              const SizedBox(width: 4),
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: _hexToColor(tenant.tertiaryColor!),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) async {
                    if (value != null && value != _selectedCompanyId) {
                      setState(() {
                        _selectedCompanyId = value;
                        _hasChanges = false;
                      });
                      // Cargar el tema de la empresa seleccionada
                      await _loadThemeForCompany(value);
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Configuración del Tema',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Personaliza la apariencia de la aplicación para tu empresa',
              style: TextStyle(
                color: Theme.of(context).colorScheme.textSecondary,
              ),
            ),
          ],
        ),
        Row(
          children: [
            if (_hasChanges)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.warning_amber, color: Colors.orange, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Cambios sin guardar',
                      style: TextStyle(color: Colors.orange, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ElevatedButton.icon(
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save),
              label: Text(_isSaving ? 'Guardando...' : 'Guardar Cambios'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: _isSaving ? null : _saveThemeSettings,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildColorsSection(bool isDark) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.color_lens, color: _primaryColor),
                const SizedBox(width: 12),
                const Text(
                  'Colores Personalizados',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Three color pickers in a row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Color Primario
                Expanded(
                  child: _buildColorPickerColumn(
                    'Primario',
                    _primaryColor,
                    (color) {
                      setState(() {
                        _primaryColor = color;
                        _selectedPresetId = null;
                        _hasChanges = true;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                // Color Secundario
                Expanded(
                  child: _buildColorPickerColumn(
                    'Secundario',
                    _secondaryColor,
                    (color) {
                      setState(() {
                        _secondaryColor = color;
                        _selectedPresetId = null;
                        _hasChanges = true;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                // Color Terciario
                Expanded(
                  child: _buildColorPickerColumn(
                    'Terciario',
                    _tertiaryColor,
                    (color) {
                      setState(() {
                        _tertiaryColor = color;
                        _selectedPresetId = null;
                        _hasChanges = true;
                      });
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Helper widget for color picker column with label, picker, and hex display
  Widget _buildColorPickerColumn(
      String label, Color color, ValueChanged<Color> onColorChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.4),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                _colorToHex(color),
                style: TextStyle(
                  fontSize: 11,
                  fontFamily: 'monospace',
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _buildColorPicker(color, onColorChanged),
      ],
    );
  }

  Widget _buildColorPicker(
      Color selectedColor, ValueChanged<Color> onColorChanged) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _presetColors.map((color) {
        final isSelected = selectedColor.toARGB32() == color.toARGB32();
        return InkWell(
          onTap: () => onColorChanged(color),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border:
                  isSelected ? Border.all(color: Colors.white, width: 3) : null,
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.5),
                        blurRadius: 8,
                        spreadRadius: 2,
                      )
                    ]
                  : null,
            ),
            child: isSelected
                ? const Icon(Icons.check, color: Colors.white, size: 18)
                : null,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAppearanceSection(bool isDark, ThemeProvider themeProvider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.brush, color: _primaryColor),
                const SizedBox(width: 12),
                const Text(
                  'Apariencia',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Theme Mode and Dark Level in a row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Modo del tema (left side)
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Modo del Tema',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 12),
                      _buildThemeModeSelectorCompact(),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                // Estilo de Modo Oscuro (right side) - only if dark mode
                if (_themeMode != CompanyThemeMode.light)
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Estilo de Modo Oscuro',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 12),
                        _buildDarkLevelSelector(),
                      ],
                    ),
                  ),
                // Fuente (right side if light mode)
                if (_themeMode == CompanyThemeMode.light)
                  Expanded(
                    flex: 2,
                    child: _buildFontSectionCompact(themeProvider),
                  ),
              ],
            ),
            // Font section below if dark mode
            if (_themeMode != CompanyThemeMode.light) ...[
              const SizedBox(height: 20),
              _buildFontSectionCompact(themeProvider),
            ],
          ],
        ),
      ),
    );
  }

  /// Compact theme mode selector (3 options in a row)
  Widget _buildThemeModeSelectorCompact() {
    return Row(
      children: [
        _buildThemeModeChip(CompanyThemeMode.light, 'Claro', Icons.light_mode),
        const SizedBox(width: 8),
        _buildThemeModeChip(CompanyThemeMode.dark, 'Oscuro', Icons.dark_mode),
        const SizedBox(width: 8),
        _buildThemeModeChip(
            CompanyThemeMode.system, 'Sistema', Icons.settings_brightness),
      ],
    );
  }

  Widget _buildThemeModeChip(
      CompanyThemeMode mode, String label, IconData icon) {
    final isSelected = _themeMode == mode;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _themeMode = mode;
            _hasChanges = true;
          });
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? _primaryColor
                  : Theme.of(context).colorScheme.outlineVariant,
              width: isSelected ? 2 : 1,
            ),
            color: isSelected ? _primaryColor.withValues(alpha: 0.1) : null,
          ),
          child: Column(
            children: [
              Icon(icon,
                  size: 20, color: isSelected ? _primaryColor : Colors.grey),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? _primaryColor : null,
                ),
              ),
              if (isSelected)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child:
                      Icon(Icons.check_circle, color: _primaryColor, size: 14),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Compact font section
  Widget _buildFontSectionCompact(ThemeProvider themeProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.font_download, color: _primaryColor, size: 18),
            const SizedBox(width: 8),
            const Text(
              'Fuente',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border:
                Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedFont,
              isExpanded: true,
              isDense: true,
              items: themeProvider.availableFonts
                  .map((font) => DropdownMenuItem(
                        value: font,
                        child: Text(
                          font,
                          style: TextStyle(fontFamily: font, fontSize: 13),
                        ),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedFont = value;
                    _hasChanges = true;
                  });
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPresetsSection(bool isDark, ThemeProvider themeProvider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.palette, color: _primaryColor),
                const SizedBox(width: 12),
                const Text(
                  'Temas Preconfigurados',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Selecciona un tema predefinido o personaliza los colores',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.textSecondary,
                  fontSize: 13),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: themeProvider.availableThemes.map((theme) {
                final isSelected = _selectedPresetId == theme.id;
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedPresetId = theme.id;
                      _primaryColor = theme.primaryColor;
                      _secondaryColor = theme.secondaryColor;
                      _tertiaryColor = theme.tertiaryColor;
                      _hasChanges = true;
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 140,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? theme.primaryColor
                            : Theme.of(context).colorScheme.borderDefault,
                        width: isSelected ? 2 : 1,
                      ),
                      color: isSelected
                          ? theme.primaryColor.withValues(alpha: 0.1)
                          : Theme.of(context).colorScheme.surfaceElevated,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: theme.primaryColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: theme.secondaryColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: Theme.of(context).cardColor,
                                    width: 2),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: theme.tertiaryColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: Theme.of(context).cardColor,
                                    width: 2),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          theme.name,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected ? theme.primaryColor : null,
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(height: 4),
                          Icon(Icons.check_circle,
                              color: theme.primaryColor, size: 18),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTenantInfoCard(bool isDark) {
    if (_selectedCompanyId == null || _availableTenants.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: Colors.orange),
              SizedBox(width: 12),
              Text(
                'Por favor selecciona una empresa para configurar su tema.',
              ),
            ],
          ),
        ),
      );
    }

    // Buscar el tenant seleccionado
    final selectedTenant = _availableTenants.firstWhere(
      (t) => t.id == _selectedCompanyId,
      orElse: () => _availableTenants.first,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.business, color: _primaryColor),
                const SizedBox(width: 12),
                const Text(
                  'Empresa Seleccionada',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: selectedTenant.isActive
                        ? Colors.green.withValues(alpha: 0.1)
                        : Theme.of(context).colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: selectedTenant.isActive
                              ? Colors.green
                              : Theme.of(context).colorScheme.textSecondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        selectedTenant.isActive ? 'Activa' : 'Inactiva',
                        style: TextStyle(
                          color: selectedTenant.isActive
                              ? Colors.green
                              : Theme.of(context).colorScheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (selectedTenant.logoUrl != null &&
                    selectedTenant.logoUrl!.isNotEmpty) ...[
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border:
                          Border.all(color: Colors.grey.withValues(alpha: 0.3)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        selectedTenant.logoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.business,
                          color: _primaryColor,
                          size: 30,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedTenant.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Código: ${selectedTenant.code}',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: _hexToColor(selectedTenant.primaryColor),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                        if (selectedTenant.secondaryColor != null &&
                            selectedTenant.secondaryColor!.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color:
                                  _hexToColor(selectedTenant.secondaryColor!),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (selectedTenant.tertiaryColor != null &&
                            selectedTenant.tertiaryColor!.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: _hexToColor(selectedTenant.tertiaryColor!),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        Text(
                          selectedTenant.primaryColor,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tema: ${_themeMode.toValue()}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDarkLevelSelector() {
    return Row(
      children: [
        Expanded(
          child: _buildDarkLevelOption(
            ThemeDarkLevel.soft,
            'Gris',
            const Color(0xFF121212),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildDarkLevelOption(
            ThemeDarkLevel.medium,
            'Azul',
            const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildDarkLevelOption(
            ThemeDarkLevel.oled,
            'Negro',
            Colors.black,
          ),
        ),
      ],
    );
  }

  Widget _buildDarkLevelOption(
      ThemeDarkLevel level, String label, Color color) {
    final isSelected = _darkLevel == level;
    return InkWell(
      onTap: () {
        setState(() {
          _darkLevel = level;
          _hasChanges = true;
        });
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color:
                isSelected ? _primaryColor : Colors.grey.withValues(alpha: 0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            if (isSelected)
              Icon(Icons.check_circle, color: _primaryColor, size: 20)
            else
              const SizedBox(height: 20),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
