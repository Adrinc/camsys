---
name: expert-login
description: Skill experto para implementar sistema de autenticación completo con login email/password, backend seguro en GO sin problemas CORS, y configuración de permisos basada en roles. Stack tecnológico: Go/Gin/sqlc/JWT/bcrypt (backend) + Flutter/BLoC/Dio (frontend).
---

# Skill: expert-login

Este Skill documenta la experiencia y mejores prácticas del proyecto para implementar un sistema de autenticación robusto, seguro y profesional. Incluye:

- ✅ Autenticación segura con email/password
- ✅ JWT con expiración configurable
- ✅ Password hashing con bcrypt
- ✅ Middleware CORS correctamente configurado
- ✅ Permisos basados en roles (RBAC)
- ✅ Soporte multi-tenant
- ✅ Token storage seguro en Flutter
- ✅ Interceptores automáticos de autenticación

---

## Arquitectura General

```mermaid
graph TB
    subgraph "Flutter Frontend"
        LP[Login Page] --> AB[AuthBloc]
        AB --> RDS[RemoteDataSource]
        RDS --> AC[ApiClient/Dio]
        AC --> TM[TokenManager]
        TM --> FSS[FlutterSecureStorage]
    end
    
    subgraph "GO Backend"
        AC -->|HTTPS| CORS[CORS Middleware]
        CORS --> AH[AuthHandler]
        AH --> AM[AuthMiddleware]
        AM --> DB[(PostgreSQL)]
        AH --> JWT[JWT Generator]
        AH --> BCR[bcrypt]
    end
```

---

## Parte 1: Backend GO

### 1.1 Estructura de Archivos

```text
cctv_server/
├── cmd/
│   └── main.go              # Punto de entrada, rutas y CORS
├── internal/
│   ├── config/
│   │   └── config.go        # Configuración JWT y entorno
│   ├── handlers/
│   │   ├── auth.go          # Handlers de Login/Register/Me
│   │   ├── dtos.go          # Request/Response DTOs
│   │   └── utils.go         # HashPassword, GenerateJWT, helpers
│   ├── middleware/
│   │   └── auth.go          # Middleware JWT y helpers de roles
│   └── database/
│       └── auth.sql.go      # Queries sqlc generadas
```

### 1.2 Configuración de Variables de Entorno

Archivo `.env` con secretos:

```env
# Base de datos
DATABASE_URL=postgres://user:password@localhost:5432/dbname?sslmode=disable

# JWT Configuration
JWT_SECRET=tu-clave-secreta-muy-larga-y-segura-minimo-32-caracteres
JWT_EXPIRES_IN=15m

# Server
SERVER_PORT=8080
SERVER_ENV=development
```

> [!IMPORTANT]
> El `JWT_SECRET` debe ser una cadena aleatoria de al menos 32 caracteres. Nunca lo commitees al repositorio.

### 1.3 Configuración (config/config.go)

```go
package config

import (
    "fmt"
    "os"
)

type Config struct {
    DatabaseURL  string
    ServerPort   string
    JWTSecret    string
    JWTExpiresIn string
    Environment  string
}

func Load() (*Config, error) {
    cfg := &Config{
        DatabaseURL:  getEnv("DATABASE_URL", ""),
        ServerPort:   getEnv("SERVER_PORT", "8080"),
        JWTSecret:    getEnv("JWT_SECRET", ""),
        JWTExpiresIn: getEnv("JWT_EXPIRES_IN", "15m"),
        Environment:  getEnv("SERVER_ENV", "development"),
    }

    // Validar configuración requerida
    if cfg.DatabaseURL == "" {
        return nil, fmt.Errorf("DATABASE_URL is required")
    }
    if cfg.JWTSecret == "" {
        return nil, fmt.Errorf("JWT_SECRET is required")
    }

    return cfg, nil
}

func getEnv(key, defaultValue string) string {
    if value := os.Getenv(key); value != "" {
        return value
    }
    return defaultValue
}
```

### 1.4 Middleware CORS (Crítico para Flutter Web)

El CORS debe configurarse **ANTES** de cualquier otro middleware:

