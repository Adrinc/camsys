import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:palette_generator/palette_generator.dart';
import '../../../tenants/presentation/providers/tenant_provider.dart'
    as tenants_provider;
import '../../../tenants/data/models/tenant_model.dart'
    show TenantModel, CreateTenantRequest, UpdateTenantRequest;
import '../../../../core/theme/app_color_scheme.dart';

/// Widget para la pestaña de gestión de tenants/empresas
class TenantManagementTab extends StatefulWidget {
  const TenantManagementTab({super.key});

  @override
  State<TenantManagementTab> createState() => _TenantManagementTabState();
}

class _TenantManagementTabState extends State<TenantManagementTab> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<tenants_provider.TenantsManagementProvider>(
          context,
          listen: false);
      provider.loadTenants();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // final isDark = Theme.of(context).brightness == Brightness.dark; // Unused if replacements work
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
                      hintText: 'Buscar empresas...',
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
                    Provider.of<tenants_provider.TenantsManagementProvider>(
                            context,
                            listen: false)
                        .loadTenants();
                  },
                ),
                const SizedBox(width: 8),
                // Botón agregar
                ElevatedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Nueva Empresa'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  onPressed: () => _showCreateTenantDialog(context),
                ),
              ],
            ),
          ),
          // Contenido
          Expanded(
            child: Consumer<tenants_provider.TenantsManagementProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading && provider.tenants.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (provider.error != null && provider.tenants.isEmpty) {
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
                          onPressed: () => provider.loadTenants(),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  );
                }

                // Filtrar tenants por búsqueda
                final filteredTenants = provider.tenants.where((tenant) {
                  if (_searchQuery.isEmpty) return true;
                  return tenant.name.toLowerCase().contains(_searchQuery) ||
                      tenant.code.toLowerCase().contains(_searchQuery) ||
                      tenant.email.toLowerCase().contains(_searchQuery);
                }).toList();

                return Column(
                  children: [
                    // Estadísticas
                    _buildStats(provider),
                    const Divider(height: 1),
                    // Lista de tenants
                    Expanded(
                      child: filteredTenants.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.business_outlined,
                                    size: 64,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .textDisabled,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _searchQuery.isEmpty
                                        ? 'No hay empresas registradas'
                                        : 'No se encontraron empresas',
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
                                      label:
                                          const Text('Crear primera empresa'),
                                      onPressed: () =>
                                          _showCreateTenantDialog(context),
                                    ),
                                  ],
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: filteredTenants.length,
                              itemBuilder: (context, index) {
                                final tenant = filteredTenants[index];
                                return _TenantCard(
                                  tenant: tenant,
                                  onEdit: () =>
                                      _showEditTenantDialog(context, tenant),
                                  onDelete: () =>
                                      _confirmDeleteTenant(context, tenant),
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

  Widget _buildStats(tenants_provider.TenantsManagementProvider provider) {
    final totalTenants = provider.tenants.length;
    final activeTenants = provider.tenants.where((t) => t.isActive).length;
    final verifiedTenants = provider.tenants.where((t) => t.isVerified).length;

    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _StatCard(
            title: 'Total Empresas',
            value: totalTenants.toString(),
            icon: Icons.business,
            color: Colors.blue,
          ),
          const SizedBox(width: 16),
          _StatCard(
            title: 'Activas',
            value: activeTenants.toString(),
            icon: Icons.check_circle,
            color: Colors.green,
          ),
          const SizedBox(width: 16),
          _StatCard(
            title: 'Verificadas',
            value: verifiedTenants.toString(),
            icon: Icons.verified,
            color: Colors.orange,
          ),
        ],
      ),
    );
  }

  void _showCreateTenantDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const _TenantFormDialog(),
    );
  }

  void _showEditTenantDialog(BuildContext context, TenantModel tenant) {
    showDialog(
      context: context,
      builder: (context) => _TenantFormDialog(tenant: tenant),
    );
  }

  void _confirmDeleteTenant(BuildContext context, TenantModel tenant) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text(
            '¿Está seguro de que desea eliminar la empresa "${tenant.name}"?\n\nEsta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final provider =
                  Provider.of<tenants_provider.TenantsManagementProvider>(
                      context,
                      listen: false);
              final success = await provider.deleteTenant(tenant.id);
              if (context.mounted) {
                if (success) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Empresa eliminada'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                } else {
                  Navigator.of(context)
                      .pop(); // Close confirmation dialog anyway? Or keep it?
                  // Usually if delete fails, we might want to keep it or just show error.
                  // But since it's a confirmation dialog, probably better to close it and show error.
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text(provider.error ?? 'Error al eliminar empresa'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Eliminar'),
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

/// Tarjeta de tenant
class _TenantCard extends StatelessWidget {
  final TenantModel tenant;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TenantCard({
    required this.tenant,
    required this.onEdit,
    required this.onDelete,
  });

  Color? _hexToColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    try {
      final cleanHex = hex.replaceFirst('#', '');
      return Color(int.parse('0xFF$cleanHex'));
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = _hexToColor(tenant.primaryColor) ?? Colors.blue;
    final secondaryColor = _hexToColor(tenant.secondaryColor);
    final tertiaryColor = _hexToColor(tenant.tertiaryColor);
    final hasLogo = tenant.logoUrl != null && tenant.logoUrl!.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
          ),
          child: hasLogo
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Image.network(
                    tenant.logoUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Center(
                      child: Text(
                        tenant.name.isNotEmpty
                            ? tenant.name.substring(0, 1).toUpperCase()
                            : 'T',
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                    ),
                  ),
                )
              : Center(
                  child: Text(
                    tenant.name.isNotEmpty
                        ? tenant.name.substring(0, 1).toUpperCase()
                        : 'T',
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                tenant.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            // Colores del tema
            _buildColorDots(primaryColor, secondaryColor, tertiaryColor),
            const SizedBox(width: 8),
            if (tenant.isActive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.successContainer,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Activo',
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.success),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Inactivo',
                  style: TextStyle(
                      fontSize: 12, color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
        subtitle: Text('Código: ${tenant.code} • ${tenant.email}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              tooltip: 'Editar',
              onPressed: onEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              tooltip: 'Eliminar',
              onPressed: onDelete,
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Logo y Colores destacados
                if (hasLogo || secondaryColor != null || tertiaryColor != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: primaryColor.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        // Logo grande
                        if (hasLogo) ...[
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .borderDefault),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(7),
                              child: Image.network(
                                tenant.logoUrl!,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.business,
                                  size: 40,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                        ],
                        // Colores del tema
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Colores del Tema',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  _buildColorBox(
                                    context,
                                    'Primario',
                                    primaryColor,
                                    tenant.primaryColor,
                                  ),
                                  const SizedBox(width: 12),
                                  if (secondaryColor != null)
                                    _buildColorBox(
                                      context,
                                      'Secundario',
                                      secondaryColor,
                                      tenant.secondaryColor!,
                                    ),
                                  if (secondaryColor != null &&
                                      tertiaryColor != null)
                                    const SizedBox(width: 12),
                                  if (tertiaryColor != null)
                                    _buildColorBox(
                                      context,
                                      'Terciario',
                                      tertiaryColor,
                                      tenant.tertiaryColor!,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                // Información detallada
                _DetailRow(label: 'ID', value: tenant.id),
                _DetailRow(
                    label: 'Nombre Legal', value: tenant.legalName ?? '-'),
                _DetailRow(label: 'RFC/Tax ID', value: tenant.taxId ?? '-'),
                _DetailRow(label: 'Teléfono', value: tenant.phone ?? '-'),
                _DetailRow(label: 'Sitio Web', value: tenant.website ?? '-'),
                _DetailRow(
                    label: 'Dirección', value: tenant.addressLine1 ?? '-'),
                _DetailRow(label: 'Ciudad', value: tenant.city ?? '-'),
                _DetailRow(label: 'País', value: tenant.country ?? '-'),
                _DetailRow(label: 'Zona Horaria', value: tenant.timezone),
                _DetailRow(label: 'Moneda', value: tenant.currency),
                _DetailRow(label: 'Modo Tema', value: tenant.themeMode),
                _DetailRow(
                    label: 'Máx. Usuarios', value: tenant.maxUsers.toString()),
                _DetailRow(
                    label: 'Máx. Clientes',
                    value: tenant.maxClients.toString()),
                _DetailRow(label: 'Plan', value: tenant.planType),
                _DetailRow(
                  label: 'Verificado',
                  value: tenant.isVerified ? 'Sí' : 'No',
                ),
                if (tenant.logoUrl != null && tenant.logoUrl!.isNotEmpty)
                  _DetailRow(label: 'Logo URL', value: tenant.logoUrl!),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColorDots(Color primary, Color? secondary, Color? tertiary) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: primary,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 2,
              ),
            ],
          ),
        ),
        if (secondary != null)
          Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.only(left: 2),
            decoration: BoxDecoration(
              color: secondary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1),
            ),
          ),
        if (tertiary != null)
          Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.only(left: 2),
            decoration: BoxDecoration(
              color: tertiary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1),
            ),
          ),
      ],
    );
  }

  Widget _buildColorBox(
      BuildContext context, String label, Color color, String hexValue) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
              fontSize: 11, color: Theme.of(context).colorScheme.textSecondary),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                    color: Theme.of(context).colorScheme.borderDefault),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              hexValue,
              style: const TextStyle(
                fontSize: 11,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }
}

