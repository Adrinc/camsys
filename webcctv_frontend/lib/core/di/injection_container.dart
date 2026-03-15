import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:dio/dio.dart';

// Core
import '../config/dio_config.dart';
import '../network/api_client.dart';

// Features - Auth
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/domain/usecases/logout_usecase.dart';
import '../../features/auth/domain/usecases/get_current_user_usecase.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';

// Features - Configuration
import '../../features/configuration/data/datasources/configuration_remote_datasource.dart';
import '../../features/configuration/data/datasources/user_remote_datasource.dart';
import '../../features/configuration/services/user_service.dart';
import '../../features/configuration/services/system_settings_service.dart';
import '../../features/configuration/services/role_service.dart';

// Features - Tenants
import '../../features/tenants/data/datasources/tenant_remote_datasource.dart';

// Features - Storage
import '../../features/storage/data/datasources/storage_remote_datasource.dart';

// Features - AI Models
import '../../features/ai_models/data/datasources/ai_model_remote_datasource.dart';

final getIt = GetIt.instance;

/// Configurar inyección de dependencias
Future<void> setupDependencies() async {
  // External
  final sharedPreferences = await SharedPreferences.getInstance();
  getIt.registerLazySingleton(() => sharedPreferences);

  const secureStorage = FlutterSecureStorage();
  getIt.registerLazySingleton(() => secureStorage);

  // Core - Network
  final dio = DioConfig.createDio();
  getIt.registerLazySingleton<Dio>(() => dio);

  // ApiClient (usa ApiClient singleton)
  getIt.registerLazySingleton<ApiClient>(() => ApiClient.instance);

  // TenantProvider (se registrará como ChangeNotifierProvider en main.dart)
  // No se registra aquí porque Provider lo maneja

  // Features - Auth
  // Data sources
  getIt.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(apiClient: getIt()),
  );

  getIt.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(
      secureStorage: getIt(),
      sharedPreferences: getIt(),
    ),
  );

  // Repository
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: getIt(),
      localDataSource: getIt(),
    ),
  );

  // Use cases
  getIt.registerLazySingleton(() => LoginUseCase(getIt()));
  getIt.registerLazySingleton(() => LogoutUseCase(getIt()));
  getIt.registerLazySingleton(() => GetCurrentUserUseCase(getIt()));

  // Bloc
  getIt.registerFactory(
    () => AuthBloc(
      loginUseCase: getIt(),
      logoutUseCase: getIt(),
      getCurrentUserUseCase: getIt(),
    ),
  );

  // Features - Configuration
  getIt.registerLazySingleton<ConfigurationRemoteDataSource>(
    () => ConfigurationRemoteDataSource(getIt()),
  );

  // User management
  getIt.registerLazySingleton<UserRemoteDataSource>(
    () => UserRemoteDataSourceImpl(apiClient: getIt()),
  );

  getIt.registerLazySingleton<UserService>(
    () => UserService(dataSource: getIt()),
  );

  getIt.registerLazySingleton<SystemSettingsService>(
    () => SystemSettingsService(dataSource: getIt()),
  );

  // Role management
  getIt.registerLazySingleton<RoleService>(
    () => RoleService(),
  );

  // Features - Tenants
  getIt.registerLazySingleton<TenantRemoteDataSource>(
    () => TenantRemoteDataSource(getIt()),
  );

  // Features - Storage
  getIt.registerLazySingleton<StorageRemoteDataSource>(
    () => StorageRemoteDataSource(getIt()),
  );

  // Features - AI Models
  getIt.registerLazySingleton<AIModelRemoteDataSource>(
    () => AIModelRemoteDataSource(getIt()),
  );
}
