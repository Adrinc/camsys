import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';
import '../di/injection_container.dart';
import '../guards/auth_guard.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/configuration/presentation/pages/configuration_page.dart';
import '../../features/configuration/presentation/pages/admin_page.dart';
import '../../features/configuration/presentation/pages/roles_page.dart';
import '../../features/configuration/presentation/pages/role_permissions_page.dart';
import '../../features/tenants/presentation/pages/tenants_page.dart';
import '../../features/storage/presentation/pages/storage_providers_page.dart';
import '../../features/ai_models/presentation/pages/ai_models_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/tickets/presentation/pages/tickets_page.dart';
import '../../features/tickets/presentation/providers/tickets_provider.dart';
import '../../features/inventory/presentation/pages/inventory_page.dart';
import '../../features/inventory/presentation/pages/import_page.dart';
import '../../features/inventory/presentation/providers/inventory_provider.dart';
import '../../features/policies/presentation/pages/policies_page.dart';
import '../../features/policies/presentation/pages/sla_policies_page.dart';
import '../../layout/main_layout.dart';

/// Router principal de la aplicación
class AppRouter {
  static Future<String?> _redirect(
      BuildContext context, GoRouterState state) async {
    if (kDebugMode) {
      debugPrint(
          '🛣️ [ROUTER] Verificando redirección para: ${state.uri.path}');
    }

    try {
      final isAuthenticated = await AuthGuard.canActivate();

      if (kDebugMode) {
        debugPrint('🛣️ [ROUTER] Usuario autenticado: $isAuthenticated');
      }

      // Si no está autenticado y no está en login, redirigir a login
      if (!isAuthenticated && state.uri.path != '/login') {
        if (kDebugMode) {
          debugPrint('🛣️ [ROUTER] Redirigiendo a /login (no autenticado)');
        }
        return '/login';
      }

      // Si está autenticado y está en login, redirigir a dashboard
      if (isAuthenticated && state.uri.path == '/login') {
        if (kDebugMode) {
          debugPrint('🛣️ [ROUTER] Redirigiendo a /dashboard (ya autenticado)');
        }
        return '/dashboard';
      }

      if (kDebugMode) {
        debugPrint('🛣️ [ROUTER] Sin redirección necesaria');
      }

      return null;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ [ROUTER] Error al verificar autenticación: $e');
        debugPrint('❌ [ROUTER] Stack trace: $stackTrace');
      }
      // Si hay error al verificar autenticación, redirigir a login
      if (state.uri.path != '/login') {
        return '/login';
      }
      return null;
    }
  }

  static final GoRouter router = GoRouter(
    initialLocation: '/login',
    redirect: _redirect,
    debugLogDiagnostics: true,
    routes: [
      // ==================== RUTAS PÚBLICAS ====================
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),

      // ==================== RUTAS PROTEGIDAS ====================
      GoRoute(
        path: '/',
        redirect: (context, state) => '/dashboard',
      ),

      // Dashboard
      GoRoute(
        path: '/dashboard',
        name: 'dashboard',
        builder: (context, state) => const MainLayout(
          child: DashboardPage(),
        ),
      ),

      // ==================== MÓDULOS PRINCIPALES ====================

      // Tickets
      GoRoute(
        path: '/tickets',
        name: 'tickets',
        builder: (context, state) => MainLayout(
          child: ChangeNotifierProvider(
            create: (_) => TicketsProvider(getIt<Dio>()),
            child: const TicketsPage(),
          ),
        ),
      ),

      // Clientes
      GoRoute(
        path: '/clients',
        name: 'clients',
        builder: (context, state) => const MainLayout(
          child: Center(
            child: Text('Gestión de Clientes - En construcción'),
          ),
        ),
      ),

      // Inventario
      GoRoute(
        path: '/inventory',
        name: 'inventory',
        builder: (context, state) => MainLayout(
          child: ChangeNotifierProvider(
            create: (_) => InventoryProvider(getIt<Dio>()),
            child: const InventoryPage(),
          ),
        ),
      ),
      GoRoute(
        path: '/inventory/import',
        name: 'inventory-import',
        builder: (context, state) => MainLayout(
          child: ChangeNotifierProvider(
            create: (_) => InventoryProvider(getIt<Dio>()),
            child: const ImportPage(),
          ),
        ),
      ),

      // Pólizas
      GoRoute(
        path: '/policies',
        name: 'policies',
        builder: (context, state) => const MainLayout(
          child: PoliciesPage(),
        ),
      ),
      GoRoute(
        path: '/sla/policies',
        name: 'sla-policies',
        builder: (context, state) => const MainLayout(
          child: SlaPoliciesPage(),
        ),
      ),

      // ==================== FACTURACIÓN ====================

      GoRoute(
        path: '/billing/invoices',
        name: 'invoices',
        builder: (context, state) => const MainLayout(
          child: Center(
            child: Text('Facturas - En construcción'),
          ),
        ),
      ),
      GoRoute(
        path: '/billing/payments',
        name: 'payments',
        builder: (context, state) => const MainLayout(
          child: Center(
            child: Text('Pagos - En construcción'),
          ),
        ),
      ),

      // ==================== REPORTES ====================

      GoRoute(
        path: '/reports/tickets',
        name: 'tickets-report',
        builder: (context, state) => const MainLayout(
          child: Center(
            child: Text('Reporte de Tickets - En construcción'),
          ),
        ),
      ),
      GoRoute(
        path: '/reports/financial',
        name: 'financial-report',
        builder: (context, state) => const MainLayout(
          child: Center(
            child: Text('Reporte Financiero - En construcción'),
          ),
        ),
      ),

      // ==================== ADMINISTRACIÓN ====================

      // Usuarios
      GoRoute(
        path: '/admin/users',
        name: 'admin-users',
        builder: (context, state) => const MainLayout(
          child: Center(
            child: Text('Gestión de Usuarios - En construcción'),
          ),
        ),
      ),
      // Ruta alternativa para /users
      GoRoute(
        path: '/users',
        name: 'users',
        builder: (context, state) => const MainLayout(
          child: Center(
            child: Text('Gestión de Usuarios - En construcción'),
          ),
        ),
      ),

      // Roles
      GoRoute(
        path: '/admin/roles',
        name: 'admin-roles',
        builder: (context, state) => const MainLayout(
          child: RolesPage(),
        ),
      ),
      GoRoute(
        path: '/roles',
        name: 'roles',
        builder: (context, state) => const MainLayout(
          child: RolesPage(),
        ),
      ),
      GoRoute(
        path: '/roles/:roleId/permissions',
        name: 'role-permissions',
        builder: (context, state) {
          final roleId = state.pathParameters['roleId']!;
          return MainLayout(
            child: RolePermissionsPage(roleId: roleId),
          );
        },
      ),

      // Configuración del sistema
      GoRoute(
        path: '/admin/settings',
        name: 'admin-settings',
        builder: (context, state) => const MainLayout(
          child: ConfigurationPage(),
        ),
      ),
      GoRoute(
        path: '/configuration',
        name: 'configuration',
        builder: (context, state) => const MainLayout(
          child: ConfigurationPage(),
        ),
      ),

      // Administración Global (Super Admin)
      GoRoute(
        path: '/admin',
        name: 'admin',
        builder: (context, state) => const MainLayout(
          child: AdminPage(),
        ),
      ),

      // Tenants (empresas)
      GoRoute(
        path: '/admin/tenants',
        name: 'admin-tenants',
        builder: (context, state) => const MainLayout(
          child: TenantsPage(),
        ),
      ),
      GoRoute(
        path: '/tenants',
        name: 'tenants',
        builder: (context, state) => const MainLayout(
          child: TenantsPage(),
        ),
      ),

      // ==================== ALMACENAMIENTO ====================

      GoRoute(
        path: '/storage/providers',
        name: 'storage-providers',
        builder: (context, state) => const MainLayout(
          child: StorageProvidersPage(),
        ),
      ),

      // ==================== MODELOS DE IA ====================

      GoRoute(
        path: '/ai-models',
        name: 'ai-models',
        builder: (context, state) => const MainLayout(
          child: AIModelsPage(),
        ),
      ),

      // ==================== RUTA PARA SELECCIONAR COMPAÑÍA ====================

      GoRoute(
        path: '/select-company',
        name: 'select-company',
        builder: (context, state) => Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Selecciona una compañía'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => context.go('/dashboard'),
                  child: const Text('Continuar'),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Error 404: Página no encontrada',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Ruta: ${state.uri.path}',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/dashboard'),
              child: const Text('Ir al Dashboard'),
            ),
          ],
        ),
      ),
    ),
  );
}