```go
// cmd/main.go
router := gin.Default()

// Middleware CORS para Flutter Web - PRIMERO
router.Use(func(c *gin.Context) {
    c.Writer.Header().Set("Access-Control-Allow-Origin", "*")
    c.Writer.Header().Set("Access-Control-Allow-Credentials", "true")
    c.Writer.Header().Set("Access-Control-Allow-Headers", 
        "Content-Type, Content-Length, Accept-Encoding, X-CSRF-Token, "+
        "Authorization, accept, origin, Cache-Control, X-Requested-With, "+
        "X-Company-ID, X-Tenant-ID")
    c.Writer.Header().Set("Access-Control-Allow-Methods", 
        "POST, OPTIONS, GET, PUT, DELETE, PATCH")

    // Manejar preflight requests
    if c.Request.Method == "OPTIONS" {
        c.AbortWithStatus(204)
        return
    }

    c.Next()
})

router.Use(gin.Recovery())
```

> [!CAUTION]
> Si el CORS no está configurado correctamente, Flutter Web recibirá errores de red y no podrá comunicarse con el backend.

### 1.5 Password Hashing con bcrypt (handlers/utils.go)

```go
package handlers

import (
    "time"
    "github.com/golang-jwt/jwt/v5"
    "golang.org/x/crypto/bcrypt"
)

// HashPassword genera un hash bcrypt de la contraseña
func HashPassword(password string) (string, error) {
    // bcrypt.DefaultCost = 10 (recomendado)
    bytes, err := bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)
    if err != nil {
        return "", err
    }
    return string(bytes), nil
}

// CheckPasswordHash verifica si una contraseña coincide con su hash
func CheckPasswordHash(password, hash string) bool {
    err := bcrypt.CompareHashAndPassword([]byte(hash), []byte(password))
    return err == nil
}
```

> [!TIP]
> bcrypt automáticamente incluye el salt en el hash, por lo que no necesitas almacenar el salt por separado.

### 1.6 Generación de JWT (handlers/utils.go)

```go
// JWTClaims estructura personalizada para los claims del JWT
type JWTClaims struct {
    UserID   string   `json:"user_id"`
    TenantID string   `json:"tenant_id"`
    Email    string   `json:"email"`
    Roles    []string `json:"roles"`
    jwt.RegisteredClaims
}

// GenerateJWT genera un token JWT con los datos del usuario
func GenerateJWT(userID, tenantID, email string, roles []string, 
                 secret string, expiresIn time.Duration) (string, error) {
    claims := JWTClaims{
        UserID:   userID,
        TenantID: tenantID,
        Email:    email,
        Roles:    roles,
        RegisteredClaims: jwt.RegisteredClaims{
            ExpiresAt: jwt.NewNumericDate(time.Now().Add(expiresIn)),
            IssuedAt:  jwt.NewNumericDate(time.Now()),
            NotBefore: jwt.NewNumericDate(time.Now()),
        },
    }

    token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
    tokenString, err := token.SignedString([]byte(secret))
    if err != nil {
        return "", err
    }

    return tokenString, nil
}
```

### 1.7 DTOs de Autenticación (handlers/dtos.go)

```go
// LoginRequest para inicio de sesión
// TenantID es opcional - si no se proporciona, el sistema buscará 
// el usuario por email y usará el tenant principal
type LoginRequest struct {
    Email    string `json:"email" binding:"required,email" example:"user@example.com"`
    Password string `json:"password" binding:"required" example:"securePass123"`
    TenantID string `json:"tenant_id,omitempty" example:"uuid"`
}

// LoginResponse respuesta del login con tokens
type LoginResponse struct {
    AccessToken  string            `json:"access_token"`
    RefreshToken string            `json:"refresh_token,omitempty"`
    User         UserResponse      `json:"user"`
    Companies    []CompanyResponse `json:"companies,omitempty"`
}

// UserResponse representa un usuario en las respuestas
type UserResponse struct {
    ID            string         `json:"id"`
    TenantID      string         `json:"tenant_id"`
    Email         string         `json:"email"`
    FirstName     string         `json:"first_name"`
    LastName      string         `json:"last_name"`
    Phone         *string        `json:"phone,omitempty"`
    AvatarUrl     *string        `json:"avatar_url,omitempty"`
    IsActive      bool           `json:"is_active"`
    EmailVerified bool           `json:"email_verified"`
    LastLoginAt   *string        `json:"last_login_at,omitempty"`
    CreatedAt     string         `json:"created_at"`
    Roles         []RoleResponse `json:"roles,omitempty"`
}

// RegisterRequest para registro de nuevos usuarios
type RegisterRequest struct {
    TenantID  string `json:"tenant_id" binding:"required"`
    Email     string `json:"email" binding:"required,email"`
    Password  string `json:"password" binding:"required,min=8"`
    FirstName string `json:"first_name" binding:"required"`
    LastName  string `json:"last_name" binding:"required"`
    Phone     string `json:"phone"`
}
```

