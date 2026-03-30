---
name: config-users
description: Implementar módulo completo de administración de usuarios con CRUD, gestión de roles, avatares y soporte multi-tenant configurable. Stack tecnológico: Go/Gin/sqlc (backend) + Flutter (frontend).
---

# Skill: config-users

Este Skill proporciona instrucciones completas para implementar un módulo de administración de usuarios robusto y profesional. El módulo incluye:

- ✅ CRUD completo de usuarios
- ✅ Gestión de roles y permisos
- ✅ Subida de avatares con storage abstracto
- ✅ Multi-tenant configurable
- ✅ Arquitectura Clean Architecture en Flutter

## Variantes Disponibles

| Variante  | Descripción                          | Uso Recomendado              |
| --------- | ------------------------------------ | ---------------------------- |
| **basic** | Solo CRUD de usuarios                | Apps simples, MVPs           |
| **roles** | CRUD + Gestión de roles              | Apps empresariales           |
| **full**  | Completo con avatares y multi-tenant | SaaS, aplicaciones complejas |

---

## Prerrequisitos

### Backend

- Go 1.21+
- PostgreSQL 14+
- [sqlc](https://sqlc.dev/) instalado
- Framework Gin configurado

### Frontend

- Flutter 3.x+
- Paquetes: `dio`, `provider` o `flutter_bloc`, `data_table_2`

---

## Variante: basic

Esta variante implementa únicamente operaciones CRUD sobre usuarios.

### Paso 1: Schema de Base de Datos

Crear el schema `auth` y la tabla `users`:

```sql
-- Archivo: migrations/001_create_users.sql
CREATE SCHEMA IF NOT EXISTS auth;

CREATE TABLE auth.users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    avatar_url TEXT,
    is_active BOOLEAN DEFAULT true,
    email_verified BOOLEAN DEFAULT false,
    last_login_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_users_email ON auth.users(email);
CREATE INDEX idx_users_is_active ON auth.users(is_active);
```

### Paso 2: Queries SQL para sqlc

Crear archivo `internal/database/queries/users.sql`:

```sql
-- name: CreateUser :one
INSERT INTO auth.users (email, password_hash, first_name, last_name, phone)
VALUES ($1, $2, $3, $4, $5)
RETURNING *;

-- name: GetUserByID :one
SELECT * FROM auth.users WHERE id = $1;

-- name: GetUserByEmail :one
SELECT * FROM auth.users WHERE email = $1 AND is_active = true;

-- name: ListUsers :many
SELECT * FROM auth.users
ORDER BY created_at DESC
LIMIT $1 OFFSET $2;

-- name: UpdateUser :one
UPDATE auth.users
SET first_name = $2, last_name = $3, phone = $4, updated_at = CURRENT_TIMESTAMP
WHERE id = $1
RETURNING *;

-- name: DeactivateUser :exec
UPDATE auth.users
SET is_active = false, updated_at = CURRENT_TIMESTAMP
WHERE id = $1;

-- name: UpdateUserAvatar :one
UPDATE auth.users
SET avatar_url = $2, updated_at = CURRENT_TIMESTAMP
WHERE id = $1
RETURNING *;

-- name: UpdateLastLogin :exec
UPDATE auth.users
SET last_login_at = CURRENT_TIMESTAMP
WHERE id = $1;
```

### Paso 3: Generar código sqlc

```bash
sqlc generate
```

### Paso 4: DTOs del Handler

Crear structs en `internal/handlers/user_dtos.go`:

```go
package handlers

// CreateUserRequest representa los datos para crear un usuario
type CreateUserRequest struct {
    Email     string `json:"email" binding:"required,email"`
    Password  string `json:"password" binding:"required,min=8"`
    FirstName string `json:"first_name" binding:"required"`
    LastName  string `json:"last_name" binding:"required"`
    Phone     string `json:"phone,omitempty"`
}

// UpdateUserRequest representa los datos para actualizar un usuario
type UpdateUserRequest struct {
    FirstName string `json:"first_name" binding:"required"`
    LastName  string `json:"last_name" binding:"required"`
    Phone     string `json:"phone,omitempty"`
}

// UserResponse representa la respuesta de usuario
type UserResponse struct {
    ID            string  `json:"id"`
    Email         string  `json:"email"`
    FirstName     string  `json:"first_name"`
    LastName      string  `json:"last_name"`
    Phone         *string `json:"phone,omitempty"`
    AvatarUrl     *string `json:"avatar_url,omitempty"`
    IsActive      bool    `json:"is_active"`
    EmailVerified bool    `json:"email_verified"`
    LastLoginAt   *string `json:"last_login_at,omitempty"`
    CreatedAt     string  `json:"created_at"`
}
```

### Paso 5: Handler de Usuarios

Crear `internal/handlers/users.go`:

```go
package handlers

import (
    "net/http"
    "strconv"

    "github.com/gin-gonic/gin"
    "github.com/jackc/pgx/v5/pgxpool"
    "yourproject/internal/database"
    "golang.org/x/crypto/bcrypt"
)

type UserHandler struct {
    db      *pgxpool.Pool
    queries *database.Queries
}

func NewUserHandler(db *pgxpool.Pool, queries *database.Queries) *UserHandler {
    return &UserHandler{db: db, queries: queries}
}

// ListUsers godoc
// @Summary List all users
// @Tags users
// @Produce json
// @Param limit query int false "Limit" default(20)
// @Param offset query int false "Offset" default(0)
// @Success 200 {array} UserResponse
// @Router /users [get]
func (h *UserHandler) ListUsers(c *gin.Context) {
    limit, _ := strconv.Atoi(c.DefaultQuery("limit", "20"))
    offset, _ := strconv.Atoi(c.DefaultQuery("offset", "0"))

    users, err := h.queries.ListUsers(c, int32(limit), int32(offset))
    if err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to list users"})
        return
    }

    responses := make([]UserResponse, len(users))
    for i, u := range users {
        responses[i] = h.toUserResponse(u)
    }

    c.JSON(http.StatusOK, responses)
}

// GetUser godoc
// @Summary Get user by ID
// @Tags users
// @Produce json
// @Param id path string true "User ID"
// @Success 200 {object} UserResponse
// @Router /users/{id} [get]
func (h *UserHandler) GetUser(c *gin.Context) {
    id := c.Param("id")
    
    pgID, err := toPgUUID(id)
    if err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user ID"})
        return
    }

    user, err := h.queries.GetUserByID(c, pgID)
    if err != nil {
        c.JSON(http.StatusNotFound, gin.H{"error": "user not found"})
        return
    }

    c.JSON(http.StatusOK, h.toUserResponse(user))
}

// CreateUser godoc
// @Summary Create a new user
// @Tags users
// @Accept json
// @Produce json
// @Param user body CreateUserRequest true "User data"
// @Success 201 {object} UserResponse
// @Router /users [post]
func (h *UserHandler) CreateUser(c *gin.Context) {
    var req CreateUserRequest
    if err := c.ShouldBindJSON(&req); err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
        return
    }

    // Hash password
    hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
    if err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to hash password"})
        return
    }

    user, err := h.queries.CreateUser(c, database.CreateUserParams{
        Email:        req.Email,
        PasswordHash: string(hash),
        FirstName:    req.FirstName,
        LastName:     req.LastName,
        Phone:        &req.Phone,
    })
    if err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to create user"})
        return
    }

    c.JSON(http.StatusCreated, h.toUserResponse(user))
}

// UpdateUser godoc
// @Summary Update a user
// @Tags users
// @Accept json
// @Produce json
// @Param id path string true "User ID"
// @Param user body UpdateUserRequest true "User data"
// @Success 200 {object} UserResponse
// @Router /users/{id} [put]
func (h *UserHandler) UpdateUser(c *gin.Context) {
    id := c.Param("id")
    
    var req UpdateUserRequest
    if err := c.ShouldBindJSON(&req); err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
        return
    }

    pgID, _ := toPgUUID(id)
    user, err := h.queries.UpdateUser(c, database.UpdateUserParams{
        ID:        pgID,
        FirstName: req.FirstName,
        LastName:  req.LastName,
        Phone:     &req.Phone,
    })
    if err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to update user"})
        return
    }

    c.JSON(http.StatusOK, h.toUserResponse(user))
}

// DeactivateUser godoc
// @Summary Deactivate a user
// @Tags users
// @Param id path string true "User ID"
// @Success 200 {object} map[string]string
// @Router /users/{id} [delete]
func (h *UserHandler) DeactivateUser(c *gin.Context) {
    id := c.Param("id")
    pgID, _ := toPgUUID(id)

    if err := h.queries.DeactivateUser(c, pgID); err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to deactivate user"})
        return
    }

    c.JSON(http.StatusOK, gin.H{"message": "user deactivated"})
}

func (h *UserHandler) toUserResponse(u database.User) UserResponse {
    return UserResponse{
        ID:            pgUUIDToString(u.ID),
        Email:         u.Email,
        FirstName:     u.FirstName,
        LastName:      u.LastName,
        Phone:         u.Phone,
        AvatarUrl:     u.AvatarUrl,
        IsActive:      boolValue(u.IsActive),
        EmailVerified: boolValue(u.EmailVerified),
        CreatedAt:     u.CreatedAt.Time.Format(time.RFC3339),
    }
}
```

### Paso 6: Registrar Rutas

En `cmd/main.go`:

```go
// User endpoints
userHandler := handlers.NewUserHandler(dbPool, queries)
users := v1.Group("/users")
{
    users.GET("", userHandler.ListUsers)
    users.GET("/:id", userHandler.GetUser)
    users.POST("", userHandler.CreateUser)
    users.PUT("/:id", userHandler.UpdateUser)
    users.DELETE("/:id", userHandler.DeactivateUser)
}
```

### Paso 7: Modelo Flutter

Crear `lib/features/users/data/models/user_model.dart`:

```dart
class User {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String? phone;
  final String? avatarUrl;
  final bool isActive;
  final bool emailVerified;
  final String? lastLoginAt;
  final String createdAt;

  User({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.phone,
    this.avatarUrl,
    this.isActive = true,
    this.emailVerified = false,
    this.lastLoginAt,
    required this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      email: json['email'] as String,
      firstName: json['first_name'] as String,
      lastName: json['last_name'] as String,
      phone: json['phone'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      emailVerified: json['email_verified'] as bool? ?? false,
      lastLoginAt: json['last_login_at'] as String?,
      createdAt: json['created_at'] as String,
    );
  }

  String get fullName => '$firstName $lastName'.trim();
}

class CreateUserRequest {
  final String email;
  final String password;
  final String firstName;
  final String lastName;
  final String? phone;

  CreateUserRequest({
    required this.email,
    required this.password,
    required this.firstName,
    required this.lastName,
    this.phone,
  });

  Map<String, dynamic> toJson() => {
    'email': email,
    'password': password,
    'first_name': firstName,
    'last_name': lastName,
    if (phone != null) 'phone': phone,
  };
}

class UpdateUserRequest {
  final String firstName;
  final String lastName;
  final String? phone;

  UpdateUserRequest({
    required this.firstName,
    required this.lastName,
    this.phone,
  });

  Map<String, dynamic> toJson() => {
    'first_name': firstName,
    'last_name': lastName,
    if (phone != null) 'phone': phone,
  };
}
```

### Paso 8: DataSource Flutter

Crear `lib/features/users/data/datasources/user_datasource.dart`:

```dart
import 'package:dio/dio.dart';
import '../models/user_model.dart';

abstract class UserDataSource {
  Future<List<User>> getUsers({int limit = 20, int offset = 0});
  Future<User> getUser(String userId);
  Future<User> createUser(CreateUserRequest request);
  Future<User> updateUser(String userId, UpdateUserRequest request);
  Future<void> deactivateUser(String userId);
}

class UserDataSourceImpl implements UserDataSource {
  final Dio _dio;
  
  UserDataSourceImpl({required Dio dio}) : _dio = dio;

  @override
  Future<List<User>> getUsers({int limit = 20, int offset = 0}) async {
    final response = await _dio.get(
      '/users',
      queryParameters: {'limit': limit, 'offset': offset},
    );
    return (response.data as List)
        .map((json) => User.fromJson(json))
        .toList();
  }

  @override
  Future<User> getUser(String userId) async {
    final response = await _dio.get('/users/$userId');
    return User.fromJson(response.data);
  }

  @override
  Future<User> createUser(CreateUserRequest request) async {
    final response = await _dio.post('/users', data: request.toJson());
    return User.fromJson(response.data);
  }

  @override
  Future<User> updateUser(String userId, UpdateUserRequest request) async {
    final response = await _dio.put('/users/$userId', data: request.toJson());
    return User.fromJson(response.data);
  }

  @override
  Future<void> deactivateUser(String userId) async {
    await _dio.delete('/users/$userId');
  }
}
```

### Paso 9: Service Flutter

Crear `lib/features/users/services/user_service.dart`:

```dart
import '../data/datasources/user_datasource.dart';
import '../data/models/user_model.dart';

class UserService {
  final UserDataSource _dataSource;

  UserService({required UserDataSource dataSource}) : _dataSource = dataSource;

  Future<List<User>> getAllUsers({int limit = 100, int offset = 0}) =>
      _dataSource.getUsers(limit: limit, offset: offset);

  Future<User> getUser(String userId) => _dataSource.getUser(userId);

  Future<User> createUser(CreateUserRequest request) =>
      _dataSource.createUser(request);

  Future<User> updateUser(String userId, UpdateUserRequest request) =>
      _dataSource.updateUser(userId, request);

  Future<void> deactivateUser(String userId) =>
      _dataSource.deactivateUser(userId);
}
```

---

## Variante: roles

Esta variante extiende `basic` añadiendo gestión de roles.

### Paso Adicional 1: Schema de Roles

```sql
-- Archivo: migrations/002_create_roles.sql
CREATE TABLE auth.roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    is_system BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE auth.user_roles (
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    role_id UUID REFERENCES auth.roles(id) ON DELETE CASCADE,
    assigned_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, role_id)
);
```

### Paso Adicional 2: Queries de Roles

Añadir a `users.sql`:

```sql
-- name: GetUserRoles :many
SELECT r.* FROM auth.roles r
INNER JOIN auth.user_roles ur ON r.id = ur.role_id
WHERE ur.user_id = $1;

-- name: AssignRoleToUser :exec
INSERT INTO auth.user_roles (user_id, role_id)
VALUES ($1, $2) ON CONFLICT DO NOTHING;

-- name: RemoveRoleFromUser :exec
DELETE FROM auth.user_roles
WHERE user_id = $1 AND role_id = $2;

-- name: ListRoles :many
SELECT * FROM auth.roles ORDER BY name;
```

### Paso Adicional 3: Endpoints de Roles

Añadir al handler:

```go
func (h *UserHandler) GetUserRoles(c *gin.Context) {
    id := c.Param("id")
    pgID, _ := toPgUUID(id)

    roles, err := h.queries.GetUserRoles(c, pgID)
    if err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to get roles"})
        return
    }

    c.JSON(http.StatusOK, roles)
}

func (h *UserHandler) AssignRole(c *gin.Context) {
    userID := c.Param("id")
    var req struct {
        RoleID string `json:"role_id" binding:"required"`
    }
    if err := c.ShouldBindJSON(&req); err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
        return
    }

    pgUserID, _ := toPgUUID(userID)
    pgRoleID, _ := toPgUUID(req.RoleID)

    if err := h.queries.AssignRoleToUser(c, database.AssignRoleToUserParams{
        UserID: pgUserID,
        RoleID: pgRoleID,
    }); err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to assign role"})
        return
    }

    c.JSON(http.StatusOK, gin.H{"message": "role assigned"})
}

func (h *UserHandler) RemoveRole(c *gin.Context) {
    userID := c.Param("id")
    roleID := c.Param("roleId")

    pgUserID, _ := toPgUUID(userID)
    pgRoleID, _ := toPgUUID(roleID)

    if err := h.queries.RemoveRoleFromUser(c, database.RemoveRoleFromUserParams{
        UserID: pgUserID,
        RoleID: pgRoleID,
    }); err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to remove role"})
        return
    }

    c.JSON(http.StatusOK, gin.H{"message": "role removed"})
}
```

### Paso Adicional 4: Rutas de Roles

```go
users.GET("/:id/roles", userHandler.GetUserRoles)
users.POST("/:id/roles", userHandler.AssignRole)
users.DELETE("/:id/roles/:roleId", userHandler.RemoveRole)
```

---

## Variante: full

Esta variante extiende `roles` añadiendo:

- Subida de avatares con storage abstracto
- Soporte multi-tenant configurable

### Paso Adicional 1: Multi-tenant Schema

```sql
-- Añadir columna tenant_id a users (OPCIONAL)
ALTER TABLE auth.users ADD COLUMN tenant_id UUID REFERENCES public.tenants(id);
CREATE INDEX idx_users_tenant ON auth.users(tenant_id);
```

### Paso Adicional 2: Interface de Storage Abstracto

Crear `internal/storage/storage.go`:

```go
package storage

import "io"

// StorageProvider define la interfaz para almacenamiento de archivos
type StorageProvider interface {
    Upload(filename string, content io.Reader, contentType string) (url string, err error)
    Delete(fileIdentifier string) error
    GetURL(fileIdentifier string) string
}

// Config contiene la configuración del storage
type Config struct {
    Provider string // "local", "s3", "pocketbase", "gcs"
    BaseURL  string
    Bucket   string
    // Credenciales específicas del provider
}
```

### Paso Adicional 3: Implementación Local (Ejemplo)

```go
package storage

import (
    "io"
    "os"
    "path/filepath"
)

type LocalStorage struct {
    basePath string
    baseURL  string
}

func NewLocalStorage(basePath, baseURL string) *LocalStorage {
    os.MkdirAll(basePath, 0755)
    return &LocalStorage{basePath: basePath, baseURL: baseURL}
}

func (s *LocalStorage) Upload(filename string, content io.Reader, contentType string) (string, error) {
    filePath := filepath.Join(s.basePath, filename)
    file, err := os.Create(filePath)
    if err != nil {
        return "", err
    }
    defer file.Close()

    _, err = io.Copy(file, content)
    if err != nil {
        return "", err
    }

    return s.GetURL(filename), nil
}

func (s *LocalStorage) Delete(fileIdentifier string) error {
    return os.Remove(filepath.Join(s.basePath, fileIdentifier))
}

func (s *LocalStorage) GetURL(fileIdentifier string) string {
    return s.baseURL + "/" + fileIdentifier
}
```

### Paso Adicional 4: Handler de Avatar

```go
func (h *UserHandler) UploadAvatar(c *gin.Context) {
    userID := c.Param("id")
    
    file, header, err := c.Request.FormFile("avatar")
    if err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"error": "avatar file is required"})
        return
    }
    defer file.Close()

    // Generar nombre único
    ext := filepath.Ext(header.Filename)
    filename := fmt.Sprintf("avatars/%s%s", userID, ext)

    // Subir usando el provider abstracto
    url, err := h.storage.Upload(filename, file, header.Header.Get("Content-Type"))
    if err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to upload avatar"})
        return
    }

    // Actualizar en BD
    pgID, _ := toPgUUID(userID)
    user, err := h.queries.UpdateUserAvatar(c, database.UpdateUserAvatarParams{
        ID:        pgID,
        AvatarUrl: &url,
    })
    if err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to update user"})
        return
    }

    c.JSON(http.StatusOK, h.toUserResponse(user))
}

func (h *UserHandler) DeleteAvatar(c *gin.Context) {
    userID := c.Param("id")
    pgID, _ := toPgUUID(userID)

    // Obtener usuario actual
    user, err := h.queries.GetUserByID(c, pgID)
    if err != nil {
        c.JSON(http.StatusNotFound, gin.H{"error": "user not found"})
        return
    }

    // Eliminar del storage
    if user.AvatarUrl != nil {
        h.storage.Delete(*user.AvatarUrl)
    }

    // Limpiar URL en BD
    h.queries.UpdateUserAvatar(c, database.UpdateUserAvatarParams{
        ID:        pgID,
        AvatarUrl: nil,
    })

    c.JSON(http.StatusOK, gin.H{"message": "avatar deleted"})
}
```

### Paso Adicional 5: Flutter - Subida de Avatar

```dart
Future<User> uploadAvatar(String userId, Uint8List bytes, String fileName) async {
  final formData = FormData.fromMap({
    'avatar': MultipartFile.fromBytes(bytes, filename: fileName),
  });

  final response = await _dio.post(
    '/users/$userId/profile-image',
    data: formData,
  );

  return User.fromJson(response.data);
}
```

---

## Configuración Multi-tenant

Para habilitar multi-tenant, seguir estos pasos:

### 1. Variable de Configuración

```go
// config/config.go
type Config struct {
    // ... otros campos
    MultiTenantEnabled bool `env:"MULTI_TENANT_ENABLED" envDefault:"false"`
}
```

### 2. Middleware Condicional

```go
// middleware/tenant.go
func TenantMiddleware(enabled bool) gin.HandlerFunc {
    return func(c *gin.Context) {
        if !enabled {
            c.Next()
            return
        }
        
        // Extraer tenant del JWT o header
        tenantID := c.GetHeader("X-Tenant-ID")
        if tenantID == "" {
            // Intentar desde JWT claims
            claims, _ := c.Get("claims")
            if jwtClaims, ok := claims.(jwt.MapClaims); ok {
                tenantID, _ = jwtClaims["tenant_id"].(string)
            }
        }
        
        c.Set("tenant_id", tenantID)
        c.Next()
    }
}
```

### 3. Queries Condicionales

```sql
-- name: ListUsersByTenant :many
SELECT * FROM auth.users
WHERE tenant_id = $1
ORDER BY created_at DESC
LIMIT $2 OFFSET $3;
```

---

## Mejores Prácticas

1. **Validación**: Siempre validar emails únicos antes de crear usuarios.
2. **Passwords**: Usar bcrypt con cost >= 10.
3. **Soft Delete**: Preferir desactivar usuarios en lugar de eliminarlos.
4. **Auditoría**: Considerar añadir tabla de audit logs.
5. **Rate Limiting**: Proteger endpoints de creación contra abuso.

---

## Archivos de Referencia

Para ejemplos completos, consultar los templates en:

- `templates/backend/` - Código Go completo
- `templates/frontend/` - Widgets Flutter completos
- `examples/` - Proyectos de ejemplo funcionales
