import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/token_manager.dart';
import '../../../../core/theme/app_color_scheme.dart';

/// Widget para la pestaña de administración de menú
class MenuAdminTab extends StatefulWidget {
  const MenuAdminTab({super.key});

  @override
  State<MenuAdminTab> createState() => _MenuAdminTabState();
}

class _MenuAdminTabState extends State<MenuAdminTab>
    with SingleTickerProviderStateMixin {
  final Dio _dio = Dio();
  List<MenuItemData> _menuItems = [];
  List<MenuTemplateData> _menuTemplates = [];
  bool _isLoading = false;
  String? _error;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late TabController _tabController;
  MenuTemplateData? _selectedTemplate;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadMenuItems();
    _loadMenuTemplates();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadMenuTemplates() async {
    try {
      final token = await TokenManager.getToken();
      final response = await _dio.get(
        '${AppConfig.baseUrl}/menu/templates',
        options: Options(
          headers: {
            if (token != null) 'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> items =
            data is List ? data : (data['templates'] ?? data['data'] ?? []);
        if (!mounted) return;
        setState(() {
          _menuTemplates =
              items.map((json) => MenuTemplateData.fromJson(json)).toList();
          // Seleccionar la plantilla por defecto
          if (_selectedTemplate == null && _menuTemplates.isNotEmpty) {
            _selectedTemplate = _menuTemplates.firstWhere((t) => t.isDefault,
                orElse: () => _menuTemplates.first);
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading templates: $e');
    }
  }

  Future<void> _loadMenuItems() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final token = await TokenManager.getToken();
      final response = await _dio.get(
        '${AppConfig.baseUrl}/menu/items',
        options: Options(
          headers: {
            if (token != null) 'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> items;

        if (data is List) {
          items = data;
        } else if (data is Map && data['items'] != null) {
          items = data['items'] as List;
        } else if (data is Map && data['data'] != null) {
          items = data['data'] as List;
        } else {
          items = [];
        }

        if (!mounted) return;
        setState(() {
          _menuItems =
              items.map((json) => MenuItemData.fromJson(json)).toList();
          _isLoading = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _error = 'Error al cargar menú: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // final isDark = Theme.of(context).brightness == Brightness.dark; // Unused if replaces match
    final primaryColor = Theme.of(context).primaryColor;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      color: colorScheme.backgroundPrimary,
      child: Column(
        children: [
          // TabBar para Items y Plantillas
          Container(
            color: colorScheme.surfaceElevated,
            child: TabBar(
              controller: _tabController,
              labelColor: primaryColor,
              unselectedLabelColor: colorScheme.textSecondary,
              indicatorColor: primaryColor,
              tabs: const [
                Tab(icon: Icon(Icons.menu), text: 'Items de Menú'),
                Tab(icon: Icon(Icons.dashboard_customize), text: 'Plantillas'),
              ],
            ),
          ),
          // Contenido de tabs
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildItemsTab(context, primaryColor),
                _buildTemplatesTab(context, primaryColor),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== TAB 1: ITEMS DE MENÚ ====================
  Widget _buildItemsTab(BuildContext context, Color primaryColor) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        // Barra de herramientas
        Container(
          padding: const EdgeInsets.all(16),
          color: colorScheme.surfaceElevated,
          child: Row(
            children: [
              // Selector de plantilla para filtrar
              if (_menuTemplates.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<MenuTemplateData?>(
                      value: _selectedTemplate,
                      hint: const Text('Todas las plantillas'),
                      items: [
                        const DropdownMenuItem<MenuTemplateData?>(
                          value: null,
                          child: Text('Todas las plantillas'),
                        ),
                        ..._menuTemplates
                            .map((t) => DropdownMenuItem<MenuTemplateData?>(
                                  value: t,
                                  child: Row(
                                    children: [
                                      Icon(
                                        t.isDefault
                                            ? Icons.star
                                            : Icons.dashboard,
                                        size: 16,
                                        color: t.isDefault
                                            ? Colors.amber
                                            : Colors.grey,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(t.name),
                                    ],
                                  ),
                                )),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedTemplate = value);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 16),
              ],
              // Búsqueda
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar items...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                  onChanged: (value) =>
                      setState(() => _searchQuery = value.toLowerCase()),
                ),
              ),
              const SizedBox(width: 16),
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Refrescar',
                onPressed: _loadMenuItems,
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Nuevo Item'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: () => _showItemDialog(context, null),
              ),
            ],
          ),
        ),
        // Contenido
        Expanded(child: _buildItemsContent(context)),
      ],
    );
  }

  Widget _buildItemsContent(BuildContext context) {
    if (_isLoading && _menuItems.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _menuItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(_error!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
                onPressed: _loadMenuItems, child: const Text('Reintentar')),
          ],
        ),
      );
    }

    // Filtrar items
    var filteredItems = _menuItems.where((item) {
      if (_searchQuery.isNotEmpty) {
        final matchesSearch = item.title.toLowerCase().contains(_searchQuery) ||
            (item.route?.toLowerCase().contains(_searchQuery) ?? false);
        if (!matchesSearch) return false;
      }
      if (_selectedTemplate != null) {
        return item.templateId == _selectedTemplate!.id;
      }
      return true;
    }).toList();

    // Separar en items principales e hijos
    final mainItems = filteredItems.where((i) => i.parentId == null).toList();
    final childItems = filteredItems.where((i) => i.parentId != null).toList();

    return Column(
      children: [
        // Estadísticas
        _buildItemStats(mainItems.length, childItems.length),
        const Divider(height: 1),
        // Lista de items
        Expanded(
          child: filteredItems.isEmpty
              ? _buildEmptyState(
                  context, 'No hay items de menú', Icons.menu_outlined)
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
                      templates: _menuTemplates,
                      onEdit: (i) => _showItemDialog(context, i),
                      onDelete: (i) => _confirmDeleteItem(context, i),
                      onAddSubItem: (parent) =>
                          _showItemDialog(context, null, parentId: parent.id),
                      onToggle: (i) => _toggleItem(i),
                      onAssignTemplate: (i, templateId) =>
                          _assignItemToTemplate(i, templateId),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildItemStats(int mainCount, int childCount) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _StatCard(
              title: 'Principales',
              value: mainCount.toString(),
              icon: Icons.menu,
              color: Colors.blue),
          const SizedBox(width: 16),
          _StatCard(
              title: 'Sub-items',
              value: childCount.toString(),
              icon: Icons.subdirectory_arrow_right,
              color: Colors.green),
          const SizedBox(width: 16),
          _StatCard(
              title: 'Total',
              value: _menuItems.length.toString(),
              icon: Icons.list,
              color: Colors.purple),
        ],
      ),
    );
  }

  // ==================== TAB 2: PLANTILLAS ====================
  Widget _buildTemplatesTab(BuildContext context, Color primaryColor) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        // Barra de herramientas
        Container(
          padding: const EdgeInsets.all(16),
          color: colorScheme.surfaceElevated,
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Gestión de Plantillas de Menú',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refrescar',
                  onPressed: _loadMenuTemplates),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Nueva Plantilla'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: () => _showTemplateDialog(context, null),
              ),
            ],
          ),
        ),
        // Lista de plantillas
        Expanded(
          child: _menuTemplates.isEmpty
              ? _buildEmptyState(context, 'No hay plantillas',
                  Icons.dashboard_customize_outlined)
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _menuTemplates.length,
                  itemBuilder: (context, index) {
                    final template = _menuTemplates[index];
                    final itemCount = _menuItems
                        .where((i) => i.templateId == template.id)
                        .length;
                    return _TemplateCard(
                      template: template,
                      itemCount: itemCount,
                      tenantCount: template.tenantCount,
                      onEdit: () => _showTemplateDialog(context, template),
                      onDelete: () => _confirmDeleteTemplate(context, template),
                      onManageItems: () =>
                          _showTemplateItemsDialog(context, template),
                      onAssignTenants: () =>
                          _showAssignTenantsDialog(context, template),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, String message, IconData icon) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: colorScheme.textDisabled),
          const SizedBox(height: 16),
          Text(message,
              style: TextStyle(fontSize: 16, color: colorScheme.textSecondary)),
        ],
      ),
    );
  }

  // ==================== DIÁLOGO DE ITEM ====================
  void _showItemDialog(BuildContext context, MenuItemData? item,
      {String? parentId}) {
    final isEditing = item != null;
    final titleController = TextEditingController(text: item?.title ?? '');
    final routeController = TextEditingController(text: item?.route ?? '');
    String selectedIcon = item?.icon ?? 'home';
    String? selectedParentId = item?.parentId ?? parentId;

    String? selectedTemplateId = item?.templateId ?? _selectedTemplate?.id;
    bool isActive = item?.isActive ?? true;

    final mainItems = _menuItems
        .where((i) => i.parentId == null && i.id != item?.id)
        .toList();

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final scaffoldMessenger = ScaffoldMessenger.of(context);
          return AlertDialog(
            title: Text(isEditing ? 'Editar Item' : 'Nuevo Item de Menú'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Título
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Título *',
                        hintText: 'Ej: Dashboard',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Ruta
                    TextField(
                      controller: routeController,
                      decoration: const InputDecoration(
                        labelText: 'Ruta',
                        hintText: 'Ej: /dashboard',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Selector de icono
                    const Text('Icono:',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    _IconPicker(
                      selectedIcon: selectedIcon,
                      onIconSelected: (icon) =>
                          setDialogState(() => selectedIcon = icon),
                    ),
                    const SizedBox(height: 16),
                    // Plantilla
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Plantilla',
                        border: OutlineInputBorder(),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String?>(
                          value: selectedTemplateId,
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem(
                                value: null, child: Text('Sin plantilla')),
                            ..._menuTemplates.map((t) => DropdownMenuItem(
                                  value: t.id,
                                  child: Row(
                                    children: [
                                      Icon(
                                          t.isDefault
                                              ? Icons.star
                                              : Icons.dashboard,
                                          size: 16),
                                      const SizedBox(width: 8),
                                      Text(t.name),
                                    ],
                                  ),
                                )),
                          ],
                          onChanged: (value) {
                            setDialogState(() => selectedTemplateId = value);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Item padre
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Item padre (opcional)',
                        border: OutlineInputBorder(),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String?>(
                          value: selectedParentId,
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem(
                                value: null,
                                child: Text('Ninguno (item principal)')),
                            ...mainItems.map((i) => DropdownMenuItem(
                                value: i.id, child: Text(i.title))),
                          ],
                          onChanged: (value) {
                            setDialogState(() => selectedParentId = value);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Activo
                    SwitchListTile(
                      title: const Text('Activo'),
                      value: isActive,
                      onChanged: (value) =>
                          setDialogState(() => isActive = value),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (titleController.text.trim().isEmpty) {
                    scaffoldMessenger.showSnackBar(const SnackBar(
                        content: Text('El título es requerido')));
                    return;
                  }

                  try {
                    final token = await TokenManager.getToken();
                    final data = {
                      'title': titleController.text.trim(),
                      'label': titleController.text.trim(),
                      'route': routeController.text.trim().isEmpty
                          ? null
                          : routeController.text.trim(),
                      'icon': selectedIcon,
                      'parent_id': selectedParentId,
                      'template_id': selectedTemplateId,
                      'is_active': isActive,
                    };

                    if (isEditing) {
                      await _dio.put(
                        '${AppConfig.baseUrl}/menu/items/${item.id}',
                        data: data,
                        options: Options(headers: {
                          if (token != null) 'Authorization': 'Bearer $token'
                        }),
                      );
                    } else {
                      data['order_index'] = _menuItems.length;
                      await _dio.post(
                        '${AppConfig.baseUrl}/menu/items',
                        data: data,
                        options: Options(headers: {
                          if (token != null) 'Authorization': 'Bearer $token'
                        }),
                      );
                    }

                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    _loadMenuItems();
                    if (mounted) {
                      scaffoldMessenger.showSnackBar(
                        SnackBar(
                          content: Text(isEditing
                              ? 'Item actualizado'
                              : 'Item creado exitosamente'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      scaffoldMessenger.showSnackBar(SnackBar(
                          content: Text('Error: $e'),
                          backgroundColor: Colors.red));
                    }
                  }
                },
                child: Text(isEditing ? 'Guardar' : 'Crear'),
              ),
            ],
          );
        },
      ),
    );
  }

  // ==================== DIÁLOGO DE PLANTILLA ====================
  void _showTemplateDialog(BuildContext context, MenuTemplateData? template) {
    final isEditing = template != null;
    final nameController = TextEditingController(text: template?.name ?? '');
    final descriptionController =
        TextEditingController(text: template?.description ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) {
        final scaffoldMessenger = ScaffoldMessenger.of(context);
        return AlertDialog(
          title: Text(isEditing ? 'Editar Plantilla' : 'Nueva Plantilla'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre *',
                    hintText: 'Ej: Menú Básico',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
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
                if (nameController.text.trim().isEmpty) {
                  scaffoldMessenger.showSnackBar(
                      const SnackBar(content: Text('El nombre es requerido')));
                  return;
                }

                try {
                  final token = await TokenManager.getToken();
                  final data = {
                    'name': nameController.text.trim(),
                    'description': descriptionController.text.trim().isEmpty
                        ? null
                        : descriptionController.text.trim(),
                  };

                  if (isEditing) {
                    await _dio.put(
                      '${AppConfig.baseUrl}/menu/templates/${template.id}',
                      data: data,
                      options: Options(headers: {
                        if (token != null) 'Authorization': 'Bearer $token'
                      }),
                    );
                  } else {
                    await _dio.post(
                      '${AppConfig.baseUrl}/menu/templates',
                      data: data,
                      options: Options(headers: {
                        if (token != null) 'Authorization': 'Bearer $token'
                      }),
                    );
                  }

                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                  _loadMenuTemplates();
                  if (mounted) {
                    scaffoldMessenger.showSnackBar(
                      SnackBar(
                        content: Text(isEditing
                            ? 'Plantilla actualizada'
                            : 'Plantilla creada'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    scaffoldMessenger.showSnackBar(SnackBar(
                        content: Text('Error: $e'),
                        backgroundColor: Colors.red));
                  }
                }
              },
              child: Text(isEditing ? 'Guardar' : 'Crear'),
            ),
          ],
        );
      },
    );
  }

  // ==================== DIÁLOGO DE ITEMS POR PLANTILLA ====================
  void _showTemplateItemsDialog(
      BuildContext context, MenuTemplateData template) {
    // Items asignados a esta plantilla
    final assignedIds = _menuItems
        .where((i) => i.templateId == template.id)
        .map((i) => i.id)
        .toSet();
    Set<String> selectedIds = Set.from(assignedIds);

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final scaffoldMessenger = ScaffoldMessenger.of(context);
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.dashboard_customize, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(child: Text('Items de: ${template.name}')),
              ],
            ),
            content: SizedBox(
              width: 500,
              height: 400,
              child: Column(
                children: [
                  // Contador
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text('${selectedIds.length} items seleccionados'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Lista de items
                  Expanded(
                    child: ListView(
                      children: _menuItems
                          .where((i) => i.parentId == null)
                          .map((item) {
                        final isSelected = selectedIds.contains(item.id);
                        return CheckboxListTile(
                          value: isSelected,
                          title: Row(
                            children: [
                              Icon(_getIconData(item.icon), size: 20),
                              const SizedBox(width: 8),
                              Text(item.title),
                            ],
                          ),
                          subtitle: Text(item.route ?? 'Sin ruta'),
                          onChanged: (value) {
                            setDialogState(() {
                              if (value == true) {
                                selectedIds.add(item.id);
                              } else {
                                selectedIds.remove(item.id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: const Text('Guardar Asignaciones'),
                onPressed: () async {
                  try {
                    final token = await TokenManager.getToken();
                    // Actualizar items
                    for (final item
                        in _menuItems.where((i) => i.parentId == null)) {
                      final shouldBeAssigned = selectedIds.contains(item.id);
                      final isCurrentlyAssigned =
                          item.templateId == template.id;

                      if (shouldBeAssigned && !isCurrentlyAssigned) {
                        // Asignar a esta plantilla
                        await _dio.put(
                          '${AppConfig.baseUrl}/menu/items/${item.id}',
                          data: {'template_id': template.id},
                          options: Options(headers: {
                            if (token != null) 'Authorization': 'Bearer $token'
                          }),
                        );
                      } else if (!shouldBeAssigned && isCurrentlyAssigned) {
                        // Quitar de esta plantilla
                        await _dio.put(
                          '${AppConfig.baseUrl}/menu/items/${item.id}',
                          data: {'template_id': null},
                          options: Options(headers: {
                            if (token != null) 'Authorization': 'Bearer $token'
                          }),
                        );
                      }
                    }

                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    _loadMenuItems();
                    if (mounted) {
                      scaffoldMessenger.showSnackBar(
                        const SnackBar(
                            content: Text('Asignaciones actualizadas'),
                            backgroundColor: Colors.green),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      scaffoldMessenger.showSnackBar(SnackBar(
                          content: Text('Error: $e'),
                          backgroundColor: Colors.red));
                    }
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }

  // ==================== ACCIONES ====================
  Future<void> _toggleItem(MenuItemData item) async {
    try {
      final token = await TokenManager.getToken();
      await _dio.patch(
        '${AppConfig.baseUrl}/menu/items/${item.id}/toggle',
        options: Options(
            headers: {if (token != null) 'Authorization': 'Bearer $token'}),
      );
      _loadMenuItems();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _assignItemToTemplate(
      MenuItemData item, String? templateId) async {
    try {
      final token = await TokenManager.getToken();
      await _dio.put(
        '${AppConfig.baseUrl}/menu/items/${item.id}',
        data: {'template_id': templateId},
        options: Options(
            headers: {if (token != null) 'Authorization': 'Bearer $token'}),
      );
      _loadMenuItems();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  void _confirmDeleteItem(BuildContext context, MenuItemData item) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text('¿Eliminar "${item.title}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                final token = await TokenManager.getToken();
                await _dio.delete(
                  '${AppConfig.baseUrl}/menu/items/${item.id}',
                  options: Options(headers: {
                    if (token != null) 'Authorization': 'Bearer $token'
                  }),
                );
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                _loadMenuItems();
                if (mounted) {
                  scaffoldMessenger.showSnackBar(const SnackBar(
                      content: Text('Item eliminado'),
                      backgroundColor: Colors.orange));
                }
              } catch (e) {
                if (mounted) {
                  scaffoldMessenger.showSnackBar(SnackBar(
                      content: Text('Error: $e'), backgroundColor: Colors.red));
                }
              }
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteTemplate(BuildContext context, MenuTemplateData template) {
    if (template.isDefault) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No se puede eliminar la plantilla por defecto'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text('¿Eliminar plantilla "${template.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                final token = await TokenManager.getToken();
                await _dio.delete(
                  '${AppConfig.baseUrl}/menu/templates/${template.id}',
                  options: Options(headers: {
                    if (token != null) 'Authorization': 'Bearer $token'
                  }),
                );
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                _loadMenuTemplates();
                if (mounted) {
                  scaffoldMessenger.showSnackBar(const SnackBar(
                      content: Text('Plantilla eliminada'),
                      backgroundColor: Colors.orange));
                }
              } catch (e) {
                if (mounted) {
                  scaffoldMessenger.showSnackBar(SnackBar(
                      content: Text('Error: $e'), backgroundColor: Colors.red));
                }
              }
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  // ==================== ASIGNAR TENANTS A PLANTILLA ====================
  void _showAssignTenantsDialog(
      BuildContext context, MenuTemplateData template) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    // Cargar todos los tenants y los asignados a esta plantilla
    List<TenantBasicData> allTenants = [];
    Set<String> assignedTenantIds = {};

    try {
      final token = await TokenManager.getToken();

      // Cargar todos los tenants
      final tenantsResponse = await _dio.get(
        '${AppConfig.baseUrl}/menu/tenants',
        options: Options(
            headers: {if (token != null) 'Authorization': 'Bearer $token'}),
      );
      if (tenantsResponse.statusCode == 200) {
        final data = tenantsResponse.data;
        List<dynamic> items = data is List ? data : (data['data'] ?? []);
        allTenants =
            items.map((json) => TenantBasicData.fromJson(json)).toList();
      }

      // Cargar tenants asignados a esta plantilla
      final assignedResponse = await _dio.get(
        '${AppConfig.baseUrl}/menu/templates/${template.id}/tenants',
        options: Options(
            headers: {if (token != null) 'Authorization': 'Bearer $token'}),
      );
      if (assignedResponse.statusCode == 200) {
        final data = assignedResponse.data;
        List<dynamic> items = data is List ? data : (data['data'] ?? []);
        assignedTenantIds = items.map((json) => json['id'] as String).toSet();
      }
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
            content: Text('Error cargando datos: $e'),
            backgroundColor: Colors.red),
      );
      return;
    }

    Set<String> selectedIds = Set.from(assignedTenantIds);

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.business, color: Colors.orange),
                const SizedBox(width: 8),
                Expanded(child: Text('Asignar Empresas a: ${template.name}')),
              ],
            ),
            content: SizedBox(
              width: 500,
              height: 400,
              child: Column(
                children: [
                  // Contador
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: Colors.orange),
                        const SizedBox(width: 8),
                        Text(
                            '${selectedIds.length} de ${allTenants.length} empresas seleccionadas'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Lista de tenants
                  Expanded(
                    child: allTenants.isEmpty
                        ? const Center(
                            child: Text('No hay empresas disponibles'))
                        : ListView.builder(
                            itemCount: allTenants.length,
                            itemBuilder: (context, index) {
                              final tenant = allTenants[index];
                              final isSelected =
                                  selectedIds.contains(tenant.id);
                              final hasLogo = tenant.logoUrl != null &&
                                  tenant.logoUrl!.isNotEmpty;
                              return CheckboxListTile(
                                value: isSelected,
                                title: Text(tenant.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                                subtitle: Text(tenant.slug),
                                secondary: hasLogo
                                    ? Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: isSelected
                                                ? Colors.orange
                                                : Colors.grey.shade300,
                                            width: 2,
                                          ),
                                        ),
                                        child: ClipOval(
                                          child: Image.network(
                                            tenant.logoUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                              return CircleAvatar(
                                                backgroundColor: isSelected
                                                    ? Colors.orange
                                                    : Colors.grey.shade300,
                                                child: Icon(Icons.business,
                                                    color: isSelected
                                                        ? Colors.white
                                                        : Colors.grey),
                                              );
                                            },
                                          ),
                                        ),
                                      )
                                    : CircleAvatar(
                                        backgroundColor: isSelected
                                            ? Colors.orange
                                            : Colors.grey.shade300,
                                        child: Icon(Icons.business,
                                            color: isSelected
                                                ? Colors.white
                                                : Colors.grey),
                                      ),
                                onChanged: (value) {
                                  setDialogState(() {
                                    if (value == true) {
                                      selectedIds.add(tenant.id);
                                    } else {
                                      selectedIds.remove(tenant.id);
                                    }
                                  });
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: const Text('Guardar Asignaciones'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                onPressed: () async {
                  try {
                    final token = await TokenManager.getToken();
                    await _dio.put(
                      '${AppConfig.baseUrl}/menu/templates/${template.id}/tenants',
                      data: {'tenant_ids': selectedIds.toList()},
                      options: Options(headers: {
                        if (token != null) 'Authorization': 'Bearer $token'
                      }),
                    );

                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    _loadMenuTemplates();
                    if (mounted) {
                      scaffoldMessenger.showSnackBar(
                        SnackBar(
                          content: Text(
                              '${selectedIds.length} empresas asignadas a "${template.name}"'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      scaffoldMessenger.showSnackBar(
                        SnackBar(
                            content: Text('Error: $e'),
                            backgroundColor: Colors.red),
                      );
                    }
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }

  IconData _getIconData(String? iconName) {
    const iconMap = {
      'home': Icons.home,
      'dashboard': Icons.dashboard,
      'settings': Icons.settings,
      'person': Icons.person,
      'people': Icons.people,
      'group': Icons.group,
      'business': Icons.business,
      'inventory': Icons.inventory,
      'receipt': Icons.receipt,
      'payment': Icons.payment,
      'attach_money': Icons.attach_money,
      'trending_up': Icons.trending_up,
      'bar_chart': Icons.bar_chart,
      'pie_chart': Icons.pie_chart,
      'analytics': Icons.analytics,
      'description': Icons.description,
      'folder': Icons.folder,
      'work': Icons.work,
      'build': Icons.build,
      'support': Icons.support,
      'help': Icons.help,
      'info': Icons.info,
      'notifications': Icons.notifications,
      'email': Icons.email,
      'calendar_today': Icons.calendar_today,
      'event': Icons.event,
      'schedule': Icons.schedule,
      'camera': Icons.camera,
      'videocam': Icons.videocam,
      'security': Icons.security,
      'shield': Icons.shield,
      'admin_panel_settings': Icons.admin_panel_settings,
      'menu': Icons.menu,
      'list': Icons.list,
      'view_list': Icons.view_list,
      'apps': Icons.apps,
      'grid_view': Icons.grid_view,
      'confirmation_number': Icons.confirmation_number,
      'local_offer': Icons.local_offer,
      'sell': Icons.sell,
    };
    return iconMap[iconName] ?? Icons.circle;
  }
}

// ==================== SELECTOR DE ICONOS ====================
class _IconPicker extends StatelessWidget {
  final String selectedIcon;
  final Function(String) onIconSelected;

  const _IconPicker({required this.selectedIcon, required this.onIconSelected});

  static const List<MapEntry<String, IconData>> icons = [
    MapEntry('home', Icons.home),
    MapEntry('dashboard', Icons.dashboard),
    MapEntry('settings', Icons.settings),
    MapEntry('person', Icons.person),
    MapEntry('people', Icons.people),
    MapEntry('group', Icons.group),
    MapEntry('business', Icons.business),
    MapEntry('inventory', Icons.inventory),
    MapEntry('receipt', Icons.receipt),
    MapEntry('payment', Icons.payment),
    MapEntry('attach_money', Icons.attach_money),
    MapEntry('trending_up', Icons.trending_up),
    MapEntry('bar_chart', Icons.bar_chart),
    MapEntry('pie_chart', Icons.pie_chart),
    MapEntry('analytics', Icons.analytics),
    MapEntry('description', Icons.description),
    MapEntry('folder', Icons.folder),
    MapEntry('work', Icons.work),
    MapEntry('build', Icons.build),
    MapEntry('support', Icons.support),
    MapEntry('help', Icons.help),
    MapEntry('info', Icons.info),
    MapEntry('notifications', Icons.notifications),
    MapEntry('email', Icons.email),
    MapEntry('calendar_today', Icons.calendar_today),
    MapEntry('event', Icons.event),
    MapEntry('schedule', Icons.schedule),
    MapEntry('camera', Icons.camera),
    MapEntry('videocam', Icons.videocam),
    MapEntry('security', Icons.security),
    MapEntry('shield', Icons.shield),
    MapEntry('admin_panel_settings', Icons.admin_panel_settings),
    MapEntry('menu', Icons.menu),
    MapEntry('list', Icons.list),
    MapEntry('view_list', Icons.view_list),
    MapEntry('apps', Icons.apps),
    MapEntry('grid_view', Icons.grid_view),
    MapEntry('confirmation_number', Icons.confirmation_number),
    MapEntry('local_offer', Icons.local_offer),
    MapEntry('sell', Icons.sell),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.borderDefault),
        borderRadius: BorderRadius.circular(8),
      ),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 10, mainAxisSpacing: 4, crossAxisSpacing: 4),
        itemCount: icons.length,
        itemBuilder: (context, index) {
          final entry = icons[index];
          final isSelected = entry.key == selectedIcon;
          return InkWell(
            onTap: () => onIconSelected(entry.key),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              decoration: BoxDecoration(
                color: isSelected
                    ? Theme.of(context).primaryColor
                    : Theme.of(context).colorScheme.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
                border: isSelected
                    ? Border.all(
                        color: Theme.of(context).primaryColor, width: 2)
                    : null,
              ),
              child: Icon(entry.value,
                  size: 20,
                  color: isSelected
                      ? Colors.white
                      : Theme.of(context).colorScheme.textSecondary),
            ),
          );
        },
      ),
    );
  }
}

// ==================== WIDGETS ====================
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard(
      {required this.title,
      required this.value,
      required this.icon,
      required this.color});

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
                  child: Icon(icon, color: color)),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(
                              fontWeight: FontWeight.bold, color: color)),
                  Text(title, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuItemCard extends StatelessWidget {
  final MenuItemData item;
  final List<MenuItemData> children;
  final List<MenuTemplateData> templates;
  final Function(MenuItemData) onEdit;
  final Function(MenuItemData) onDelete;
  final Function(MenuItemData) onToggle;
  final Function(MenuItemData) onAddSubItem;
  final Function(MenuItemData, String?) onAssignTemplate;

  const _MenuItemCard({
    required this.item,
    required this.children,
    required this.templates,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
    required this.onAddSubItem,
    required this.onAssignTemplate,
  });

  @override
  Widget build(BuildContext context) {
    final currentTemplate =
        templates.where((t) => t.id == item.templateId).firstOrNull;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              backgroundColor: item.isActive ? Colors.green : Colors.grey,
              child:
                  Icon(_getIconData(item.icon), color: Colors.white, size: 20),
            ),
          ],
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(item.title,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: item.isActive
                          ? null
                          : Theme.of(context).colorScheme.textDisabled)),
            ),
            if (currentTemplate != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.infoContainer,
                    borderRadius: BorderRadius.circular(4)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.dashboard, size: 12, color: Colors.blue),
                    const SizedBox(width: 4),
                    Text(currentTemplate.name,
                        style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.info)),
                  ],
                ),
              ),
            if (!item.isActive)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(4)),
                child: Text('Inactivo',
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.textDisabled)),
              ),
          ],
        ),
        subtitle: Text(item.route ?? 'Sin ruta'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Asignar plantilla
            PopupMenuButton<String?>(
              icon: const Icon(Icons.dashboard_customize, color: Colors.purple),
              tooltip: 'Asignar plantilla',
              onSelected: (tId) => onAssignTemplate(item, tId),
              itemBuilder: (context) => [
                const PopupMenuItem(value: null, child: Text('Sin plantilla')),
                ...templates.map(
                    (t) => PopupMenuItem(value: t.id, child: Text(t.name))),
              ],
            ),
            IconButton(
              icon: Icon(
                  item.isActive ? Icons.visibility : Icons.visibility_off,
                  color: item.isActive ? Colors.green : Colors.grey),
              tooltip: item.isActive ? 'Desactivar' : 'Activar',
              onPressed: () => onToggle(item),
            ),
            IconButton(
              icon: const Icon(Icons.add, size: 20),
              tooltip: 'Añadir sub-item',
              onPressed: () => onAddSubItem(item),
            ),
            IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                tooltip: 'Editar',
                onPressed: () => onEdit(item)),
            IconButton(
                icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                tooltip: 'Eliminar',
                onPressed: () => onDelete(item)),
          ],
        ),
        children: children
            .map((child) => Padding(
                  padding: const EdgeInsets.only(left: 32.0),
                  child: _MenuItemCard(
                    item: child,
                    children: const [], // Evitar anidamiento infinito en vista principal
                    templates: templates,
                    onEdit: onEdit,
                    onDelete: onDelete,
                    onToggle: onToggle,
                    onAddSubItem:
                        (_) {}, // No permitimos sub-sub-items por ahora para simplificar UI
                    onAssignTemplate: onAssignTemplate,
                  ),
                ))
            .toList(),
      ),
    );
  }

  IconData _getIconData(String? iconName) {
    const iconMap = {
      'home': Icons.home,
      'dashboard': Icons.dashboard,
      'settings': Icons.settings,
      'person': Icons.person,
      'people': Icons.people,
      'business': Icons.business,
      'inventory': Icons.inventory,
      'receipt': Icons.receipt,
      'payment': Icons.payment,
      'analytics': Icons.analytics,
      'security': Icons.security,
      'menu': Icons.menu,
    };
    return iconMap[iconName] ?? Icons.circle;
  }
}

class _TemplateCard extends StatelessWidget {
  final MenuTemplateData template;
  final int itemCount;
  final int tenantCount;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onManageItems;
  final VoidCallback onAssignTenants;

  const _TemplateCard({
    required this.template,
    required this.itemCount,
    this.tenantCount = 0,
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
              ? Colors.green
              : Theme.of(context).primaryColor,
          child: Icon(
              template.isDefault ? Icons.check : Icons.dashboard_customize,
              color: Colors.white),
        ),
        title: Row(
          children: [
            Expanded(
                child: Text(template.name,
                    style: const TextStyle(fontWeight: FontWeight.bold))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.infoContainer,
                  borderRadius: BorderRadius.circular(12)),
              child: Text('$itemCount items',
                  style: TextStyle(
                      fontSize: 12, color: Theme.of(context).colorScheme.info)),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.warningContainer,
                  borderRadius: BorderRadius.circular(12)),
              child: Text('$tenantCount empresas',
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.warning)),
            ),
            if (template.isDefault)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.successContainer,
                    borderRadius: BorderRadius.circular(4)),
                child: Text('Por Defecto',
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.success)),
              ),
          ],
        ),
        subtitle: template.description != null
            ? Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(template.description!))
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
                icon: const Icon(Icons.checklist, color: Colors.purple),
                tooltip: 'Gestionar Items',
                onPressed: onManageItems),
            IconButton(
                icon: const Icon(Icons.business, color: Colors.orange),
                tooltip: 'Asignar Empresas',
                onPressed: onAssignTenants),
            IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                tooltip: 'Editar',
                onPressed: onEdit),
            if (!template.isDefault)
              IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  tooltip: 'Eliminar',
                  onPressed: onDelete),
          ],
        ),
      ),
    );
  }
}

