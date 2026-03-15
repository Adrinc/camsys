import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'core/di/injection_container.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'core/locale/locale_provider.dart';
import 'core/providers/menu_provider.dart';
import 'core/providers/tenant_provider.dart';
import 'core/services/auth_session_service.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/configuration/data/datasources/configuration_remote_datasource.dart';
import 'features/configuration/presentation/providers/configuration_provider.dart';
import 'features/tenants/data/datasources/tenant_remote_datasource.dart';
import 'features/tenants/presentation/providers/tenant_provider.dart'
    as tenants_provider;
import 'features/storage/data/datasources/storage_remote_datasource.dart';
import 'features/storage/presentation/providers/storage_provider.dart'
    as storage_provider;
import 'features/ai_models/data/datasources/ai_model_remote_datasource.dart';
import 'features/ai_models/presentation/providers/ai_model_provider.dart'
    as ai_provider;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Configurar inyección de dependencias
  await setupDependencies();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  StreamSubscription<void>? _sessionExpiredSubscription;

  @override
  void initState() {
    super.initState();
    // Escuchar eventos de sesión expirada
    _sessionExpiredSubscription =
        AuthSessionService().onSessionExpired.listen((_) {
      // Redirigir al login cuando la sesión expire
      AppRouter.router.go('/login');
    });
  }

  @override
  void dispose() {
    _sessionExpiredSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        BlocProvider(
          create: (_) => getIt<AuthBloc>()..add(const CheckAuthStatus()),
        ),
        ChangeNotifierProvider(
          create: (_) => TenantProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => MenuProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => LocaleProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => ConfigurationProvider(
            getIt<ConfigurationRemoteDataSource>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => tenants_provider.TenantsManagementProvider(
            getIt<TenantRemoteDataSource>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => storage_provider.StorageManagementProvider(
            getIt<StorageRemoteDataSource>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ai_provider.AIModelManagementProvider(
            getIt<AIModelRemoteDataSource>(),
          ),
        ),
      ],
      child: Consumer2<ThemeProvider, LocaleProvider>(
        builder: (context, themeProvider, localeProvider, _) {
          // Obtener los colores del tema desde el ThemeProvider
          final primaryColor = themeProvider.primaryColor;
          final secondaryColor = themeProvider.secondaryColor;
          final accentColor = themeProvider.accentColor;
          final errorColor = themeProvider.errorColor;
          final fontFamily = themeProvider.fontFamily;

          return MaterialApp.router(
            title: 'SymTickets CCTV',
            debugShowCheckedModeBanner: false,
            locale: localeProvider.locale,
            supportedLocales: const [
              Locale('es'), // Español
              Locale('en'), // Inglés
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.lightTheme(
              primaryColor: primaryColor,
              secondaryColor: secondaryColor,
              accentColor: accentColor,
              errorColor: errorColor,
              iconSize: themeProvider.iconSize,
              iconOpacity: themeProvider.iconOpacity,
              fontFamily: fontFamily,
            ),
            darkTheme: AppTheme.darkTheme(
              primaryColor: primaryColor,
              secondaryColor: secondaryColor,
              accentColor: accentColor,
              errorColor: errorColor,
              iconSize: themeProvider.iconSize,
              iconOpacity: themeProvider.iconOpacity,
              fontFamily: fontFamily,
            ),
            themeMode: themeProvider.themeMode,
            routerConfig: AppRouter.router,
          );
        },
      ),
    );
  }
}