### 1.8 Handler de Autenticación (handlers/auth.go)

```go
package handlers

import (
    "net/http"
    "time"

    "github.com/gin-gonic/gin"
    "github.com/jackc/pgx/v5/pgxpool"
    "yourproject/internal/config"
    "yourproject/internal/database"
)

type AuthHandler struct {
    db      *pgxpool.Pool
    queries *database.Queries
    config  *config.Config
}

func NewAuthHandler(db *pgxpool.Pool, queries *database.Queries, 
                    cfg *config.Config) *AuthHandler {
    return &AuthHandler{
        db:      db,
        queries: queries,
        config:  cfg,
    }
}

// Login maneja el inicio de sesión
func (h *AuthHandler) Login(c *gin.Context) {
    var req LoginRequest
    if err := c.ShouldBindJSON(&req); err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
        return
    }

    // 1. Buscar usuarios por email (búsqueda global para multi-tenant)
    users, err := h.queries.GetUsersByEmailGlobal(c.Request.Context(), req.Email)
    if err != nil || len(users) == 0 {
        c.JSON(http.StatusUnauthorized, gin.H{"error": "invalid credentials"})
        return
    }

    // 2. Verificar contraseña
    var validUser *database.GetUsersByEmailGlobalRow
    for _, u := range users {
        if CheckPasswordHash(req.Password, u.PasswordHash) {
            validUser = &u
            break
        }
    }

    if validUser == nil {
        c.JSON(http.StatusUnauthorized, gin.H{"error": "invalid credentials"})
        return
    }

    // 3. Verificar que el usuario esté activo
    if validUser.IsActive != nil && !*validUser.IsActive {
        c.JSON(http.StatusUnauthorized, gin.H{"error": "user account is deactivated"})
        return
    }

    // 4. Obtener roles del usuario
    roles, _ := h.queries.GetUserRoles(c.Request.Context(), validUser.ID)
    roleNames := make([]string, len(roles))
    for i, role := range roles {
        roleNames[i] = role.Name
    }

    // 5. Generar Token JWT
    expiresIn, _ := time.ParseDuration(h.config.JWTExpiresIn)
    if expiresIn == 0 {
        expiresIn = 15 * time.Minute
    }

    token, err := GenerateJWT(
        pgUUIDToString(validUser.ID),
        pgUUIDToString(validUser.TenantID),
        validUser.Email,
        roleNames,
        h.config.JWTSecret,
        expiresIn,
    )
    if err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to generate token"})
        return
    }

    // 6. Actualizar último login
    _ = h.queries.UpdateLastLogin(c.Request.Context(), validUser.ID)

    // 7. Preparar respuesta
    c.JSON(http.StatusOK, LoginResponse{
        AccessToken: token,
        User: UserResponse{
            ID:            pgUUIDToString(validUser.ID),
            TenantID:      pgUUIDToString(validUser.TenantID),
            Email:         validUser.Email,
            FirstName:     validUser.FirstName,
            LastName:      validUser.LastName,
            // ... demás campos
        },
    })
}

// Me retorna información del usuario autenticado con roles y permisos
func (h *AuthHandler) Me(c *gin.Context) {
    userID := middleware.GetUserID(c)
    tenantID := middleware.GetTenantID(c)

    if userID == "" || tenantID == "" {
        c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
        return
    }

    // Obtener usuario
    user, err := h.queries.GetUserByID(c.Request.Context(), pgUserID, pgTenantID)
    if err != nil {
        c.JSON(http.StatusNotFound, gin.H{"error": "user not found"})
        return
    }

    // Obtener roles y permisos
    roles, _ := h.queries.GetUserRoles(c.Request.Context(), user.ID)
    permissions, _ := h.queries.GetUserPermissions(c.Request.Context(), user.ID)

    c.JSON(http.StatusOK, gin.H{
        "user":        userToResponse(user),
        "roles":       rolesToResponse(roles),
        "permissions": permissionsToResponse(permissions),
    })
}
```

