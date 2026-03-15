import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/user.dart';
import '../../domain/entities/auth_token.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/login_request_model.dart';
import '../models/user_model.dart';
import '../datasources/auth_remote_datasource.dart';
import '../datasources/auth_local_datasource.dart';
import '../../../../core/utils/token_manager.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<AuthToken> login(LoginRequestModel request) async {
    try {
      if (kDebugMode) {
        debugPrint('🔐 [REPO] Iniciando login en repositorio');
        debugPrint('🔐 [REPO] Email: ${request.email}');
      }

      final response = await remoteDataSource.login(request);

      if (kDebugMode) {
        debugPrint('✅ [REPO] Login exitoso, guardando tokens...');
      }

      // Guardar tokens
      await localDataSource.saveAccessToken(response.token.accessToken);
      if (response.token.refreshToken != null) {
        await localDataSource.saveRefreshToken(response.token.refreshToken!);
      }
      await TokenManager.saveToken(response.token.accessToken);
      if (response.token.refreshToken != null) {
        await TokenManager.saveRefreshToken(response.token.refreshToken!);
      }

      // Guardar usuario
      await localDataSource.saveUser(response.user);

      // Inicializar TenantProvider con las compañías del usuario
      // Nota: Esto se hará en el Bloc después de obtener el usuario

      if (kDebugMode) {
        debugPrint('✅ [REPO] Tokens y usuario guardados correctamente');
        debugPrint(
            '✅ [REPO] Usuario tiene ${response.user.companies?.length ?? 0} compañías');
      }

      return response.token;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ [REPO] Error en login: $e');
        debugPrint('❌ [REPO] Stack trace: $stackTrace');
      }
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> logout() async {
    try {
      await remoteDataSource.logout();
    } catch (e) {
      // Continuar con logout local incluso si falla el remoto
      if (kDebugMode) {
        debugPrint(
            '⚠️ [REPO] Error en logout remoto, continuando con logout local: $e');
      }
    } finally {
      await localDataSource.clearUser();
      await localDataSource.clearTokens();
      await TokenManager.clearTokens();
      // Limpiar también el company_id del tenant actual
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('current_company_id');
        if (kDebugMode) {
          debugPrint('✅ [REPO] Company ID limpiado del storage');
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('⚠️ [REPO] Error al limpiar company_id: $e');
        }
      }
    }
  }

  @override
  Future<User> getCurrentUser() async {
    try {
      // Intentar obtener del servidor primero
      final user = await remoteDataSource.getProfile();
      await localDataSource.saveUser(user);
      return user;
    } catch (e) {
      // Si falla, intentar obtener del storage local
      final localUser = await localDataSource.getCurrentUser();
      if (localUser != null) {
        return localUser;
      }
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<AuthToken> refreshToken(String refreshToken) async {
    try {
      final response = await remoteDataSource.refreshToken(refreshToken);
      await localDataSource.saveAccessToken(response.token.accessToken);
      if (response.token.refreshToken != null) {
        await localDataSource.saveRefreshToken(response.token.refreshToken!);
      }
      await TokenManager.saveToken(response.token.accessToken);
      return response.token;
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> updatePreferredLanguage(String language) async {
    try {
      await remoteDataSource.updatePreferredLanguage(language);
      final user = await localDataSource.getCurrentUser();
      if (user != null) {
        final updatedUser = UserModel.fromJson((user as UserModel).toJson());
        await localDataSource.saveUser(updatedUser);
      }
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }
}