// ==================== MODELOS ====================
class MenuItemData {
  final String id;
  final String? tenantId;
  final String? parentId;
  final String? templateId;
  final String title;
  final String? route;
  final String? icon;
  final int orderIndex;
  final bool isActive;
  final String? requiredPermission;

  MenuItemData({
    required this.id,
    this.tenantId,
    this.parentId,
    this.templateId,
    required this.title,
    this.route,
    this.icon,
    required this.orderIndex,
    required this.isActive,
    this.requiredPermission,
  });

  factory MenuItemData.fromJson(Map<String, dynamic> json) {
    return MenuItemData(
      id: json['id'] as String,
      tenantId: json['tenant_id'] as String?,
      parentId: json['parent_id'] as String?,
      templateId: json['template_id'] as String?,
      title:
          json['title'] as String? ?? json['label'] as String? ?? 'Sin título',
      route: json['route'] as String?,
      icon: json['icon'] as String?,
      orderIndex:
          json['order_index'] as int? ?? json['display_order'] as int? ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      requiredPermission: json['required_permission'] as String?,
    );
  }
}

class MenuTemplateData {
  final String id;
  final String name;
  final String? description;
  final bool isDefault;
  final String? createdAt;
  final int tenantCount;

  MenuTemplateData({
    required this.id,
    required this.name,
    this.description,
    this.isDefault = false,
    this.createdAt,
    this.tenantCount = 0,
  });

  factory MenuTemplateData.fromJson(Map<String, dynamic> json) {
    return MenuTemplateData(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Sin nombre',
      description: json['description'] as String?,
      isDefault: json['is_default'] as bool? ?? false,
      createdAt: json['created_at'] as String?,
      tenantCount: json['tenant_count'] as int? ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MenuTemplateData && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Modelo básico de Tenant para asignación
class TenantBasicData {
  final String id;
  final String name;
  final String slug;
  final String? logoUrl;

  TenantBasicData({
    required this.id,
    required this.name,
    required this.slug,
    this.logoUrl,
  });

  factory TenantBasicData.fromJson(Map<String, dynamic> json) {
    return TenantBasicData(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Sin nombre',
      slug: json['slug'] as String? ?? '',
      logoUrl: json['logo_url'] as String?,
    );
  }
}
