import 'package:flutter/material.dart';
import '../../../../core/theme/app_color_scheme.dart';
import '../../data/menu_service.dart';

/// Widget para la pestaña de administración de menú - Versión refactorizada
class MenuAdminTabV2 extends StatefulWidget {
  const MenuAdminTabV2({super.key});

  @override
  State<MenuAdminTabV2> createState() => _MenuAdminTabV2State();
}

class _MenuAdminTabV2State extends State<MenuAdminTabV2>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Datos
  List<MenuItemData> _allItems = [];
  List<MenuTemplateData> _templates = [];
  bool _isLoading = false;
  String? _error;

  // Selección actual
  MenuTemplateData? _selectedTemplate;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        MenuService.getMenuItemsForAdmin(),
        MenuService.getMenuTemplates(),
      ]);

      if (!mounted) return;
      setState(() {
        _allItems = results[0] as List<MenuItemData>;
        _templates = results[1] as List<MenuTemplateData>;
        _isLoading = false;

        // Seleccionar template por defecto
        if (_selectedTemplate == null && _templates.isNotEmpty) {
          _selectedTemplate = _templates.firstWhere(
            (t) => t.isDefault,
            orElse: () => _templates.first,
          );
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error cargando datos: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final primaryColor = Theme.of(context).primaryColor;

    return Container(
      color: colorScheme.backgroundPrimary,
      child: Column(
        children: [
          // Header con tabs principales
          Container(
            color: colorScheme.surfaceElevated,
            child: Column(
              children: [
                // Título y refresh
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      Icon(Icons.menu_book, color: primaryColor, size: 28),
                      const SizedBox(width: 12),
                      Text(
                        'Administración de Menú',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const Spacer(),
                      if (_isLoading)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        IconButton(
                          icon: const Icon(Icons.refresh),
                          tooltip: 'Refrescar todo',
                          onPressed: _loadData,
                        ),
                    ],
                  ),
                ),
                // Tabs
                TabBar(
                  controller: _tabController,
                  labelColor: primaryColor,
                  unselectedLabelColor: colorScheme.textSecondary,
                  indicatorColor: primaryColor,
                  indicatorWeight: 3,
                  tabs: const [
                    Tab(
                      icon: Icon(Icons.dashboard_customize),
                      text: 'Plantillas',
                    ),
                    Tab(
                      icon: Icon(Icons.list_alt),
                      text: 'Items',
                    ),
                    Tab(
                      icon: Icon(Icons.link),
                      text: 'Asignaciones',
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Contenido
          Expanded(
            child: _isLoading && _templates.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _error != null && _templates.isEmpty
                    ? _buildErrorState()
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _TemplatesPanel(
                            templates: _templates,
                            onRefresh: _loadData,
                            onTemplateSelected: (t) =>
                                _selectTemplateForAssignment(t),
                          ),
                          _ItemsPanel(
                            items: _allItems,
                            templates: _templates,
                            onRefresh: _loadData,
                          ),
                          _AssignmentsPanel(
                            templates: _templates,
                            selectedTemplate: _selectedTemplate,
                            onTemplateChanged: (t) =>
                                setState(() => _selectedTemplate = t),
                            onRefresh: _loadData,
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  void _selectTemplateForAssignment(MenuTemplateData template) {
    setState(() => _selectedTemplate = template);
    _tabController.animateTo(2); // Ir a pestaña de asignaciones
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(_error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
            onPressed: _loadData,
          ),
        ],
      ),
    );
  }
}

// ==================== PANEL DE PLANTILLAS ====================
class _TemplatesPanel extends StatefulWidget {
  final List<MenuTemplateData> templates;
  final VoidCallback onRefresh;
  final Function(MenuTemplateData) onTemplateSelected;

  const _TemplatesPanel({
    required this.templates,
    required this.onRefresh,
    required this.onTemplateSelected,
  });

  @override
  State<_TemplatesPanel> createState() => _TemplatesPanelState();
}

class _TemplatesPanelState extends State<_TemplatesPanel> {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        // Barra de herramientas
        Container(
          padding: const EdgeInsets.all(16),
          color: colorScheme.surfaceElevated.withValues(alpha: 0.5),
          child: Row(
            children: [
              _StatBadge(
                icon: Icons.dashboard_customize,
                label: 'Plantillas',
                value: widget.templates.length.toString(),
                color: Colors.purple,
              ),
              const Spacer(),
              ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Nueva Plantilla'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _showTemplateDialog(context, null),
              ),
            ],
          ),
        ),
        // Lista de plantillas
        Expanded(
          child: widget.templates.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: widget.templates.length,
                  itemBuilder: (context, index) {
                    final template = widget.templates[index];
                    return _TemplateCard(
                      template: template,
                      onEdit: () => _showTemplateDialog(context, template),
                      onDelete: () => _confirmDeleteTemplate(template),
                      onManageItems: () => widget.onTemplateSelected(template),
                      onAssignTenants: () =>
                          _showTenantAssignmentDialog(template),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.dashboard_customize_outlined,
              size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'No hay plantillas de menú',
            style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            'Crea una plantilla para organizar los items de menú',
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Future<void> _showTemplateDialog(
      BuildContext context, MenuTemplateData? template) async {
    final nameController = TextEditingController(text: template?.name ?? '');
    final descController =
        TextEditingController(text: template?.description ?? '');
    bool isDefault = template?.isDefault ?? false;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title:
              Text(template == null ? 'Nueva Plantilla' : 'Editar Plantilla'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre *',
                    hintText: 'Ej: Menú Administrador',
                    border: OutlineInputBorder(),
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    hintText: 'Descripción opcional',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Plantilla por defecto'),
                  subtitle: const Text('Se usará para nuevos tenants'),
                  value: isDefault,
                  onChanged: (v) => setDialogState(() => isDefault = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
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

                final data = {
                  'name': nameController.text.trim(),
                  'description': descController.text.trim().isEmpty
                      ? null
                      : descController.text.trim(),
                  'is_default': isDefault,
                };

                bool success;
                if (template == null) {
                  success = await MenuService.createTemplate(data);
                } else {
                  success = await MenuService.updateTemplate(template.id, data);
                }

                if (context.mounted) {
                  Navigator.pop(context, success);
                }
              },
              child: Text(template == null ? 'Crear' : 'Guardar'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      widget.onRefresh();
    }
  }

  Future<void> _confirmDeleteTemplate(MenuTemplateData template) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar plantilla?'),
        content: Text(
            'Se eliminará la plantilla "${template.name}" y sus asignaciones.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child:
                const Text('Eliminar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await MenuService.deleteTemplate(template.id);
      if (success) {
        widget.onRefresh();
      }
    }
  }

  Future<void> _showTenantAssignmentDialog(MenuTemplateData template) async {
    // Cargar tenants
    final allTenants = await MenuService.getAllTenants();
    final assignedTenants =
        await MenuService.getTenantsForTemplate(template.id);
    final assignedIds = assignedTenants.map((t) => t.id).toSet();

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (context) => _TenantAssignmentDialog(
        template: template,
        allTenants: allTenants,
        initialAssignedIds: assignedIds,
        onSave: (selectedIds) async {
          final success = await MenuService.assignTenantsToTemplate(
            template.id,
            selectedIds.toList(),
          );
          if (success) {
            widget.onRefresh();
          }
          return success;
        },
      ),
    );
  }
}

// ==================== PANEL DE ITEMS ====================
class _ItemsPanel extends StatefulWidget {
  final List<MenuItemData> items;
  final List<MenuTemplateData> templates;
  final VoidCallback onRefresh;

  const _ItemsPanel({
    required this.items,
    required this.templates,
    required this.onRefresh,
  });

  @override
  State<_ItemsPanel> createState() => _ItemsPanelState();
}

class _ItemsPanelState extends State<_ItemsPanel> {
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MenuItemData> get _filteredItems {
    if (_searchQuery.isEmpty) return widget.items;
    return widget.items.where((item) {
      return item.label.toLowerCase().contains(_searchQuery) ||
          item.code.toLowerCase().contains(_searchQuery) ||
          (item.route?.toLowerCase().contains(_searchQuery) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final mainItems = _filteredItems.where((i) => i.parentId == null).toList();
    final childItems = _filteredItems.where((i) => i.parentId != null).toList();

    return Column(
      children: [
        // Barra de herramientas
        Container(
          padding: const EdgeInsets.all(16),
          color: colorScheme.surfaceElevated.withValues(alpha: 0.5),
          child: Row(
            children: [
              _StatBadge(
                icon: Icons.menu,
                label: 'Principales',
                value: mainItems.length.toString(),
                color: Colors.blue,
              ),
              const SizedBox(width: 12),
              _StatBadge(
                icon: Icons.subdirectory_arrow_right,
                label: 'Subitems',
                value: childItems.length.toString(),
                color: Colors.teal,
              ),
              const SizedBox(width: 16),
              // Búsqueda
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar items...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    isDense: true,
                  ),
                  onChanged: (v) =>
                      setState(() => _searchQuery = v.toLowerCase()),
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Nuevo Item'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _showItemDialog(context, null),
              ),
            ],
          ),
        ),
        // Lista de items
        Expanded(
          child: widget.items.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: mainItems.length,
                  itemBuilder: (context, index) {
                    final item = mainItems[index];
                    final children =
                        childItems.where((c) => c.parentId == item.id).toList();
                    return _MenuItemCard(
                      item: item,
                      children: children,
                      templates: widget.templates,
                      onEdit: () => _showItemDialog(context, item),
                      onDelete: () => _confirmDeleteItem(item),
                      onToggle: () => _toggleItem(item),
                      onAddChild: () =>
                          _showItemDialog(context, null, parentId: item.id),
                      onViewTemplates: () => _showItemTemplatesDialog(item),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.menu_outlined, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'No hay items de menú',
            style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            'Crea items que luego podrás asignar a plantillas',
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Future<void> _showItemDialog(BuildContext context, MenuItemData? item,
      {String? parentId}) async {
    final codeController = TextEditingController(text: item?.code ?? '');
    final labelController = TextEditingController(text: item?.label ?? '');
    final iconController = TextEditingController(text: item?.icon ?? '');
    final routeController = TextEditingController(text: item?.route ?? '');
    final orderController =
        TextEditingController(text: item?.displayOrder.toString() ?? '0');
    final permissionController =
        TextEditingController(text: item?.requiredPermission ?? '');
    bool isActive = item?.isActive ?? true;
    bool isVisible = item?.isVisible ?? true;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(item == null ? 'Nuevo Item de Menú' : 'Editar Item'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: codeController,
                          decoration: const InputDecoration(
                            labelText: 'Código *',
                            hintText: 'Ej: dashboard',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: labelController,
                          decoration: const InputDecoration(
                            labelText: 'Etiqueta *',
                            hintText: 'Ej: Panel Principal',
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
                        child: TextField(
                          controller: iconController,
                          decoration: const InputDecoration(
                            labelText: 'Icono',
                            hintText: 'Ej: dashboard',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.emoji_emotions),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: routeController,
                          decoration: const InputDecoration(
                            labelText: 'Ruta',
                            hintText: 'Ej: /dashboard',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.link),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: orderController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Orden',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.sort),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: permissionController,
                          decoration: const InputDecoration(
                            labelText: 'Permiso requerido',
                            hintText: 'Ej: admin.view',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.security),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SwitchListTile(
                          title: const Text('Activo'),
                          value: isActive,
                          onChanged: (v) => setDialogState(() => isActive = v),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      Expanded(
                        child: SwitchListTile(
                          title: const Text('Visible'),
                          value: isVisible,
                          onChanged: (v) => setDialogState(() => isVisible = v),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                  if (parentId != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.subdirectory_arrow_right,
                                color: Colors.blue.shade700),
                            const SizedBox(width: 8),
                            Text(
                              'Este item será un subitem',
                              style: TextStyle(color: Colors.blue.shade700),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (codeController.text.trim().isEmpty ||
                    labelController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Código y etiqueta son requeridos')),
                  );
                  return;
                }

                final data = {
                  'code': codeController.text.trim(),
                  'label': labelController.text.trim(),
                  'icon': iconController.text.trim().isEmpty
                      ? null
                      : iconController.text.trim(),
                  'route': routeController.text.trim().isEmpty
                      ? null
                      : routeController.text.trim(),
                  'display_order': int.tryParse(orderController.text) ?? 0,
                  'is_active': isActive,
                  'is_visible': isVisible,
                  'required_permission':
                      permissionController.text.trim().isEmpty
                          ? null
                          : permissionController.text.trim(),
                  if (parentId != null) 'parent_id': parentId,
                };

                bool success;
                if (item == null) {
                  success = await MenuService.createMenuItem(data);
                } else {
                  success = await MenuService.updateMenuItem(item.id, data);
                }

                if (context.mounted) {
                  Navigator.pop(context, success);
                }
              },
              child: Text(item == null ? 'Crear' : 'Guardar'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      widget.onRefresh();
    }
  }

  Future<void> _confirmDeleteItem(MenuItemData item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar item?'),
        content: Text('Se eliminará el item "${item.label}" y sus subitems.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child:
                const Text('Eliminar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await MenuService.deleteMenuItem(item.id);
      if (success) {
        widget.onRefresh();
      }
    }
  }

  Future<void> _toggleItem(MenuItemData item) async {
    final success = await MenuService.toggleMenuItem(item.id, !item.isActive);
    if (success) {
      widget.onRefresh();
    }
  }

  Future<void> _showItemTemplatesDialog(MenuItemData item) async {
    final templates = await MenuService.getItemTemplates(item.id);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Plantillas con "${item.label}"'),
        content: SizedBox(
          width: 400,
          child: templates.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Este item no está asignado a ninguna plantilla'),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: templates.length,
                  itemBuilder: (context, index) {
                    final t = templates[index];
                    return ListTile(
                      leading: Icon(
                        t.isDefault ? Icons.star : Icons.dashboard_customize,
                        color: t.isDefault ? Colors.amber : Colors.grey,
                      ),
                      title: Text(t.name),
                      subtitle: Text('Orden: ${t.displayOrder}'),
                      trailing: t.isVisible
                          ? const Icon(Icons.visibility, color: Colors.green)
                          : const Icon(Icons.visibility_off,
                              color: Colors.grey),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}

// ==================== PANEL DE ASIGNACIONES ====================
class _AssignmentsPanel extends StatefulWidget {
  final List<MenuTemplateData> templates;
  final MenuTemplateData? selectedTemplate;
  final Function(MenuTemplateData?) onTemplateChanged;
  final VoidCallback onRefresh;

  const _AssignmentsPanel({
    required this.templates,
    required this.selectedTemplate,
    required this.onTemplateChanged,
    required this.onRefresh,
  });

  @override
  State<_AssignmentsPanel> createState() => _AssignmentsPanelState();
}

class _AssignmentsPanelState extends State<_AssignmentsPanel> {
  List<TemplateItemAssignment> _assignedItems = [];
  List<MenuItemData> _unassignedItems = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.selectedTemplate != null) {
      _loadAssignments();
    }
  }

  @override
  void didUpdateWidget(covariant _AssignmentsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedTemplate?.id != oldWidget.selectedTemplate?.id) {
      _loadAssignments();
    }
  }

  Future<void> _loadAssignments() async {
    if (widget.selectedTemplate == null) return;

    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        MenuService.getTemplateItems(widget.selectedTemplate!.id),
        MenuService.getUnassignedItems(widget.selectedTemplate!.id),
      ]);

      if (!mounted) return;
      setState(() {
        _assignedItems = results[0] as List<TemplateItemAssignment>;
        _unassignedItems = results[1] as List<MenuItemData>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        // Selector de plantilla
        Container(
          padding: const EdgeInsets.all(16),
          color: colorScheme.surfaceElevated.withValues(alpha: 0.5),
          child: Row(
            children: [
              const Text('Plantilla: ',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<MenuTemplateData>(
                      isExpanded: true,
                      value: widget.selectedTemplate,
                      hint: const Text('Selecciona una plantilla'),
                      items: widget.templates
                          .map((t) => DropdownMenuItem(
                                value: t,
                                child: Row(
                                  children: [
                                    Icon(
                                      t.isDefault
                                          ? Icons.star
                                          : Icons.dashboard_customize,
                                      size: 18,
                                      color: t.isDefault
                                          ? Colors.amber
                                          : Colors.grey,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(t.name),
                                    if (t.isDefault)
                                      Container(
                                        margin: const EdgeInsets.only(left: 8),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.shade100,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: const Text('Default',
                                            style: TextStyle(fontSize: 10)),
                                      ),
                                  ],
                                ),
                              ))
                          .toList(),
                      onChanged: (v) {
                        widget.onTemplateChanged(v);
                      },
                    ),
                  ),
                ),
              ),
              if (widget.selectedTemplate != null) ...[
                const SizedBox(width: 16),
                _StatBadge(
                  icon: Icons.check_circle,
                  label: 'Asignados',
                  value: _assignedItems.length.toString(),
                  color: Colors.green,
                ),
                const SizedBox(width: 8),
                _StatBadge(
                  icon: Icons.add_circle_outline,
                  label: 'Disponibles',
                  value: _unassignedItems.length.toString(),
                  color: Colors.orange,
                ),
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadAssignments,
                ),
              ],
            ],
          ),
        ),
        // Contenido
        Expanded(
          child: widget.selectedTemplate == null
              ? _buildSelectTemplateState()
              : _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildAssignmentContent(context),
        ),
      ],
    );
  }

  Widget _buildSelectTemplateState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.dashboard_customize,
              size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'Selecciona una plantilla',
            style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            'Para ver y gestionar sus items asignados',
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildAssignmentContent(BuildContext context) {
    return Row(
      children: [
        // Panel izquierdo: Items asignados
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(11)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green.shade700),
                      const SizedBox(width: 8),
                      Text(
                        'Items Asignados (${_assignedItems.length})',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _assignedItems.isEmpty
                      ? Center(
                          child: Text(
                            'Arrastra items aquí',
                            style: TextStyle(color: Colors.green.shade400),
                          ),
                        )
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.all(8),
                          itemCount: _assignedItems.length,
                          onReorder: _onReorderAssigned,
                          itemBuilder: (context, index) {
                            final item = _assignedItems[index];
                            return _AssignedItemTile(
                              key: ValueKey(item.id),
                              item: item,
                              onRemove: () => _removeFromTemplate(item),
                              onToggleVisibility: () => _toggleVisibility(item),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
        // Panel derecho: Items disponibles
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(11)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.add_circle_outline,
                          color: Colors.orange.shade700),
                      const SizedBox(width: 8),
                      Text(
                        'Items Disponibles (${_unassignedItems.length})',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _unassignedItems.isEmpty
                      ? Center(
                          child: Text(
                            'Todos los items están asignados',
                            style: TextStyle(color: Colors.orange.shade400),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(8),
                          itemCount: _unassignedItems.length,
                          itemBuilder: (context, index) {
                            final item = _unassignedItems[index];
                            return _UnassignedItemTile(
                              item: item,
                              onAdd: () => _addToTemplate(item),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _addToTemplate(MenuItemData item) async {
    if (widget.selectedTemplate == null) return;

    final success = await MenuService.assignItemToTemplate(
      widget.selectedTemplate!.id,
      item.id,
      displayOrder: _assignedItems.length,
    );

    if (success) {
      _loadAssignments();
      widget.onRefresh();
    }
  }

  Future<void> _removeFromTemplate(TemplateItemAssignment item) async {
    if (widget.selectedTemplate == null) return;

    final success = await MenuService.removeItemFromTemplate(
      widget.selectedTemplate!.id,
      item.menuItemId,
    );

    if (success) {
      _loadAssignments();
      widget.onRefresh();
    }
  }

  Future<void> _toggleVisibility(TemplateItemAssignment item) async {
    if (widget.selectedTemplate == null) return;

    final success = await MenuService.updateItemInTemplate(
      widget.selectedTemplate!.id,
      item.menuItemId,
      isVisible: !item.isVisible,
    );

    if (success) {
      _loadAssignments();
    }
  }

  void _onReorderAssigned(int oldIndex, int newIndex) async {
    if (widget.selectedTemplate == null) return;

    if (newIndex > oldIndex) newIndex--;

    final item = _assignedItems.removeAt(oldIndex);
    _assignedItems.insert(newIndex, item);
    setState(() {});

    // Actualizar orden en backend
    await MenuService.updateItemInTemplate(
      widget.selectedTemplate!.id,
      item.menuItemId,
      displayOrder: newIndex,
    );
  }
}

// ==================== WIDGETS AUXILIARES ====================

class _StatBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatBadge({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: TextStyle(fontSize: 12, color: color),
          ),
          Text(
            value,
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  final MenuTemplateData template;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onManageItems;
  final VoidCallback onAssignTenants;

  const _TemplateCard({
    required this.template,
    required this.onEdit,
    required this.onDelete,
    required this.onManageItems,
    required this.onAssignTenants,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: template.isDefault
              ? Colors.amber.shade100
              : Colors.purple.shade100,
          child: Icon(
            template.isDefault ? Icons.star : Icons.dashboard_customize,
            color: template.isDefault
                ? Colors.amber.shade800
                : Colors.purple.shade800,
          ),
        ),
        title: Row(
          children: [
            Text(template.name,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            if (template.isDefault)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Por Defecto',
                  style: TextStyle(fontSize: 11, color: Colors.green.shade800),
                ),
              ),
          ],
        ),
        subtitle: template.description != null
            ? Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(template.description!),
              )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Tooltip(
              message: 'Gestionar Items',
              child: IconButton(
                icon: const Icon(Icons.checklist, color: Colors.purple),
                onPressed: onManageItems,
              ),
            ),
            Tooltip(
              message: 'Asignar Empresas',
              child: IconButton(
                icon: const Icon(Icons.business, color: Colors.orange),
                onPressed: onAssignTenants,
              ),
            ),
            Tooltip(
              message: 'Editar',
              child: IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: onEdit,
              ),
            ),
            if (!template.isDefault)
              Tooltip(
                message: 'Eliminar',
                child: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: onDelete,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MenuItemCard extends StatelessWidget {
  final MenuItemData item;
  final List<MenuItemData> children;
  final List<MenuTemplateData> templates;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggle;
  final VoidCallback onAddChild;
  final VoidCallback onViewTemplates;

  const _MenuItemCard({
    required this.item,
    required this.children,
    required this.templates,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
    required this.onAddChild,
    required this.onViewTemplates,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor:
              item.isActive ? Colors.blue.shade100 : Colors.grey.shade200,
          child: Icon(
            _getIconData(item.icon),
            color: item.isActive ? Colors.blue.shade800 : Colors.grey,
          ),
        ),
        title: Row(
          children: [
            Text(
              item.label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: item.isActive ? null : Colors.grey,
                decoration: item.isActive ? null : TextDecoration.lineThrough,
              ),
            ),
            const SizedBox(width: 8),
            if (item.templateCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.purple.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${item.templateCount} plantillas',
                  style: TextStyle(fontSize: 10, color: Colors.purple.shade800),
                ),
              ),
          ],
        ),
        subtitle: Text(
          '${item.code} ${item.route != null ? "→ ${item.route}" : ""}',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Tooltip(
              message: 'Ver plantillas',
              child: IconButton(
                icon: Icon(Icons.dashboard_customize,
                    color: Colors.purple.shade400),
                onPressed: onViewTemplates,
              ),
            ),
            Tooltip(
              message: 'Agregar subitem',
              child: IconButton(
                icon: const Icon(Icons.add, color: Colors.teal),
                onPressed: onAddChild,
              ),
            ),
            Tooltip(
              message: item.isActive ? 'Desactivar' : 'Activar',
              child: IconButton(
                icon: Icon(
                  item.isActive ? Icons.toggle_on : Icons.toggle_off,
                  color: item.isActive ? Colors.green : Colors.grey,
                ),
                onPressed: onToggle,
              ),
            ),
            Tooltip(
              message: 'Editar',
              child: IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: onEdit,
              ),
            ),
            Tooltip(
              message: 'Eliminar',
              child: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: onDelete,
              ),
            ),
          ],
        ),
        children: children
            .map((child) => ListTile(
                  contentPadding: const EdgeInsets.only(left: 72, right: 16),
                  leading: Icon(
                    _getIconData(child.icon),
                    size: 20,
                    color: child.isActive ? Colors.teal : Colors.grey,
                  ),
                  title: Text(
                    child.label,
                    style: TextStyle(
                      color: child.isActive ? null : Colors.grey,
                    ),
                  ),
                  subtitle: Text(child.route ?? '',
                      style: const TextStyle(fontSize: 11)),
                ))
            .toList(),
      ),
    );
  }

  IconData _getIconData(String? iconName) {
    if (iconName == null || iconName.isEmpty) return Icons.circle;

    final iconMap = {
      'dashboard': Icons.dashboard,
      'settings': Icons.settings,
      'users': Icons.people,
      'person': Icons.person,
      'security': Icons.security,
      'business': Icons.business,
      'storage': Icons.storage,
      'folder': Icons.folder,
      'analytics': Icons.analytics,
      'visibility': Icons.visibility,
      'menu': Icons.menu,
      'home': Icons.home,
      'notifications': Icons.notifications,
      'help': Icons.help,
      'info': Icons.info,
      'list': Icons.list,
      'check': Icons.check,
      'add': Icons.add,
      'edit': Icons.edit,
      'delete': Icons.delete,
    };

    return iconMap[iconName.toLowerCase()] ?? Icons.circle;
  }
}

class _AssignedItemTile extends StatelessWidget {
  final TemplateItemAssignment item;
  final VoidCallback onRemove;
  final VoidCallback onToggleVisibility;

  const _AssignedItemTile({
    super.key,
    required this.item,
    required this.onRemove,
    required this.onToggleVisibility,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 4),
      color: item.isVisible ? null : Colors.grey.shade100,
      child: ListTile(
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.drag_handle, color: Colors.grey),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.green.shade200,
              child: Text(
                '${item.displayOrder + 1}',
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        title: Text(
          item.itemLabel,
          style: TextStyle(
            color: item.isVisible ? null : Colors.grey,
          ),
        ),
        subtitle:
            Text(item.itemRoute ?? '', style: const TextStyle(fontSize: 11)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                item.isVisible ? Icons.visibility : Icons.visibility_off,
                size: 20,
                color: item.isVisible ? Colors.green : Colors.grey,
              ),
              onPressed: onToggleVisibility,
            ),
            IconButton(
              icon:
                  const Icon(Icons.remove_circle, size: 20, color: Colors.red),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}

class _UnassignedItemTile extends StatelessWidget {
  final MenuItemData item;
  final VoidCallback onAdd;

  const _UnassignedItemTile({
    required this.item,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        leading: CircleAvatar(
          radius: 16,
          backgroundColor: Colors.orange.shade200,
          child: Icon(
            item.isActive ? Icons.circle : Icons.circle_outlined,
            size: 12,
            color: item.isActive ? Colors.green : Colors.grey,
          ),
        ),
        title: Text(item.label),
        subtitle: Text(item.route ?? '', style: const TextStyle(fontSize: 11)),
        trailing: IconButton(
          icon: const Icon(Icons.add_circle, color: Colors.green),
          onPressed: onAdd,
        ),
      ),
    );
  }
}

class _TenantAssignmentDialog extends StatefulWidget {
  final MenuTemplateData template;
  final List<TenantBasicData> allTenants;
  final Set<String> initialAssignedIds;
  final Future<bool> Function(Set<String>) onSave;

  const _TenantAssignmentDialog({
    required this.template,
    required this.allTenants,
    required this.initialAssignedIds,
    required this.onSave,
  });

  @override
  State<_TenantAssignmentDialog> createState() =>
      _TenantAssignmentDialogState();
}

class _TenantAssignmentDialogState extends State<_TenantAssignmentDialog> {
  late Set<String> _selectedIds;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedIds = Set.from(widget.initialAssignedIds);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Asignar empresas a "${widget.template.name}"'),
      content: SizedBox(
        width: 400,
        height: 400,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info, color: Colors.blue.shade700, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Las empresas seleccionadas usarán este menú',
                      style:
                          TextStyle(fontSize: 12, color: Colors.blue.shade700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: widget.allTenants.length,
                itemBuilder: (context, index) {
                  final tenant = widget.allTenants[index];
                  final isSelected = _selectedIds.contains(tenant.id);

                  return CheckboxListTile(
                    value: isSelected,
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _selectedIds.add(tenant.id);
                        } else {
                          _selectedIds.remove(tenant.id);
                        }
                      });
                    },
                    secondary: tenant.logoUrl != null
                        ? CircleAvatar(
                            backgroundImage: NetworkImage(tenant.logoUrl!),
                          )
                        : CircleAvatar(
                            child: Text(tenant.name[0].toUpperCase()),
                          ),
                    title: Text(tenant.name),
                    subtitle: Text(tenant.slug),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _isSaving
              ? null
              : () async {
                  setState(() => _isSaving = true);
                  final success = await widget.onSave(_selectedIds);
                  if (context.mounted) {
                    Navigator.pop(context, success);
                  }
                },
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text('Guardar (${_selectedIds.length})'),
        ),
      ],
    );
  }
}
