import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/foundation.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/entities/user.dart' as domain;
import '../../../../core/utils/token_manager.dart';
import '../../data/models/user_model.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase loginUseCase;
  final LogoutUseCase logoutUseCase;
  final GetCurrentUserUseCase getCurrentUserUseCase;

  AuthBloc({
    required this.loginUseCase,
    required this.logoutUseCase,
    required this.getCurrentUserUseCase,
  }) : super(AuthInitial()) {
    on<LoginRequested>(_onLoginRequested);
    on<LogoutRequested>(_onLogoutRequested);
    on<CheckAuthStatus>(_onCheckAuthStatus);
    on<GetCurrentUser>(_onGetCurrentUser);
    on<AvatarUpdated>(_onAvatarUpdated);
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (kDebugMode) {
      debugPrint('🔐 [AUTH BLOC] Login solicitado');
      debugPrint('🔐 [AUTH BLOC] Email: ${event.request.email}');
    }
    emit(AuthLoading());

    if (kDebugMode) {
      debugPrint('🔐 [AUTH BLOC] Ejecutando loginUseCase...');
    }
    final result = await loginUseCase(event.request);

    await result.fold(
      (failure) async {
        if (kDebugMode) {
          debugPrint('❌ [AUTH BLOC] Login falló: ${failure.message}');
        }
        emit(AuthError(failure.message));
      },
      (token) async {
        if (kDebugMode) {
          debugPrint('✅ [AUTH BLOC] Login exitoso, obteniendo perfil...');
        }
        // Obtener perfil del usuario después del login
        final userResult = await getCurrentUserUseCase();

        // Manejar el resultado - fold es síncrono
        domain.User? userNullable;
        userResult.fold(
          (failure) {
            if (kDebugMode) {
              debugPrint(
                  '❌ [AUTH BLOC] Error al obtener perfil: ${failure.message}');
            }
            emit(AuthError(failure.message));
          },
          (u) {
            userNullable = u;
          },
        );

        // Si no hay usuario, ya se emitió el error, salir
        if (userNullable == null) return;

        // Ahora user no puede ser null
        final user = userNullable!;

        if (kDebugMode) {
          debugPrint('✅ [AUTH BLOC] Usuario autenticado: ${user.email}');
          debugPrint('✅ [AUTH BLOC] Company ID: ${user.companyId}');
          debugPrint(
              '✅ [AUTH BLOC] Companies from /auth/me: ${user.companies?.length ?? 0}');
          if (user.companies != null && user.companies!.isNotEmpty) {
            for (final company in user.companies!) {
              debugPrint(
                  '✅ [AUTH BLOC]   - ${company.name} (${company.id}) - Logo: ${company.logoUrl}');
            }
          }
        }

        // Las companies ya vienen completas del endpoint /auth/me
        // No necesitamos hacer llamadas adicionales
        emit(AuthAuthenticated(user));
      },
    );
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    final result = await logoutUseCase();

    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (_) => emit(AuthUnauthenticated()),
    );
  }

  Future<void> _onCheckAuthStatus(
    CheckAuthStatus event,
    Emitter<AuthState> emit,
  ) async {
    // Verificar primero si hay token antes de intentar obtener el perfil
    final hasToken = await TokenManager.hasToken();

    if (!hasToken) {
      // Si no hay token, no intentar obtener perfil, ir directo a no autenticado
      emit(AuthUnauthenticated());
      return;
    }

    // Si hay token, intentar obtener el perfil
    emit(AuthLoading());

    final result = await getCurrentUserUseCase();

    // Manejar el resultado
    domain.User? userNullable;
    result.fold(
      (failure) {
        // Si falla, limpiar tokens y marcar como no autenticado
        TokenManager.clearTokens();
        emit(AuthUnauthenticated());
      },
      (u) {
        userNullable = u;
      },
    );

    // Si no hay usuario, ya se emitió el error, salir
    if (userNullable == null) return;

    final user = userNullable!;

    if (kDebugMode) {
      debugPrint('✅ [AUTH CHECK] Usuario verificado: ${user.email}');
      debugPrint('✅ [AUTH CHECK] Companies: ${user.companies?.length ?? 0}');
      if (user.companies != null && user.companies!.isNotEmpty) {
        for (final company in user.companies!) {
          debugPrint(
              '✅ [AUTH CHECK]   - ${company.name} (${company.id}) - Logo: ${company.logoUrl}');
        }
      }
    }

    // Las companies ya vienen completas del endpoint /auth/me
    // No necesitamos hacer llamadas adicionales
    emit(AuthAuthenticated(user));
  }

  Future<void> _onGetCurrentUser(
    GetCurrentUser event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    final result = await getCurrentUserUseCase();

    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthAuthenticated(user)),
    );
  }

  Future<void> _onAvatarUpdated(
    AvatarUpdated event,
    Emitter<AuthState> emit,
  ) async {
    // Obtener el estado actual
    if (state is AuthAuthenticated) {
      final currentState = state as AuthAuthenticated;
      // Crear un nuevo usuario con el avatar actualizado
      final updatedUser = UserModel(
        id: currentState.user.id,
        email: currentState.user.email,
        firstName: currentState.user.firstName,
        lastName: currentState.user.lastName,
        phone: currentState.user.phone,
        avatarUrl: event.avatarUrl, // Avatar actualizado
        preferredLanguage: currentState.user.preferredLanguage,
        role: currentState.user.role,
        companyId: currentState.user.companyId,
        companies: currentState.user.companies,
      );
      // Emitir nuevo estado con el avatar actualizado
      emit(AuthAuthenticated(updatedUser));
    }
  }
}