/// Diálogo para crear/editar tenant
class _TenantFormDialog extends StatefulWidget {
  final TenantModel? tenant;

  const _TenantFormDialog({
    this.tenant,
  });

  @override
  State<_TenantFormDialog> createState() => _TenantFormDialogState();
}

class _TenantFormDialogState extends State<_TenantFormDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isExtractingColors = false;

  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _legalNameController;
  late final TextEditingController _taxIdController;
  late final TextEditingController _websiteController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _countryController;
  late final TextEditingController _primaryColorController;
  late final TextEditingController _secondaryColorController;
  late final TextEditingController _tertiaryColorController;
  bool _isActive = true;

  // Logo upload state
  Uint8List? _logoBytes;
  String? _logoFileName;
  String? _logoUrl;

  @override
  void initState() {
    super.initState();
    final t = widget.tenant;
    _codeController = TextEditingController(text: t?.code ?? '');
    _nameController = TextEditingController(text: t?.name ?? '');
    _emailController = TextEditingController(text: t?.email ?? '');
    _phoneController = TextEditingController(text: t?.phone ?? '');
    _legalNameController = TextEditingController(text: t?.legalName ?? '');
    _taxIdController = TextEditingController(text: t?.taxId ?? '');
    _websiteController = TextEditingController(text: t?.website ?? '');
    _addressController = TextEditingController(text: t?.addressLine1 ?? '');
    _cityController = TextEditingController(text: t?.city ?? '');
    _countryController = TextEditingController(text: t?.country ?? 'México');
    _primaryColorController =
        TextEditingController(text: t?.primaryColor ?? '#1976D2');
    _secondaryColorController =
        TextEditingController(text: t?.secondaryColor ?? '#424242');
    _tertiaryColorController =
        TextEditingController(text: t?.tertiaryColor ?? '#757575');
    _isActive = t?.isActive ?? true;
    _logoUrl = t?.logoUrl;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _legalNameController.dispose();
    _taxIdController.dispose();
    _websiteController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _countryController.dispose();
    _primaryColorController.dispose();
    _secondaryColorController.dispose();
    _tertiaryColorController.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );

    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      if (file.bytes != null) {
        setState(() {
          _logoBytes = file.bytes;
          _logoFileName = file.name;
        });
        // Automatically extract colors
        await _extractColorsFromLogo();
      }
    }
  }

  Future<void> _extractColorsFromLogo() async {
    if (_logoBytes == null) return;

    setState(() => _isExtractingColors = true);

    try {
      // Create an ImageProvider from bytes
      final imageProvider = MemoryImage(_logoBytes!);

      // Generate palette
      final paletteGenerator = await PaletteGenerator.fromImageProvider(
        imageProvider,
        maximumColorCount: 10,
      );

      // Get dominant colors
      Color? primary = paletteGenerator.dominantColor?.color;
      Color? secondary = paletteGenerator.vibrantColor?.color ??
          paletteGenerator.mutedColor?.color;
      Color? tertiary = paletteGenerator.lightVibrantColor?.color ??
          paletteGenerator.darkMutedColor?.color;

      // Fallback colors if not found
      primary ??= Colors.blue;
      secondary ??= Colors.grey;
      tertiary ??= Colors.grey.shade600;

      setState(() {
        _primaryColorController.text = _colorToHex(primary!);
        _secondaryColorController.text = _colorToHex(secondary!);
        _tertiaryColorController.text = _colorToHex(tertiary!);
      });
    } catch (e) {
      debugPrint('Error extracting colors: $e');
    } finally {
      setState(() => _isExtractingColors = false);
    }
  }

  String _colorToHex(Color color) {
    // Convert ARGB to hex string using modern API
    final r = (color.r * 255.0)
        .round()
        .clamp(0, 255)
        .toRadixString(16)
        .padLeft(2, '0');
    final g = (color.g * 255.0)
        .round()
        .clamp(0, 255)
        .toRadixString(16)
        .padLeft(2, '0');
    final b = (color.b * 255.0)
        .round()
        .clamp(0, 255)
        .toRadixString(16)
        .padLeft(2, '0');
    return '#${r.toUpperCase()}${g.toUpperCase()}${b.toUpperCase()}';
  }

  Color? _hexToColor(String hex) {
    try {
      final cleanHex = hex.replaceFirst('#', '');
      return Color(int.parse('0xFF$cleanHex'));
    } catch (e) {
      return null;
    }
  }

  Widget _buildColorField(
      String label, TextEditingController controller, Color fallback) {
    final color = _hexToColor(controller.text) ?? fallback;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                      color: Theme.of(context).colorScheme.borderDefault),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: controller,
                  decoration: const InputDecoration(
                    hintText: '#RRGGBB',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                  ),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.tenant != null;

    return AlertDialog(
      title: Text(isEditing ? 'Editar Empresa' : 'Nueva Empresa'),
      content: SizedBox(
        width: 500,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _codeController,
                        decoration: const InputDecoration(
                          labelText: 'Código *',
                          hintText: 'ej: EMP001',
                        ),
                        validator: (value) =>
                            value?.isEmpty == true ? 'Requerido' : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre *',
                          hintText: 'Nombre de la empresa',
                        ),
                        validator: (value) =>
                            value?.isEmpty == true ? 'Requerido' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _legalNameController,
                  decoration: const InputDecoration(
                    labelText: 'Razón Social',
                    hintText: 'Nombre legal de la empresa',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'Email *',
                          hintText: 'contacto@empresa.com',
                        ),
                        validator: (value) =>
                            value?.isEmpty == true ? 'Requerido' : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _phoneController,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono',
                          hintText: '+52 555 123 4567',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _taxIdController,
                        decoration: const InputDecoration(
                          labelText: 'RFC / Tax ID',
                          hintText: 'RFC de la empresa',
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _websiteController,
                        decoration: const InputDecoration(
                          labelText: 'Sitio Web',
                          hintText: 'https://www.empresa.com',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(
                    labelText: 'Dirección',
                    hintText: 'Calle, número, colonia',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _cityController,
                        decoration: const InputDecoration(
                          labelText: 'Ciudad',
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _countryController,
                        decoration: const InputDecoration(
                          labelText: 'País',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Empresa Activa'),
                  value: _isActive,
                  onChanged: (value) => setState(() => _isActive = value),
                ),
                const Divider(height: 32),
                // Logo Section
                const Text('Branding',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    // Logo preview
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: Theme.of(context).colorScheme.borderDefault),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: _logoBytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child:
                                  Image.memory(_logoBytes!, fit: BoxFit.cover),
                            )
                          : _logoUrl != null && _logoUrl!.isNotEmpty
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(_logoUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const Icon(Icons.business, size: 48)),
                                )
                              : const Icon(Icons.business, size: 48),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _isExtractingColors ? null : _pickLogo,
                            icon: const Icon(Icons.upload),
                            label: Text(_logoBytes != null
                                ? 'Cambiar Logo'
                                : 'Subir Logo'),
                          ),
                          if (_logoFileName != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(_logoFileName!,
                                  style: const TextStyle(fontSize: 12)),
                            ),
                          if (_isExtractingColors)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                  SizedBox(width: 8),
                                  Text('Extrayendo colores...'),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Colors Section
                const Text('Colores del Tema',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildColorField(
                        'Primario', _primaryColorController, Colors.blue),
                    const SizedBox(width: 12),
                    _buildColorField(
                        'Secundario', _secondaryColorController, Colors.grey),
                    const SizedBox(width: 12),
                    _buildColorField('Terciario', _tertiaryColorController,
                        Colors.grey.shade600),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _save,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(isEditing ? 'Guardar' : 'Crear'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final provider = Provider.of<tenants_provider.TenantsManagementProvider>(
          context,
          listen: false);

      // Capturar el messenger antes de operaciones asíncronas
      final scaffoldMessenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      final isEditing = widget.tenant != null;

      if (isEditing) {
        // EDITAR TENANT EXISTENTE

        // PRIMERO: Subir logo si se seleccionó uno nuevo
        String? newLogoUrl;
        if (_logoBytes != null && _logoFileName != null) {
          try {
            setState(
                () => _isExtractingColors = true); // Reusar para indicar subida
            final result = await provider.uploadLogo(
              widget.tenant!.id,
              _logoBytes!.toList(),
              _logoFileName!,
              description: 'Logo de ${_nameController.text.trim()}',
            );
            if (result != null) {
              newLogoUrl = result.logoUrl;
            }
          } catch (e) {
            debugPrint('Error al subir logo: $e');
          } finally {
            if (mounted) {
              setState(() => _isExtractingColors = false);
            }
          }
        }

        // SEGUNDO: Actualizar tenant con todos los datos (incluyendo logoUrl si se subió)
        final request = UpdateTenantRequest(
          code: _codeController.text.trim(),
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          legalName: _legalNameController.text.trim().isNotEmpty
              ? _legalNameController.text.trim()
              : null,
          phone: _phoneController.text.trim().isNotEmpty
              ? _phoneController.text.trim()
              : null,
          taxId: _taxIdController.text.trim().isNotEmpty
              ? _taxIdController.text.trim()
              : null,
          website: _websiteController.text.trim().isNotEmpty
              ? _websiteController.text.trim()
              : null,
          addressLine1: _addressController.text.trim().isNotEmpty
              ? _addressController.text.trim()
              : null,
          city: _cityController.text.trim().isNotEmpty
              ? _cityController.text.trim()
              : null,
          country: _countryController.text.trim().isNotEmpty
              ? _countryController.text.trim()
              : null,
          primaryColor: _primaryColorController.text.trim(),
          secondaryColor: _secondaryColorController.text.trim(),
          tertiaryColor: _tertiaryColorController.text.trim(),
          logoUrl: newLogoUrl, // Incluir URL del logo si se subió
          isActive: _isActive,
        );

        final success = await provider.updateTenant(widget.tenant!.id, request);

        if (!mounted) return;

        if (success) {
          navigator.pop();
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(newLogoUrl != null
                      ? 'Empresa y logo actualizados exitosamente'
                      : 'Empresa actualizada exitosamente'),
                ],
              ),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Text(provider.error ?? 'Error al actualizar empresa'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        // CREAR NUEVO TENANT
        final request = CreateTenantRequest(
          code: _codeController.text.trim(),
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          legalName: _legalNameController.text.trim().isNotEmpty
              ? _legalNameController.text.trim()
              : null,
          phone: _phoneController.text.trim().isNotEmpty
              ? _phoneController.text.trim()
              : null,
          taxId: _taxIdController.text.trim().isNotEmpty
              ? _taxIdController.text.trim()
              : null,
          website: _websiteController.text.trim().isNotEmpty
              ? _websiteController.text.trim()
              : null,
          addressLine1: _addressController.text.trim().isNotEmpty
              ? _addressController.text.trim()
              : null,
          city: _cityController.text.trim().isNotEmpty
              ? _cityController.text.trim()
              : null,
          country: _countryController.text.trim().isNotEmpty
              ? _countryController.text.trim()
              : null,
          primaryColor: _primaryColorController.text.trim(),
          secondaryColor: _secondaryColorController.text.trim(),
          tertiaryColor: _tertiaryColorController.text.trim(),
          isActive: _isActive,
        );

        final success = await provider.createTenant(request);

        if (!mounted) return;

        if (success) {
          // Subir logo si se seleccionó uno (después de crear)
          if (_logoBytes != null && _logoFileName != null) {
            try {
              // Buscar el tenant recién creado por código
              final tenants = provider.tenants;
              final createdTenant = tenants.firstWhere(
                (t) => t.code == _codeController.text.trim(),
                orElse: () => tenants.last,
              );
              await provider.uploadLogo(
                createdTenant.id,
                _logoBytes!.toList(),
                _logoFileName!,
                description: 'Logo de ${createdTenant.name}',
              );
            } catch (e) {
              debugPrint('Error al subir logo para nuevo tenant: $e');
            }
          }

          if (!mounted) return;
          navigator.pop();
          scaffoldMessenger.showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Empresa creada exitosamente'),
                ],
              ),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Text(provider.error ?? 'Error al crear empresa'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