### 1.9 Middleware de Autenticación (middleware/auth.go)

```go
package middleware

import (
    "net/http"
    "strings"

    "github.com/gin-gonic/gin"
    "github.com/golang-jwt/jwt/v5"
)

type JWTClaims struct {
    UserID   string   `json:"user_id"`
    TenantID string   `json:"tenant_id"`
    Email    string   `json:"email"`
    Roles    []string `json:"roles"`
    jwt.RegisteredClaims
}

func AuthMiddleware(jwtSecret string) gin.HandlerFunc {
    return func(c *gin.Context) {
        // 1. Extraer token del header Authorization
        authHeader := c.GetHeader("Authorization")
        if authHeader == "" {
            c.JSON(http.StatusUnauthorized, gin.H{"error": "authorization header required"})
            c.Abort()
            return
        }

        // 2. Validar formato Bearer
        parts := strings.Split(authHeader, " ")
        if len(parts) != 2 || parts[0] != "Bearer" {
            c.JSON(http.StatusUnauthorized, gin.H{"error": "invalid authorization header format"})
            c.Abort()
            return
        }

        tokenString := parts[1]

        // 3. Parsear y validar token
        token, err := jwt.ParseWithClaims(tokenString, &JWTClaims{}, 
            func(token *jwt.Token) (interface{}, error) {
                return []byte(jwtSecret), nil
            })

        if err != nil || !token.Valid {
            c.JSON(http.StatusUnauthorized, gin.H{"error": "invalid or expired token"})
            c.Abort()
            return
        }

        // 4. Extraer claims y agregar al contexto
        if claims, ok := token.Claims.(*JWTClaims); ok {
            c.Set("user_id", claims.UserID)
            c.Set("tenant_id", claims.TenantID)
            c.Set("email", claims.Email)
            c.Set("roles", claims.Roles)
        } else {
            c.JSON(http.StatusUnauthorized, gin.H{"error": "invalid token claims"})
            c.Abort()
            return
        }

        c.Next()
    }
}

// Helpers para extraer datos del contexto
func GetUserID(c *gin.Context) string {
    if userID, exists := c.Get("user_id"); exists {
        return userID.(string)
    }
    return ""
}

func GetTenantID(c *gin.Context) string {
    if tenantID, exists := c.Get("tenant_id"); exists {
        return tenantID.(string)
    }
    return ""
}

func GetRoles(c *gin.Context) []string {
    if roles, exists := c.Get("roles"); exists {
        if r, ok := roles.([]string); ok {
            return r
        }
    }
    return []string{}
}

// HasPermission verifica permisos basados en roles
func HasPermission(c *gin.Context, permission string) bool {
    roles := GetRoles(c)
    for _, role := range roles {
        // Super Admin tiene todos los permisos
        if role == "Super Administrador" || role == "SuperAdmin" || role == "super_admin" {
            return true
        }
    }
    return false
}

// HasGlobalAccess verifica si tiene acceso global (SuperAdmin)
func HasGlobalAccess(c *gin.Context, resource string) bool {
    roles := GetRoles(c)
    for _, role := range roles {
        if role == "Super Administrador" || role == "SuperAdmin" || role == "super_admin" {
            return true
        }
    }
    return false
}
```

### 1.10 Registro de Rutas (cmd/main.go)

```go
// Rutas públicas (sin autenticación)
authHandler := handlers.NewAuthHandler(dbPool, queries, cfg)
public := router.Group("/api/v1")
{
    public.POST("/auth/register", authHandler.Register)
    public.POST("/auth/login", authHandler.Login)
}

// Rutas protegidas (con autenticación)
v1 := router.Group("/api/v1")
v1.Use(middleware.AuthMiddleware(cfg.JWTSecret))
{
    v1.POST("/auth/logout", authHandler.Logout)
    v1.GET("/auth/me", authHandler.Me)
    
    // ... otras rutas protegidas
}
```

