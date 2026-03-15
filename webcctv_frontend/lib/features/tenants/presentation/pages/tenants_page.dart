import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tenant_provider.dart' as tenants_provider;
import '../../data/models/tenant_model.dart';

/// Página de gestión de tenants (empresas)
class TenantsPage extends StatefulWidget {
  const TenantsPage({super.key});

  @override
  State<TenantsPage> createState() => _TenantsPageState();
}

class _TenantsPageState extends State<TenantsPage> {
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de Empresas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<tenants_provider.TenantsManagementProvider>(context,
                      listen: false)
                  .loadTenants();
            },
          ),
        ],
      ),
      body: Consumer<tenants_provider.TenantsManagementProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.tenants.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null && provider.tenants.isEmpty) {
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
                    onPressed: () => provider.loadTenants(),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Estadísticas
              _buildStats(provider),
              const Divider(),
              // Lista de tenants
              Expanded(
                child: provider.tenants.isEmpty
                    ? const Center(
                        child: Text('No hay empresas disponibles'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: provider.tenants.length,
                        itemBuilder: (context, index) {
                          final tenant = provider.tenants[index];
                          return _TenantCard(tenant: tenant);
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateTenantDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildStats(tenants_provider.TenantsManagementProvider provider) {
    final totalTenants = provider.tenants.length;
    final activeTenants = provider.tenants.where((t) => t.isActive).length;
    final verifiedTenants = provider.tenants.where((t) => t.isVerified).length;

    return Padding(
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
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const TenantFormPage(),
      ),
    );
  }
}

/// Tarjeta de tenant
class _TenantCard extends StatelessWidget {
  final TenantModel tenant;

  const _TenantCard({required this.tenant});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Color(
            int.parse(tenant.primaryColor.replaceFirst('#', '0xFF')),
          ),
          child: Text(
            tenant.name.substring(0, 1).toUpperCase(),
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          tenant.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Código: ${tenant.code}'),
            if (tenant.email.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Email: ${tenant.email}'),
            ],
            const SizedBox(height: 4),
            Row(
              children: [
                if (tenant.isActive)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Activo',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green.shade900,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Inactivo',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.red.shade900,
                      ),
                    ),
                  ),
                if (tenant.isVerified) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Verificado',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange.shade900,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    tenant.planType.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blue.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => TenantFormPage(tenant: tenant),
                ),
              );
            } else if (value == 'delete') {
              _showDeleteConfirmation(context, tenant);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit, size: 20),
                  SizedBox(width: 8),
                  Text('Editar'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, color: Colors.red, size: 20),
                  SizedBox(width: 8),
                  Text('Eliminar', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, TenantModel tenant) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar Empresa'),
        content: Text('¿Está seguro de eliminar la empresa "${tenant.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final provider =
                  Provider.of<tenants_provider.TenantsManagementProvider>(
                context,
                listen: false,
              );
              final scaffoldMessenger = ScaffoldMessenger.of(context);

              final success = await provider.deleteTenant(tenant.id);

              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }

              if (!dialogContext.mounted) return;

              if (success) {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                      content: Text('Empresa eliminada exitosamente')),
                );
              } else {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content:
                        Text(provider.error ?? 'Error al eliminar empresa'),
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

/// Página de formulario para crear/editar tenant
class TenantFormPage extends StatefulWidget {
  final TenantModel? tenant;

  const TenantFormPage({super.key, this.tenant});

  @override
  State<TenantFormPage> createState() => _TenantFormPageState();
}

class _TenantFormPageState extends State<TenantFormPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _codeController;
  late TextEditingController _nameController;
  late TextEditingController _legalNameController;
  late TextEditingController _taxIdController;
  late TextEditingController _taxRegimeController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _websiteController;
  late TextEditingController _addressLine1Controller;
  late TextEditingController _addressLine2Controller;
  late TextEditingController _cityController;
  late TextEditingController _stateController;
  late TextEditingController _postalCodeController;
  late TextEditingController _countryController;
  late TextEditingController _logoUrlController;
  late TextEditingController _primaryColorController;
  late TextEditingController _secondaryColorController;
  late TextEditingController _timezoneController;
  late TextEditingController _localeController;
  late TextEditingController _currencyController;
  late TextEditingController _maxUsersController;
  late TextEditingController _maxClientsController;
  late TextEditingController _maxAssetsController;

  String _planType = 'standard';
  bool _isActive = true;
  bool _isVerified = false;

  @override
  void initState() {
    super.initState();
    final tenant = widget.tenant;
    _codeController = TextEditingController(text: tenant?.code ?? '');
    _nameController = TextEditingController(text: tenant?.name ?? '');
    _legalNameController = TextEditingController(text: tenant?.legalName ?? '');
    _taxIdController = TextEditingController(text: tenant?.taxId ?? '');
    _taxRegimeController = TextEditingController(text: tenant?.taxRegime ?? '');
    _emailController = TextEditingController(text: tenant?.email ?? '');
    _phoneController = TextEditingController(text: tenant?.phone ?? '');
    _websiteController = TextEditingController(text: tenant?.website ?? '');
    _addressLine1Controller =
        TextEditingController(text: tenant?.addressLine1 ?? '');
    _addressLine2Controller =
        TextEditingController(text: tenant?.addressLine2 ?? '');
    _cityController = TextEditingController(text: tenant?.city ?? '');
    _stateController = TextEditingController(text: tenant?.state ?? '');
    _postalCodeController =
        TextEditingController(text: tenant?.postalCode ?? '');
    _countryController =
        TextEditingController(text: tenant?.country ?? 'México');
    _logoUrlController = TextEditingController(text: tenant?.logoUrl ?? '');
    _primaryColorController =
        TextEditingController(text: tenant?.primaryColor ?? '#1976D2');
    _secondaryColorController =
        TextEditingController(text: tenant?.secondaryColor ?? '');
    _timezoneController =
        TextEditingController(text: tenant?.timezone ?? 'America/Mexico_City');
    _localeController = TextEditingController(text: tenant?.locale ?? 'es-MX');
    _currencyController =
        TextEditingController(text: tenant?.currency ?? 'MXN');
    _maxUsersController =
        TextEditingController(text: tenant?.maxUsers.toString() ?? '50');
    _maxClientsController =
        TextEditingController(text: tenant?.maxClients.toString() ?? '100');
    _maxAssetsController =
        TextEditingController(text: tenant?.maxAssets.toString() ?? '1000');

    if (tenant != null) {
      _planType = tenant.planType;
      _isActive = tenant.isActive;
      _isVerified = tenant.isVerified;
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _legalNameController.dispose();
    _taxIdController.dispose();
    _taxRegimeController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _websiteController.dispose();
    _addressLine1Controller.dispose();
    _addressLine2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _countryController.dispose();
    _logoUrlController.dispose();
    _primaryColorController.dispose();
    _secondaryColorController.dispose();
    _timezoneController.dispose();
    _localeController.dispose();
    _currencyController.dispose();
    _maxUsersController.dispose();
    _maxClientsController.dispose();
    _maxAssetsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tenant == null ? 'Crear Empresa' : 'Editar Empresa'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Información básica
            _buildSectionTitle('Información Básica'),
            TextFormField(
              controller: _codeController,
              decoration: const InputDecoration(
                labelText: 'Código *',
                hintText: 'Ej: SYMTICKETS',
                border: OutlineInputBorder(),
              ),
              enabled: widget.tenant == null,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'El código es requerido';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nombre Comercial *',
                hintText: 'Nombre de la empresa',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'El nombre es requerido';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _legalNameController,
              decoration: const InputDecoration(
                labelText: 'Razón Social',
                hintText: 'Razón social legal',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),

            // Identificación fiscal
            _buildSectionTitle('Identificación Fiscal'),
            TextFormField(
              controller: _taxIdController,
              decoration: const InputDecoration(
                labelText: 'RFC / Tax ID',
                hintText: 'RFC o identificación fiscal',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _taxRegimeController,
              decoration: const InputDecoration(
                labelText: 'Régimen Fiscal',
                hintText: 'Régimen fiscal',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),

            // Contacto
            _buildSectionTitle('Contacto'),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email *',
                hintText: 'email@ejemplo.com',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'El email es requerido';
                }
                if (!value.contains('@')) {
                  return 'Email inválido';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Teléfono',
                hintText: '+52 55 1234 5678',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _websiteController,
              decoration: const InputDecoration(
                labelText: 'Sitio Web',
                hintText: 'https://www.ejemplo.com',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 24),

            // Dirección
            _buildSectionTitle('Dirección'),
            TextFormField(
              controller: _addressLine1Controller,
              decoration: const InputDecoration(
                labelText: 'Dirección Línea 1',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _addressLine2Controller,
              decoration: const InputDecoration(
                labelText: 'Dirección Línea 2',
                border: OutlineInputBorder(),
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
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _stateController,
                    decoration: const InputDecoration(
                      labelText: 'Estado',
                      border: OutlineInputBorder(),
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
                    controller: _postalCodeController,
                    decoration: const InputDecoration(
                      labelText: 'Código Postal',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _countryController,
                    decoration: const InputDecoration(
                      labelText: 'País',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Configuración de marca
            _buildSectionTitle('Configuración de Marca'),
            TextFormField(
              controller: _logoUrlController,
              decoration: const InputDecoration(
                labelText: 'URL del Logo',
                hintText: 'https://ejemplo.com/logo.png',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _primaryColorController,
                    decoration: const InputDecoration(
                      labelText: 'Color Primario',
                      hintText: '#1976D2',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _secondaryColorController,
                    decoration: const InputDecoration(
                      labelText: 'Color Secundario',
                      hintText: '#424242',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Configuración del sistema
            _buildSectionTitle('Configuración del Sistema'),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _timezoneController,
                    decoration: const InputDecoration(
                      labelText: 'Zona Horaria',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _localeController,
                    decoration: const InputDecoration(
                      labelText: 'Idioma',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _currencyController,
              decoration: const InputDecoration(
                labelText: 'Moneda',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),

            // Límites y plan
            _buildSectionTitle('Límites y Plan'),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _maxUsersController,
                    decoration: const InputDecoration(
                      labelText: 'Max Usuarios',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _maxClientsController,
                    decoration: const InputDecoration(
                      labelText: 'Max Clientes',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _maxAssetsController,
                    decoration: const InputDecoration(
                      labelText: 'Max Equipos',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: ValueKey(_planType),
              initialValue: _planType,
              decoration: const InputDecoration(
                labelText: 'Tipo de Plan',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'basic', child: Text('Básico')),
                DropdownMenuItem(value: 'standard', child: Text('Estándar')),
                DropdownMenuItem(
                    value: 'enterprise', child: Text('Empresarial')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _planType = value;
                  });
                }
              },
            ),
            const SizedBox(height: 24),

            // Estado
            _buildSectionTitle('Estado'),
            SwitchListTile(
              title: const Text('Activo'),
              value: _isActive,
              onChanged: (value) {
                setState(() {
                  _isActive = value;
                });
              },
            ),
            if (widget.tenant != null)
              SwitchListTile(
                title: const Text('Verificado'),
                value: _isVerified,
                onChanged: (value) {
                  setState(() {
                    _isVerified = value;
                  });
                },
              ),
            const SizedBox(height: 32),

            // Botones
            ElevatedButton(
              onPressed: _handleSubmit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                  widget.tenant == null ? 'Crear Empresa' : 'Guardar Cambios'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final provider = Provider.of<tenants_provider.TenantsManagementProvider>(
        context,
        listen: false);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    bool success;
    if (widget.tenant == null) {
      // Crear
      success = await provider.createTenant(
        CreateTenantRequest(
          code: _codeController.text.trim(),
          name: _nameController.text.trim(),
          legalName: _legalNameController.text.trim().isEmpty
              ? null
              : _legalNameController.text.trim(),
          taxId: _taxIdController.text.trim().isEmpty
              ? null
              : _taxIdController.text.trim(),
          taxRegime: _taxRegimeController.text.trim().isEmpty
              ? null
              : _taxRegimeController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
          website: _websiteController.text.trim().isEmpty
              ? null
              : _websiteController.text.trim(),
          addressLine1: _addressLine1Controller.text.trim().isEmpty
              ? null
              : _addressLine1Controller.text.trim(),
          addressLine2: _addressLine2Controller.text.trim().isEmpty
              ? null
              : _addressLine2Controller.text.trim(),
          city: _cityController.text.trim().isEmpty
              ? null
              : _cityController.text.trim(),
          state: _stateController.text.trim().isEmpty
              ? null
              : _stateController.text.trim(),
          postalCode: _postalCodeController.text.trim().isEmpty
              ? null
              : _postalCodeController.text.trim(),
          country: _countryController.text.trim().isEmpty
              ? null
              : _countryController.text.trim(),
          logoUrl: _logoUrlController.text.trim().isEmpty
              ? null
              : _logoUrlController.text.trim(),
          primaryColor: _primaryColorController.text.trim(),
          secondaryColor: _secondaryColorController.text.trim().isEmpty
              ? null
              : _secondaryColorController.text.trim(),
          timezone: _timezoneController.text.trim(),
          locale: _localeController.text.trim(),
          currency: _currencyController.text.trim(),
          maxUsers: int.tryParse(_maxUsersController.text.trim()),
          maxClients: int.tryParse(_maxClientsController.text.trim()),
          maxAssets: int.tryParse(_maxAssetsController.text.trim()),
          planType: _planType,
          isActive: _isActive,
        ),
      );
    } else {
      // Actualizar
      success = await provider.updateTenant(
        widget.tenant!.id,
        UpdateTenantRequest(
          code: _codeController.text.trim(),
          name: _nameController.text.trim(),
          legalName: _legalNameController.text.trim().isEmpty
              ? null
              : _legalNameController.text.trim(),
          taxId: _taxIdController.text.trim().isEmpty
              ? null
              : _taxIdController.text.trim(),
          taxRegime: _taxRegimeController.text.trim().isEmpty
              ? null
              : _taxRegimeController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
          website: _websiteController.text.trim().isEmpty
              ? null
              : _websiteController.text.trim(),
          addressLine1: _addressLine1Controller.text.trim().isEmpty
              ? null
              : _addressLine1Controller.text.trim(),
          addressLine2: _addressLine2Controller.text.trim().isEmpty
              ? null
              : _addressLine2Controller.text.trim(),
          city: _cityController.text.trim().isEmpty
              ? null
              : _cityController.text.trim(),
          state: _stateController.text.trim().isEmpty
              ? null
              : _stateController.text.trim(),
          postalCode: _postalCodeController.text.trim().isEmpty
              ? null
              : _postalCodeController.text.trim(),
          country: _countryController.text.trim().isEmpty
              ? null
              : _countryController.text.trim(),
          logoUrl: _logoUrlController.text.trim().isEmpty
              ? null
              : _logoUrlController.text.trim(),
          primaryColor: _primaryColorController.text.trim(),
          secondaryColor: _secondaryColorController.text.trim().isEmpty
              ? null
              : _secondaryColorController.text.trim(),
          timezone: _timezoneController.text.trim(),
          locale: _localeController.text.trim(),
          currency: _currencyController.text.trim(),
          maxUsers: int.tryParse(_maxUsersController.text.trim()),
          maxClients: int.tryParse(_maxClientsController.text.trim()),
          maxAssets: int.tryParse(_maxAssetsController.text.trim()),
          planType: _planType,
          isActive: _isActive,
          isVerified: _isVerified,
        ),
      );
    }

    if (!mounted) return;

    if (success) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.tenant == null
                ? 'Empresa creada exitosamente'
                : 'Empresa actualizada exitosamente',
          ),
        ),
      );
      Navigator.of(context).pop();
    } else {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(provider.error ?? 'Error al guardar empresa'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
