---
name: config-roles
description: Skill para implementar módulo de administración de Roles del sistema
---

# Skill: config-roles

## Propósito

Este skill genera un módulo completo de administración de **Roles** para control de acceso basado en roles (RBAC). Incluye CRUD de roles, asignación de permisos y roles del sistema.

---

## Variantes Disponibles

| Variante  | Descripción                                    |
|-----------|------------------------------------------------|
| **basic** | Solo CRUD de roles simple                      |
| **full**  | CRUD + permisos + roles del sistema + herencia |

---

## Prerrequisitos

### Backend (Go)

- PostgreSQL con extensión UUID
- Gin framework
- sqlc para generación de código
- Sistema de autenticación funcionando

### Frontend (Flutter)

- Dio para HTTP
- Provider o Bloc para estado

---

## Estructura de Archivos a Crear

```text
proyecto/
├── backend/
│   ├── internal/
│   │   ├── database/
│   │   │   └── queries/
│   │   │       └── roles.sql
│   │   └── handlers/
│   │       └── roles.go
│   └── migrations/
│       ├── 000002_create_roles.up.sql
│       └── 000003_create_permissions.up.sql
└── frontend/
    └── lib/
        └── features/
            └── roles/
                ├── data/
                │   ├── models/
                │   │   └── role_model.dart
                │   └── datasources/
                │       └── role_datasource.dart
                ├── services/
                │   └── role_service.dart
                └── presentation/
                    └── widgets/
                        ├── role_management_tab.dart
                        └── role_permissions_dialog.dart
```

---

## Paso 1: Schema de Base de Datos

### Tabla de Roles

```sql
CREATE TABLE auth.roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    -- Para multi-tenant (opcional)
    tenant_id UUID REFERENCES public.tenants(id),
    
    name VARCHAR(100) NOT NULL,
    description TEXT,
    
    -- Roles del sistema no se pueden eliminar/modificar
    is_system BOOLEAN DEFAULT false,
    
    -- Orden de prioridad (mayor = más privilegios)
    priority INT DEFAULT 0,
    
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    
    -- Constraint: nombre único por tenant
    CONSTRAINT roles_tenant_name_unique UNIQUE (tenant_id, name)
);

CREATE INDEX idx_roles_tenant ON auth.roles(tenant_id);
CREATE INDEX idx_roles_system ON auth.roles(is_system);
```

### Tabla de Permisos (Variante full)

```sql
CREATE TABLE auth.permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    module VARCHAR(50) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_permissions_module ON auth.permissions(module);
CREATE INDEX idx_permissions_code ON auth.permissions(code);
```

### Tabla N:N Roles-Permisos

```sql
CREATE TABLE auth.role_permissions (
    role_id UUID REFERENCES auth.roles(id) ON DELETE CASCADE,
    permission_id UUID REFERENCES auth.permissions(id) ON DELETE CASCADE,
    assigned_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (role_id, permission_id)
);
```

### Datos Iniciales

```sql
-- Roles del sistema
INSERT INTO auth.roles (name, description, is_system, priority) VALUES
    ('super_admin', 'Administrador del sistema con acceso total', true, 1000),
    ('admin', 'Administrador de tenant', true, 500),
    ('manager', 'Gerente/Supervisor', true, 300),
    ('user', 'Usuario estándar', true, 100),
    ('viewer', 'Solo lectura', true, 50)
ON CONFLICT DO NOTHING;

-- Permisos básicos por módulo
INSERT INTO auth.permissions (code, description, module) VALUES
    -- Usuarios
    ('users:read', 'Ver usuarios', 'users'),
    ('users:create', 'Crear usuarios', 'users'),
    ('users:update', 'Actualizar usuarios', 'users'),
    ('users:delete', 'Eliminar usuarios', 'users'),
    
    -- Roles
    ('roles:read', 'Ver roles', 'roles'),
    ('roles:create', 'Crear roles', 'roles'),
    ('roles:update', 'Actualizar roles', 'roles'),
    ('roles:delete', 'Eliminar roles', 'roles'),
    ('roles:assign', 'Asignar roles', 'roles'),
    
    -- Configuración
    ('settings:read', 'Ver configuración', 'settings'),
    ('settings:update', 'Actualizar configuración', 'settings'),
    
    -- Dashboard
    ('dashboard:view', 'Ver dashboard', 'dashboard'),
    ('dashboard:export', 'Exportar datos', 'dashboard')
ON CONFLICT (code) DO NOTHING;
```

---

## Paso 2: Queries SQL (sqlc)