---

## Parte 2: Frontend Flutter

### 2.1 Estructura de Archivos

```text
lib/
├── core/
│   ├── config/
│   │   └── app_config.dart       # URLs y configuración
│   ├── network/
│   │   └── api_client.dart       # Cliente Dio con interceptores
│   ├── utils/
│   │   └── token_manager.dart    # Storage seguro de tokens
│   ├── guards/
│   │   └── auth_guard.dart       # Protección de rutas
│   └── services/
│       └── auth_session_service.dart
├── features/
│   └── auth/
│       ├── data/
│       │   ├── datasources/
│       │   │   ├── auth_remote_datasource.dart
│       │   │   └── auth_local_datasource.dart
│       │   ├── models/
│       │   │   ├── login_request_model.dart
│       │   │   ├── auth_response_model.dart
│       │   │   └── user_model.dart
│       │   └── repositories/
│       │       └── auth_repository_impl.dart
│       ├── domain/
│       │   ├── entities/
│       │   │   └── user.dart
│       │   ├── repositories/
│       │   │   └── auth_repository.dart
│       │   └── usecases/
│       │       ├── login_usecase.dart
│       │       └── logout_usecase.dart
│       └── presentation/
│           ├── bloc/
│           │   ├── auth_bloc.dart
│           │   ├── auth_event.dart
│           │   └── auth_state.dart
│           └── pages/
│               └── login_page.dart
```

### 2.2 Configuración de la App (app_config.dart)

```dart
class AppConfig {
  // URLs del API
  static const String serverUrl = 'http://localhost:8080';
  static const String baseUrl = '$serverUrl/api/v1';
  
  // Endpoints de autenticación
  static const String loginEndpoint = '/auth/login';
  static const String logoutEndpoint = '/auth/logout';
  static const String profileEndpoint = '/auth/me';
  static const String refreshTokenEndpoint = '/auth/refresh';
  
  // Keys para storage
  static const String tokenKey = 'auth_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userKey = 'user_data';
  
  // Timeouts
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
}
```

### 2.3 Token Manager con flutter_secure_storage

```dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';

/// Gestor de tokens de autenticación
class TokenManager {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  /// Guardar token de acceso
  static Future<void> saveToken(String token) async {
    await _storage.write(key: AppConfig.tokenKey, value: token);
  }

  /// Obtener token de acceso
  static Future<String?> getToken() async {
    return await _storage.read(key: AppConfig.tokenKey);
  }

  /// Guardar refresh token
  static Future<void> saveRefreshToken(String refreshToken) async {
    await _storage.write(key: AppConfig.refreshTokenKey, value: refreshToken);
  }

  /// Obtener refresh token
  static Future<String?> getRefreshToken() async {
    return await _storage.read(key: AppConfig.refreshTokenKey);
  }

  /// Eliminar todos los tokens
  static Future<void> clearTokens() async {
    await _storage.delete(key: AppConfig.tokenKey);
    await _storage.delete(key: AppConfig.refreshTokenKey);
    await _storage.delete(key: AppConfig.userKey);
  }

  /// Verificar si hay un token guardado
  static Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}
```

> [!TIP]
> `flutter_secure_storage` usa el Keychain en iOS y EncryptedSharedPreferences en Android, proporcionando seguridad a nivel de sistema operativo.

### 2.4 Cliente API con Interceptores (api_client.dart)

```dart
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../utils/token_manager.dart';
import '../services/auth_session_service.dart';

/// Cliente API con soporte multi-tenant
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  static ApiClient get instance => _instance;

  late final Dio _dio;

  ApiClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _setupInterceptors();
  }

  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // No enviar headers de auth en rutas de login
          final isAuthRoute = options.path.contains('/auth/login') ||
              options.path.contains('/auth/register');

          if (!isAuthRoute) {
            // Agregar token de autenticación
            final token = await TokenManager.getToken();
            if (token != null) {
              options.headers['Authorization'] = 'Bearer $token';
            }

            // Agregar company_id para multi-tenant
            final companyId = await _getCurrentCompanyId();
            if (companyId != null) {
              options.headers['X-Company-ID'] = companyId;
            }
          }

          if (kDebugMode) {
            debugPrint('🌐 [API] ${options.method} ${options.path}');
          }

          handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401) {
            // Token expirado - limpiar sesión
            TokenManager.clearTokens();
            AuthSessionService().notifySessionExpired();
          }
          handler.next(error);
        },
      ),
    );
  }

  // ... métodos get, post, put, delete
}
```

