import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/providers/menu_provider.dart';
import '../core/providers/tenant_provider.dart';
import '../core/theme/theme_provider.dart';
import '../core/models/menu_module.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/auth/presentation/bloc/auth_event.dart';
import '../features/auth/presentation/bloc/auth_state.dart';

/// Layout principal con sidebar y header (multi-tenant)
class MainLayout extends StatelessWidget {
  final Widget child;

  const MainLayout({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) {
      debugPrint('🏗️ [MAIN_LAYOUT] build() ejecutado');
    }
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        // Limpiar TenantProvider cuando el usuario hace logout
        if (state is AuthUnauthenticated) {
          final tenantProvider =
              Provider.of<TenantProvider>(context, listen: false);
          tenantProvider.clearCurrentCompany();
          if (kDebugMode) {
            debugPrint(
                '🚪 [MAIN_LAYOUT] Logout detectado - TenantProvider limpiado');
          }
        }
        // Inicializar TenantProvider y tema cuando el usuario se autentica
        if (state is AuthAuthenticated) {
          final tenantProvider =
              Provider.of<TenantProvider>(context, listen: false);
          final themeProvider =
              Provider.of<ThemeProvider>(context, listen: false);

          if (state.user.companies != null &&
              state.user.companies!.isNotEmpty) {
            final companies = state.user.companies!;

            // Usar el nuevo método de sincronización que garantiza que currentCompany
            // tenga los datos correctos inmediatamente (incluyendo logoUrl)
            tenantProvider.syncFromUser(
              companies: companies,
              currentCompanyId: state.user.companyId,
            );

            // Sincronizar tema completo con el tenant
            final currentCompany = tenantProvider.currentCompany;
            if (currentCompany != null) {
              themeProvider.syncWithCompany(currentCompany);
              if (kDebugMode) {
                debugPrint(
                    '🎨 [TENANT] Tema sincronizado con empresa: ${currentCompany.name}');
                debugPrint(
                    '🎨 [TENANT] Color primario: ${currentCompany.primaryColor}');
                debugPrint(
                    '🎨 [TENANT] Modo tema: ${currentCompany.themeMode.toValue()}');
                debugPrint(
                    '🎨 [TENANT] Logo URL: ${currentCompany.logoUrl ?? "Sin logo"}');
              }
            }
          }

          // Recargar menú con la compañía actual
          final menuProvider =
              Provider.of<MenuProvider>(context, listen: false);
          menuProvider.refreshMenu();
        }
      },
      builder: (context, state) {
        // Mostrar loading mientras se verifica autenticación
        if (state is AuthLoading || state is AuthInitial) {
          if (kDebugMode) {
            debugPrint(
                '🏗️ [MAIN_LAYOUT] Estado: ${state.runtimeType} - mostrando loading...');
          }
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: Theme.of(context).primaryColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Cargando...',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          );
        }

        // Si no está autenticado, mostrar loading (el router redirigirá)
        if (state is! AuthAuthenticated) {
          if (kDebugMode) {
            debugPrint(
                '🏗️ [MAIN_LAYOUT] Estado: ${state.runtimeType} - no autenticado, esperando redirección...');
          }
          // Redirigir al login programáticamente
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              context.go('/login');
            }
          });
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: Theme.of(context).primaryColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Redirigiendo...',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          );
        }

        if (kDebugMode) {
          debugPrint(
              '🏗️ [MAIN_LAYOUT] Estado: AuthAuthenticated - renderizando layout completo');
        }

        return Scaffold(
          body: Row(
            children: [
              // Sidebar
              _Sidebar(),
              // Contenido principal
              Expanded(
                child: Column(
                  children: [
                    // Header
                    _Header(),
                    // Contenido
                    Expanded(
                      child: child,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Sidebar lateral con menú dinámico
class _Sidebar extends StatefulWidget {
  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar> {
  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      debugPrint('🏗️ [SIDEBAR] initState() ejecutado');
    }
    // Cargar el menú cuando se inicializa el sidebar
    // El backend usa el tenant_id del JWT token automáticamente
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (kDebugMode) {
        debugPrint('🏗️ [SIDEBAR] postFrameCallback - llamando refreshMenu()');
      }
      final menuProvider = Provider.of<MenuProvider>(context, listen: false);
      menuProvider.refreshMenu();

      // Sincronizar TenantProvider desde el estado actual del AuthBloc
      // SIEMPRE sincronizar para asegurar que los datos del tenant sean del usuario ACTUAL
      // (no del usuario anterior guardado en SharedPreferences)
      final tenantProvider =
          Provider.of<TenantProvider>(context, listen: false);
      final authState = context.read<AuthBloc>().state;

      if (authState is AuthAuthenticated &&
          authState.user.companies != null &&
          authState.user.companies!.isNotEmpty) {
        if (kDebugMode) {
          debugPrint(
              '🔄 [SIDEBAR] postFrameCallback - Sincronizando TenantProvider desde AuthBloc');
          debugPrint('🔄 [SIDEBAR] Usuario actual: ${authState.user.email}');
          debugPrint(
              '🔄 [SIDEBAR] CompanyId del usuario: ${authState.user.companyId}');
          for (var c in authState.user.companies!) {
            debugPrint('🔄 [SIDEBAR]   - ${c.name}: logoUrl=${c.logoUrl}');
          }
        }
        tenantProvider.syncFromUser(
          companies: authState.user.companies!,
          currentCompanyId: authState.user.companyId,
        );

        // También sincronizar el tema con la compañía actual
        final themeProvider =
            Provider.of<ThemeProvider>(context, listen: false);
        final currentCompany = tenantProvider.currentCompany;
        if (currentCompany != null) {
          themeProvider.syncWithCompany(currentCompany);
          if (kDebugMode) {
            debugPrint(
                '🎨 [SIDEBAR] Tema sincronizado con: ${currentCompany.name}');
            debugPrint(
                '🎨 [SIDEBAR] Color primario: ${currentCompany.primaryColor}');
          }
        }
      }

      if (kDebugMode) {
        debugPrint(
            '🏗️ [SIDEBAR] postFrameCallback - TenantProvider currentCompany: ${tenantProvider.currentCompany?.name}');
        debugPrint(
            '🏗️ [SIDEBAR] postFrameCallback - TenantProvider logoUrl: ${tenantProvider.currentCompany?.logoUrl}');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) {
      debugPrint('🏗️ [SIDEBAR] Build() ejecutado');
    }

    // Escuchar cambios del AuthBloc para sincronizar TenantProvider
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          // Sincronizar TenantProvider directamente desde el Sidebar
          final tenantProvider =
              Provider.of<TenantProvider>(context, listen: false);

          if (state.user.companies != null &&
              state.user.companies!.isNotEmpty) {
            if (kDebugMode) {
              debugPrint(
                  '🔄 [SIDEBAR] AuthAuthenticated - sincronizando TenantProvider');
              debugPrint(
                  '🔄 [SIDEBAR] Companies: ${state.user.companies!.length}');
              for (var c in state.user.companies!) {
                debugPrint('🔄 [SIDEBAR]   - ${c.name}: logoUrl=${c.logoUrl}');
              }
            }

            // Sincronizar TenantProvider con las empresas del usuario
            tenantProvider.syncFromUser(
              companies: state.user.companies!,
              currentCompanyId: state.user.companyId,
            );

            // También sincronizar el tema
            final themeProvider =
                Provider.of<ThemeProvider>(context, listen: false);
            final currentCompany = tenantProvider.currentCompany;
            if (currentCompany != null) {
              themeProvider.syncWithCompany(currentCompany);
              if (kDebugMode) {
                debugPrint(
                    '🎨 [SIDEBAR] BlocListener - Tema sincronizado con: ${currentCompany.name}');
              }
            }
          }

          // Forzar rebuild del sidebar
          if (mounted) {
            setState(() {});
          }
        }
      },
      child: Container(
        width: 250,
        color: Theme.of(context).colorScheme.surface,
        child: Column(
          children: [
            // Logo de la empresa o título por defecto
            Consumer<TenantProvider>(
              builder: (context, tenantProvider, child) {
                final company = tenantProvider.currentCompany;
                final logoUrl = company?.logoUrl;
                final hasLogo = logoUrl != null && logoUrl.isNotEmpty;
                final companyName = company?.name ?? 'SymTickets';
                final primaryColor = Theme.of(context).primaryColor;

                if (kDebugMode) {
                  debugPrint(
                      '🖼️ [SIDEBAR] Logo - Empresa: $companyName, Logo URL: ${logoUrl ?? "null"}, Has Logo: $hasLogo');
                }

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.05),
                  ),
                  child: hasLogo
                      ? Column(
                          children: [
                            // Logo de la empresa
                            Container(
                              height: 70,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              constraints: const BoxConstraints(maxWidth: 200),
                              child: Image.network(
                                AppConfig.getProxiedImageUrl(logoUrl),
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) {
                                  if (kDebugMode) {
                                    debugPrint(
                                        '❌ [SIDEBAR] Error al cargar logo: $logoUrl');
                                  }
                                  return Icon(
                                    Icons.business,
                                    size: 40,
                                    color: primaryColor,
                                  );
                                },
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: primaryColor,
                                        value: loadingProgress
                                                    .expectedTotalBytes !=
                                                null
                                            ? loadingProgress
                                                    .cumulativeBytesLoaded /
                                                loadingProgress
                                                    .expectedTotalBytes!
                                            : null,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              companyName,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        )
                      : _buildDefaultLogo(context, companyName, primaryColor),
                );
              },
            ),
            const Divider(),
            // Menú de navegación dinámico
            Expanded(
              child: Builder(
                builder: (context) {
                  // Usar context.watch para escuchar cambios
                  final menuProvider = context.watch<MenuProvider>();

                  if (kDebugMode) {
                    debugPrint(
                        '🎨 [SIDEBAR] watch rebuild - isLoading: ${menuProvider.isLoading}, error: ${menuProvider.error}, allModules: ${menuProvider.allModules.length}');
                  }

                  if (menuProvider.isLoading) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (menuProvider.error != null) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 48,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Error al cargar menú: ${menuProvider.error}',
                            style: const TextStyle(color: Colors.red),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => menuProvider.refreshMenu(),
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    );
                  }

                  final mainModules = menuProvider.mainModules;

                  if (kDebugMode) {
                    debugPrint(
                        '🎨 [SIDEBAR] mainModules.length: ${mainModules.length}');
                  }

                  if (mainModules.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.menu_open,
                              size: 48, color: Colors.grey),
                          const SizedBox(height: 8),
                          const Text('No hay módulos disponibles'),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => menuProvider.refreshMenu(),
                            child: const Text('Recargar menú'),
                          ),
                        ],
                      ),
                    );
                  }

                  if (kDebugMode) {
                    debugPrint(
                        '🎨 [SIDEBAR] Renderizando ${mainModules.length} módulos:');
                    for (var module in mainModules) {
                      debugPrint(
                          '  - ${module.label} (${module.route}) - children: ${module.children?.length ?? 0}');
                    }
                  }

                  return ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: mainModules.length,
                    itemBuilder: (context, index) {
                      final module = mainModules[index];
                      return _MenuModuleItem(module: module);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Widget por defecto cuando no hay logo de empresa
  Widget _buildDefaultLogo(
      BuildContext context, String companyName, Color primaryColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.videocam,
            color: primaryColor,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            companyName,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Item del menú dinámico
class _MenuModuleItem extends StatefulWidget {
  final MenuModule module;

  const _MenuModuleItem({required this.module});

  @override
  State<_MenuModuleItem> createState() => _MenuModuleItemState();
}

class _MenuModuleItemState extends State<_MenuModuleItem> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final currentRoute = GoRouterState.of(context).uri.path;
    final hasChildren =
        widget.module.children != null && widget.module.children!.isNotEmpty;
    final isActive = currentRoute == widget.module.route ||
        currentRoute.startsWith(widget.module.route);

    return Column(
      children: [
        ListTile(
          onTap: () {
            if (hasChildren) {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            } else {
              context.go(widget.module.route);
            }
          },
          leading: Icon(
            widget.module.icon,
            color: isActive
                ? Theme.of(context).primaryColor
                : Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.7),
          ),
          title: Text(
            widget.module.label,
            style: TextStyle(
              color: isActive
                  ? Theme.of(context).primaryColor
                  : Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.9),
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          trailing: hasChildren
              ? Icon(
                  _isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: isActive
                      ? Theme.of(context).primaryColor
                      : Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                )
              : null,
        ),
        if (hasChildren && _isExpanded)
          ...widget.module.children!.map((child) {
            final childIsActive = currentRoute == child.route ||
                currentRoute.startsWith(child.route);
            return Padding(
              padding: const EdgeInsets.only(left: 16.0),
              child: ListTile(
                onTap: () {
                  context.go(child.route);
                },
                leading: Icon(
                  child.icon,
                  size: 20,
                  color: childIsActive
                      ? Theme.of(context).primaryColor
                      : Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                ),
                title: Text(
                  child.label,
                  style: TextStyle(
                    fontSize: 14,
                    color: childIsActive
                        ? Theme.of(context).primaryColor
                        : Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.9),
                    fontWeight:
                        childIsActive ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// Header superior con selector de compañía
class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthUnauthenticated) {
          context.go('/login');
        }
      },
      builder: (context, state) {
        String userName = 'Usuario';
        String userEmail = '';
        String? userImageUrl;

        if (state is AuthAuthenticated) {
          userName = state.user.firstName.isNotEmpty
              ? '${state.user.firstName} ${state.user.lastName}'.trim()
              : state.user.email.split('@')[0];
          userEmail = state.user.email;
          userImageUrl = state.user.avatarUrl;
        }

        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Buscador
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Buscar...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Theme.of(context)
                        .colorScheme
                        .surface
                        .withValues(alpha: 0.5),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Notificaciones
              IconButton(
                icon: Icon(
                  Icons.notifications_outlined,
                  color: Theme.of(context).primaryColor,
                ),
                onPressed: () {
                  // Nota: Panel de notificaciones pendiente de implementar
                  // Mostrar diálogo o drawer con lista de notificaciones del usuario
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Panel de notificaciones - En desarrollo'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
              // Perfil con menú desplegable
              PopupMenuButton<String>(
                offset: const Offset(0, 50),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Theme.of(context).primaryColor,
                    backgroundImage:
                        userImageUrl != null && userImageUrl.isNotEmpty
                            ? NetworkImage(
                                AppConfig.getProxiedImageUrl(userImageUrl))
                            : null,
                    child: userImageUrl == null || userImageUrl.isEmpty
                        ? Text(
                            userName.isNotEmpty
                                ? userName[0].toUpperCase()
                                : 'U',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                ),
                itemBuilder: (BuildContext context) => [
                  PopupMenuItem<String>(
                    enabled: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        if (userEmail.isNotEmpty)
                          Text(
                            userEmail,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem<String>(
                    value: 'logout',
                    child: Row(
                      children: [
                        Icon(Icons.logout, color: Colors.red.shade700),
                        const SizedBox(width: 12),
                        const Text('Cerrar Sesión'),
                      ],
                    ),
                  ),
                ],
                onSelected: (String value) {
                  if (value == 'logout') {
                    _handleLogout(context);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _handleLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cerrar Sesión'),
          content: const Text('¿Está seguro de que desea cerrar sesión?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.read<AuthBloc>().add(const LogoutRequested());
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Cerrar Sesión'),
            ),
          ],
        );
      },
    );
  }
}