```sql
-- name: ListRoles :many
SELECT r.*,
    (SELECT COUNT(*) FROM auth.user_roles ur WHERE ur.role_id = r.id) as user_count,
    (SELECT COUNT(*) FROM auth.role_permissions rp WHERE rp.role_id = r.id) as permission_count
FROM auth.roles r
WHERE ($1::uuid IS NULL OR r.tenant_id = $1)
ORDER BY r.priority DESC, r.name;

-- name: GetRoleByID :one
SELECT * FROM auth.roles WHERE id = $1;

-- name: GetRoleByName :one
SELECT * FROM auth.roles 
WHERE name = $1 
    AND ($2::uuid IS NULL OR tenant_id = $2);

-- name: CreateRole :one
INSERT INTO auth.roles (tenant_id, name, description, is_system, priority)
VALUES ($1, $2, $3, $4, $5)
RETURNING *;

-- name: UpdateRole :one
UPDATE auth.roles
SET name = $2,
    description = $3,
    priority = $4,
    updated_at = CURRENT_TIMESTAMP
WHERE id = $1 AND is_system = false
RETURNING *;

-- name: DeleteRole :exec
DELETE FROM auth.roles
WHERE id = $1 AND is_system = false;

-- name: GetRolePermissions :many
SELECT p.*
FROM auth.permissions p
    INNER JOIN auth.role_permissions rp ON p.id = rp.permission_id
WHERE rp.role_id = $1
ORDER BY p.module, p.code;

-- name: AssignPermissionToRole :exec
INSERT INTO auth.role_permissions (role_id, permission_id)
VALUES ($1, $2)
ON CONFLICT DO NOTHING;

-- name: RemovePermissionFromRole :exec
DELETE FROM auth.role_permissions
WHERE role_id = $1 AND permission_id = $2;

-- name: SyncRolePermissions :exec
-- Elimina permisos no incluidos en la lista
DELETE FROM auth.role_permissions
WHERE role_id = $1
    AND permission_id NOT IN (SELECT unnest($2::uuid[]));

-- name: ListAllPermissions :many
SELECT * FROM auth.permissions
ORDER BY module, code;

-- name: ListPermissionsByModule :many
SELECT * FROM auth.permissions
WHERE module = $1
ORDER BY code;

-- name: CreatePermission :one
INSERT INTO auth.permissions (code, description, module)
VALUES ($1, $2, $3)
RETURNING *;

-- name: CountRoles :one
SELECT COUNT(*) as total FROM auth.roles
WHERE ($1::uuid IS NULL OR tenant_id = $1);

-- name: GetRoleUsageStats :many
SELECT r.id, r.name,
    COUNT(ur.user_id) as user_count
FROM auth.roles r
    LEFT JOIN auth.user_roles ur ON r.id = ur.role_id
GROUP BY r.id, r.name
ORDER BY user_count DESC;
```

---

## Paso 3: Handler Go (Backend)

### Endpoints REST

| Método | Ruta                           | Descripción                 |
|--------|--------------------------------|-----------------------------|
| GET    | /roles                         | Listar todos los roles      |
| GET    | /roles/:id                     | Obtener rol por ID          |
| POST   | /roles                         | Crear nuevo rol             |
| PUT    | /roles/:id                     | Actualizar rol              |
| DELETE | /roles/:id                     | Eliminar rol                |
| GET    | /roles/:id/permissions         | Obtener permisos del rol    |
| POST   | /roles/:id/permissions         | Asignar permiso             |
| DELETE | /roles/:id/permissions/:permId | Remover permiso             |
| PUT    | /roles/:id/permissions         | Sincronizar permisos        |
| GET    | /permissions                   | Listar todos los permisos   |
| POST   | /permissions                   | Crear permiso               |

### Registro de Rutas

```go
roleHandler := handlers.NewRoleHandler(db, queries)

roles := v1.Group("/roles")
{
    roles.GET("", roleHandler.ListRoles)
    roles.GET("/:id", roleHandler.GetRole)
    roles.POST("", roleHandler.CreateRole)
    roles.PUT("/:id", roleHandler.UpdateRole)
    roles.DELETE("/:id", roleHandler.DeleteRole)
    roles.GET("/:id/permissions", roleHandler.GetRolePermissions)
    roles.POST("/:id/permissions", roleHandler.AssignPermission)
    roles.DELETE("/:id/permissions/:permId", roleHandler.RemovePermission)
    roles.PUT("/:id/permissions", roleHandler.SyncPermissions)
}

permissions := v1.Group("/permissions")
{
    permissions.GET("", roleHandler.ListAllPermissions)
    permissions.POST("", roleHandler.CreatePermission)
}
```