### 2.5 Modelo de Request de Login

```dart
/// Modelo de solicitud de login
/// El tenantId es opcional - si no se proporciona, el backend
/// buscará el usuario por email y usará su tenant principal
class LoginRequestModel {
  final String email;
  final String password;
  final String? tenantId; // Opcional para usuarios multi-tenant

  LoginRequestModel({
    required this.email,
    required this.password,
    this.tenantId,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'email': email,
      'password': password,
    };
    // Solo incluir tenant_id si está presente
    if (tenantId != null && tenantId!.isNotEmpty) {
      json['tenant_id'] = tenantId;
    }
    return json;
  }
}
```

### 2.6 AuthBloc (Gestión de Estado)

```dart
import 'package:flutter_bloc/flutter_bloc.dart';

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
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    final result = await loginUseCase(event.request);

    await result.fold(
      (failure) async {
        emit(AuthError(failure.message));
      },
      (token) async {
        // Obtener perfil después del login
        final userResult = await getCurrentUserUseCase();
        
        userResult.fold(
          (failure) => emit(AuthError(failure.message)),
          (user) => emit(AuthAuthenticated(user)),
        );
      },
    );
  }

  Future<void> _onCheckAuthStatus(
    CheckAuthStatus event,
    Emitter<AuthState> emit,
  ) async {
    // Verificar si hay token antes de intentar obtener perfil
    final hasToken = await TokenManager.hasToken();

    if (!hasToken) {
      emit(AuthUnauthenticated());
      return;
    }

    emit(AuthLoading());

    final result = await getCurrentUserUseCase();

    result.fold(
      (failure) {
        TokenManager.clearTokens();
        emit(AuthUnauthenticated());
      },
      (user) => emit(AuthAuthenticated(user)),
    );
  }
}
```

---

## Parte 3: Sistema de Permisos (RBAC)

### 3.1 Schema de Base de Datos

```sql
-- Schema para autenticación y permisos
CREATE SCHEMA IF NOT EXISTS auth;

-- Roles del sistema
CREATE TABLE auth.roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID REFERENCES public.tenants(id), -- NULL = rol global
    name VARCHAR(100) NOT NULL,
    description TEXT,
    is_system BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(tenant_id, name)
);

-- Permisos granulares
CREATE TABLE auth.permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(100) NOT NULL UNIQUE,  -- ej: "users.read", "tickets.create"
    description TEXT,
    module VARCHAR(50),                  -- ej: "users", "tickets", "inventory"
    scope VARCHAR(20) DEFAULT 'own',     -- 'own', 'all'
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Relación roles-permisos
CREATE TABLE auth.role_permissions (
    role_id UUID REFERENCES auth.roles(id) ON DELETE CASCADE,
    permission_id UUID REFERENCES auth.permissions(id) ON DELETE CASCADE,
    assigned_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (role_id, permission_id)
);

-- Relación usuarios-roles
CREATE TABLE auth.user_roles (
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    role_id UUID REFERENCES auth.roles(id) ON DELETE CASCADE,
    assigned_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, role_id)
);
```

### 3.2 Queries SQL para Permisos

```sql
-- name: GetUserRoles :many
SELECT r.* FROM auth.roles r
INNER JOIN auth.user_roles ur ON r.id = ur.role_id
WHERE ur.user_id = $1;

-- name: GetUserPermissions :many
SELECT DISTINCT p.* FROM auth.permissions p
INNER JOIN auth.role_permissions rp ON p.id = rp.permission_id
INNER JOIN auth.user_roles ur ON rp.role_id = ur.role_id
WHERE ur.user_id = $1;

-- name: AssignRoleToUser :exec
INSERT INTO auth.user_roles (user_id, role_id)
VALUES ($1, $2) ON CONFLICT DO NOTHING;

-- name: RemoveRoleFromUser :exec
DELETE FROM auth.user_roles
WHERE user_id = $1 AND role_id = $2;
```

