import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../providers/inventory_provider.dart';
import '../widgets/inventory_dashboard_cards.dart';
import '../widgets/nvr_list_widget.dart';
import '../widgets/camera_list_widget.dart';
import '../widgets/add_nvr_dialog.dart';
import '../widgets/add_camera_dialog.dart';

/// Página principal del módulo de inventario CCTV
class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    // Cargar datos iniciales
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAndLoadData();
    });
  }

  Future<void> _initializeAndLoadData() async {
    final provider = context.read<InventoryProvider>();
    
    // Verificar si el usuario es super admin
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      final role = authState.user.role?.toLowerCase() ?? '';
      final isSuperAdmin = role == 'super_admin' || 
                           role == 'superadmin' || 
                           role == 'super administrador';
      
      provider.setSuperAdmin(isSuperAdmin);
      
      if (isSuperAdmin) {
        await provider.loadTenants();
      }
    }
    
    await provider.refreshDashboard();
  }

  Future<void> _loadData() async {
    final provider = context.read<InventoryProvider>();
    await provider.refreshDashboard();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Consumer<InventoryProvider>(
          builder: (context, provider, _) {
            if (provider.isSuperAdmin && provider.selectedTenant != null) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Inventario CCTV'),
                  Text(
                    provider.selectedTenant!.name,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              );
            }
            return const Text('Inventario CCTV');
          },
        ),
        actions: [
          // Selector de tenant para super admin
          Consumer<InventoryProvider>(
            builder: (context, provider, _) {
              if (!provider.isSuperAdmin || provider.tenants.isEmpty) {
                return const SizedBox.shrink();
              }
              
              return PopupMenuButton<String?>(
                icon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.business),
                    if (provider.selectedTenantId != null)
                      Container(
                        margin: const EdgeInsets.only(left: 4),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.secondary,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '1',
                          style: TextStyle(
                            fontSize: 10,
                            color: Theme.of(context).colorScheme.onSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
                tooltip: 'Filtrar por empresa',
                onSelected: (tenantId) {
                  provider.selectTenant(tenantId);
                },
                itemBuilder: (context) => [
                  PopupMenuItem<String?>(
                    value: null,
                    child: Row(
                      children: [
                        Icon(
                          Icons.all_inclusive,
                          color: provider.selectedTenantId == null
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Todas las empresas',
                          style: TextStyle(
                            fontWeight: provider.selectedTenantId == null
                                ? FontWeight.bold
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  ...provider.tenants.map((tenant) => PopupMenuItem<String?>(
                    value: tenant.id,
                    child: Row(
                      children: [
                        Icon(
                          Icons.business,
                          color: provider.selectedTenantId == tenant.id
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            tenant.name,
                            style: TextStyle(
                              fontWeight: provider.selectedTenantId == tenant.id
                                  ? FontWeight.bold
                                  : null,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  )),
                ],
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Actualizar',
          ),
          IconButton(
            icon: const Icon(Icons.upload_file),
            onPressed: () => _showImportDialog(context),
            tooltip: 'Importar',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Dashboard'),
            Tab(icon: Icon(Icons.dns), text: 'Servidores NVR'),
            Tab(icon: Icon(Icons.videocam), text: 'Cámaras'),
          ],
        ),
      ),
      body: Consumer<InventoryProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.nvrServers.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null && provider.nvrServers.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    'Error al cargar inventario',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(provider.error ?? ''),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _loadData,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildDashboardTab(provider),
              _buildNvrTab(provider),
              _buildCamerasTab(provider),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDashboardTab(InventoryProvider provider) {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tarjetas de resumen
            InventoryDashboardCards(
              nvrStats: provider.nvrStats,
              cameraStats: provider.cameraStats,
              executiveSummary: provider.executiveSummary,
            ),
            const SizedBox(height: 24),
            
            // Sección NVRs recientes
            _buildSectionHeader(
              title: 'Servidores NVR',
              onViewAll: () => _tabController.animateTo(1),
              count: provider.nvrServers.length,
            ),
            const SizedBox(height: 8),
            if (provider.nvrServers.isEmpty)
              _buildEmptyState('No hay servidores NVR registrados')
            else
              ...provider.nvrServers.take(5).map(
                (nvr) => NvrListTile(
                  nvr: nvr,
                  onTap: () => _navigateToNvrDetail(nvr.id),
                ),
              ),
            
            const SizedBox(height: 24),
            
            // Sección Cámaras recientes
            _buildSectionHeader(
              title: 'Cámaras',
              onViewAll: () => _tabController.animateTo(2),
              count: provider.cameras.length,
            ),
            const SizedBox(height: 8),
            if (provider.cameras.isEmpty)
              _buildEmptyState('No hay cámaras registradas')
            else
              ...provider.cameras.take(5).map(
                (camera) => CameraListTile(
                  camera: camera,
                  onTap: () => _navigateToCameraDetail(camera.id),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNvrTab(InventoryProvider provider) {
    return NvrListWidget(
      nvrServers: provider.nvrServers,
      onNvrTap: (nvr) => _navigateToNvrDetail(nvr.id),
      onAddNvr: () => _showAddNvrDialog(context),
      isLoading: provider.isLoading,
    );
  }

  Widget _buildCamerasTab(InventoryProvider provider) {
    return CameraListWidget(
      cameras: provider.cameras,
      onCameraTap: (camera) => _navigateToCameraDetail(camera.id),
      onAddCamera: () => _showAddCameraDialog(context),
      onSearch: (query) async {
        final results = await provider.searchCameras(query);
        return results;
      },
      isLoading: provider.isLoading,
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required VoidCallback onViewAll,
    required int count,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                count.toString(),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        TextButton(
          onPressed: onViewAll,
          child: const Text('Ver todos'),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String message) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.inbox_outlined, size: 48, color: Colors.grey[400]),
              const SizedBox(height: 8),
              Text(
                message,
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToNvrDetail(String nvrId) {
    Navigator.pushNamed(context, '/inventory/nvr/$nvrId');
  }

  void _navigateToCameraDetail(String cameraId) {
    context.push('/inventory/camera/$cameraId');
  }

  void _showImportDialog(BuildContext context) {
    context.push('/inventory/import');
  }

  Future<void> _showAddNvrDialog(BuildContext context) async {
    final result = await showAddNvrDialog(context);
    if (result == true && mounted) {
      _loadData();
    }
  }

  Future<void> _showAddCameraDialog(BuildContext context) async {
    final result = await showAddCameraDialog(context);
    if (result == true && mounted) {
      _loadData();
    }
  }
}