---

## Paso 4: DTOs (Go)

```go
type CreateRoleRequest struct {
    Name        string `json:"name" binding:"required"`
    Description string `json:"description,omitempty"`
    IsSystem    bool   `json:"is_system,omitempty"`
    Priority    int    `json:"priority,omitempty"`
}

type UpdateRoleRequest struct {
    Name        string `json:"name" binding:"required"`
    Description string `json:"description,omitempty"`
    Priority    int    `json:"priority,omitempty"`
}

type RoleResponse struct {
    ID              string `json:"id"`
    TenantID        string `json:"tenant_id,omitempty"`
    Name            string `json:"name"`
    Description     string `json:"description,omitempty"`
    IsSystem        bool   `json:"is_system"`
    Priority        int    `json:"priority"`
    UserCount       int64  `json:"user_count,omitempty"`
    PermissionCount int64  `json:"permission_count,omitempty"`
    CreatedAt       string `json:"created_at"`
}

type PermissionResponse struct {
    ID          string `json:"id"`
    Code        string `json:"code"`
    Description string `json:"description,omitempty"`
    Module      string `json:"module"`
}

type AssignPermissionRequest struct {
    PermissionID string `json:"permission_id" binding:"required"`
}

type SyncPermissionsRequest struct {
    PermissionIDs []string `json:"permission_ids" binding:"required"`
}

type CreatePermissionRequest struct {
    Code        string `json:"code" binding:"required"`
    Description string `json:"description,omitempty"`
    Module      string `json:"module" binding:"required"`
}
```

---

## Paso 5: Modelo Flutter

```dart
class Role {
  final String id;
  final String? tenantId;
  final String name;
  final String? description;
  final bool isSystem;
  final int priority;
  final int? userCount;
  final int? permissionCount;
  final String createdAt;
  final List<Permission>? permissions;

  // constructor, fromJson, toJson...
}

class Permission {
  final String id;
  final String code;
  final String? description;
  final String module;
  
  // Helpers
  String get displayName => code.replaceAll(':', ' › ').replaceAll('_', ' ');
  
  // constructor, fromJson, toJson...
}
```

---

## Paso 6: Widget de Gestión Flutter

### Características

- Lista de roles con badges de sistema
- Contador de usuarios y permisos por rol
- Dialogo de edición con:
  - Campos básicos (nombre, descripción)
  - Selector de prioridad
  - Checkbox para rol de sistema (solo crear)
- Panel de permisos:
  - Agrupados por módulo
  - Toggle para asignar/remover
  - Búsqueda de permisos
- Protección de roles del sistema

---

## Consideraciones de Seguridad

1. **Roles del Sistema**: No se pueden eliminar ni modificar (excepto permisos)
2. **Prioridad**: Un usuario no puede asignar roles de mayor prioridad
3. **Super Admin**: Siempre tiene todos los permisos
4. **Auditoría**: Registrar cambios en roles y permisos

---

## Middleware de Autorización

```go
// Verificar permiso específico
func RequirePermission(permission string) gin.HandlerFunc {
    return func(c *gin.Context) {
        userID := middleware.GetUserID(c)
        
        hasPermission, err := queries.HasPermission(c, database.HasPermissionParams{
            UserID:     userID,
            Permission: permission,
        })
        
        if err != nil || !hasPermission {
            c.AbortWithStatusJSON(403, gin.H{"error": "forbidden"})
            return
        }
        
        c.Next()
    }
}

// Uso:
roles.POST("", RequirePermission("roles:create"), roleHandler.CreateRole)
```

---

## Formato de Permisos Recomendado

```text
modulo:accion[:scope]

Ejemplos:
- users:read          → Leer usuarios (del tenant)
- users:read:all      → Leer todos los usuarios (global)
- users:create        → Crear usuarios
- dashboard:export    → Exportar dashboard
- settings:update     → Actualizar configuración
```

---

## Archivos de Template Incluidos

- `templates/backend/roles_handler.go.tmpl`
- `templates/backend/roles_queries.sql.tmpl`
- `templates/frontend/role_model.dart.tmpl`
- `templates/frontend/role_datasource.dart.tmpl`
- `templates/frontend/role_service.dart.tmpl`
- `templates/frontend/role_management_tab.dart.tmpl`
- `templates/frontend/role_permissions_dialog.dart.tmpl`