### 3.3 Verificación de Permisos en el Middleware

```go
// HasPermission verifica permisos basados en roles
func HasPermission(c *gin.Context, permission string) bool {
    roles := GetRoles(c)
    for _, role := range roles {
        // Super Admin tiene todos los permisos
        if role == "Super Administrador" || role == "SuperAdmin" {
            return true
        }
        // Administrador tiene permisos de su tenant
        if role == "Administrador" || role == "Admin" {
            if strings.HasSuffix(permission, ":own") {
                return true
            }
        }
    }
    return false
}

// Uso en handlers
func (h *UserHandler) DeleteUser(c *gin.Context) {
    if !middleware.HasPermission(c, "users:delete") {
        c.JSON(http.StatusForbidden, gin.H{"error": "insufficient permissions"})
        return
    }
    // ... lógica de eliminación
}
```

---

## Parte 4: Mejores Prácticas

### 4.1 Seguridad

| Práctica             | Implementación                                    |
| -------------------- | ------------------------------------------------- |
| **Passwords**        | Siempre usar bcrypt con cost ≥10                  |
| **JWT Secret**       | Mínimo 32 caracteres aleatorios                   |
| **Token Expiration** | Access token: 15-60 min, Refresh token: 7-30 días |
| **HTTPS**            | Obligatorio en producción                         |
| **Storage**          | Usar flutter_secure_storage para tokens           |
| **Validación**       | Validar todos los inputs con Gin bindings         |

### 4.2 Manejo de Errores

```go
// Backend: Mensajes genéricos para el cliente
if err != nil {
    // Log detallado internamente
    log.Printf("Error de autenticación: %v", err)
    // Respuesta genérica al cliente
    c.JSON(http.StatusUnauthorized, gin.H{"error": "invalid credentials"})
    return
}
```

```dart
// Frontend: Manejo específico por código de error
try {
  final response = await apiClient.post('/auth/login', data: request);
  return AuthResponseModel.fromJson(response.data);
} on DioException catch (e) {
  if (e.response?.statusCode == 401) {
    throw Exception('Credenciales inválidas');
  } else if (e.type == DioExceptionType.connectionError) {
    throw Exception('Error de conexión: Verifica que el servidor esté disponible');
  }
  throw Exception(e.message ?? 'Error al iniciar sesión');
}
```

### 4.3 Multi-Tenant

- El `tenant_id` se incluye en el JWT y se extrae automáticamente
- Todas las queries deben filtrar por tenant_id
- SuperAdmin puede acceder a cualquier tenant
- El login puede ser sin tenant_id (el sistema selecciona el primero)

### 4.4 Refresh Token (Recomendado para Producción)

Para implementar refresh tokens:

1. Generar un refresh token con mayor duración (7-30 días)
2. Almacenar en base de datos con la capacidad de invalidarlo
3. Endpoint `/auth/refresh` para renovar el access token
4. En Flutter, interceptar 401 y renovar automáticamente

---

## Checklist de Implementación

- [ ] Configurar variables de entorno (.env)
- [ ] Implementar schema de usuarios y roles
- [ ] Configurar CORS middleware
- [ ] Implementar handlers de auth (login, register, me, logout)
- [ ] Configurar JWT middleware
- [ ] Crear DTOs y validaciones
- [ ] Implementar TokenManager en Flutter
- [ ] Configurar ApiClient con interceptores
- [ ] Implementar AuthBloc/Provider
- [ ] Crear Login Page
- [ ] Configurar Auth Guards para rutas protegidas
- [ ] Implementar sistema de permisos
- [ ] Agregar refresh token (producción)
- [ ] Configurar HTTPS (producción)

---

## Dependencias

### Backend (go.mod)

```go
require (
    github.com/gin-gonic/gin v1.9.1
    github.com/golang-jwt/jwt/v5 v5.2.0
    golang.org/x/crypto v0.18.0
    github.com/jackc/pgx/v5 v5.5.2
)
```

### Frontend (pubspec.yaml)

```yaml
dependencies:
  flutter_bloc: ^8.1.3
  dio: ^5.4.0
  flutter_secure_storage: ^9.0.0
  shared_preferences: ^2.2.2
  dartz: ^0.10.1  # Para Either/Result pattern
```
