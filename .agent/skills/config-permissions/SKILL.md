---
name: config-permissions
description: Skill para implementar módulo de administración de Permisos granulares
---

# Skill: config-permissions

## Propósito

Este skill genera un módulo de administración de **Permisos granulares** para control de acceso avanzado. Complementa a `config-roles` con gestión detallada de permisos por módulo.

---

## Cuándo Usar Este Skill

Usa este skill cuando necesites:

- Crear/eliminar permisos dinámicamente
- UI dedicada para gestión de permisos
- Permisos por módulo con agrupación visual
- Permisos personalizados por tenant

> **Nota**: Si solo necesitas permisos predefinidos, `config-roles` variante full es suficiente.

---

## Estructura de Archivos a Crear

```text
proyecto/
├── backend/
│   ├── internal/
│   │   ├── database/
│   │   │   └── queries/
│   │   │       └── permissions.sql
│   │   └── handlers/
│   │       └── permissions.go
│   └── migrations/
│       └── 000003_create_permissions.up.sql
└── frontend/
    └── lib/
        └── features/
            └── permissions/
                ├── data/
                │   ├── models/
                │   │   └── permission_model.dart
                │   └── datasources/
                │       └── permission_datasource.dart
                ├── services/
                │   └── permission_service.dart
                └── presentation/
                    └── widgets/
                        └── permission_management_tab.dart
```

---

## Paso 1: Schema de Base de Datos

```sql
CREATE TABLE auth.permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Código único del permiso (ej: "users:read:all")
    code VARCHAR(100) NOT NULL UNIQUE,
    
    -- Descripción legible
    description TEXT,
    
    -- Módulo al que pertenece
    module VARCHAR(50) NOT NULL,
    
    -- Acción (read, create, update, delete, etc.)
    action VARCHAR(50) NOT NULL,
    
    -- Scope opcional (all, own, team)
    scope VARCHAR(50),
    
    -- Si es un permiso del sistema (no eliminable)
    is_system BOOLEAN DEFAULT false,
    
    -- Para ordenamiento
    display_order INT DEFAULT 0,
    
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Índices
CREATE INDEX idx_permissions_module ON auth.permissions(module);
CREATE INDEX idx_permissions_code ON auth.permissions(code);
CREATE INDEX idx_permissions_action ON auth.permissions(action);

-- Tabla de módulos (opcional, para UI)
CREATE TABLE auth.permission_modules (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    icon VARCHAR(50),
    display_order INT DEFAULT 0
);

-- Datos iniciales de módulos
INSERT INTO auth.permission_modules (code, name, icon, display_order) VALUES
    ('users', 'Usuarios', 'people', 10),
    ('roles', 'Roles', 'shield', 20),
    ('tenants', 'Empresas', 'business', 30),
    ('settings', 'Configuración', 'settings', 40),
    ('dashboard', 'Dashboard', 'dashboard', 50),
    ('reports', 'Reportes', 'assessment', 60)
ON CONFLICT (code) DO NOTHING;

-- Permisos base del sistema
INSERT INTO auth.permissions (code, description, module, action, scope, is_system) VALUES
    -- Usuarios
    ('users:read:own', 'Ver su propio perfil', 'users', 'read', 'own', true),
    ('users:read:all', 'Ver todos los usuarios', 'users', 'read', 'all', true),
    ('users:create', 'Crear usuarios', 'users', 'create', null, true),
    ('users:update:own', 'Editar su propio perfil', 'users', 'update', 'own', true),
    ('users:update:all', 'Editar cualquier usuario', 'users', 'update', 'all', true),
    ('users:delete', 'Eliminar usuarios', 'users', 'delete', null, true),
    
    -- Roles
    ('roles:read', 'Ver roles', 'roles', 'read', null, true),
    ('roles:create', 'Crear roles', 'roles', 'create', null, true),
    ('roles:update', 'Editar roles', 'roles', 'update', null, true),
    ('roles:delete', 'Eliminar roles', 'roles', 'delete', null, true),
    ('roles:assign', 'Asignar roles a usuarios', 'roles', 'assign', null, true),
    
    -- Configuración
    ('settings:read', 'Ver configuración', 'settings', 'read', null, true),
    ('settings:update', 'Actualizar configuración', 'settings', 'update', null, true),
    
    -- Dashboard
    ('dashboard:view', 'Ver dashboard', 'dashboard', 'view', null, true),
    ('dashboard:export', 'Exportar datos', 'dashboard', 'export', null, true)
ON CONFLICT (code) DO NOTHING;
```

---

## Paso 2: Queries SQL (sqlc)

```sql
-- name: ListAllPermissions :many
SELECT * FROM auth.permissions
ORDER BY module, display_order, code;

-- name: ListPermissionsByModule :many
SELECT * FROM auth.permissions
WHERE module = $1
ORDER BY display_order, code;

-- name: GetPermissionByID :one
SELECT * FROM auth.permissions WHERE id = $1;

-- name: GetPermissionByCode :one
SELECT * FROM auth.permissions WHERE code = $1;

-- name: CreatePermission :one
INSERT INTO auth.permissions (code, description, module, action, scope, is_system, display_order)
VALUES ($1, $2, $3, $4, $5, $6, $7)
RETURNING *;

-- name: UpdatePermission :one
UPDATE auth.permissions
SET description = $2,
    module = $3,
    action = $4,
    scope = $5,
    display_order = $6
WHERE id = $1 AND is_system = false
RETURNING *;

-- name: DeletePermission :exec
DELETE FROM auth.permissions
WHERE id = $1 AND is_system = false;

-- name: ListPermissionModules :many
SELECT * FROM auth.permission_modules
ORDER BY display_order;

-- name: GetPermissionsGroupedByModule :many
SELECT 
    module,
    json_agg(
        json_build_object(
            'id', id,
            'code', code,
            'description', description,
            'action', action,
            'scope', scope,
            'is_system', is_system
        ) ORDER BY display_order, code
    ) as permissions
FROM auth.permissions
GROUP BY module
ORDER BY module;

-- name: SearchPermissions :many
SELECT * FROM auth.permissions
WHERE code ILIKE $1 OR description ILIKE $1
ORDER BY module, code
LIMIT $2;

-- name: CountPermissions :one
SELECT COUNT(*) as total FROM auth.permissions;

-- name: CountPermissionsByModule :many
SELECT module, COUNT(*) as count
FROM auth.permissions
GROUP BY module
ORDER BY count DESC;
```

---

## Paso 3: Handler Go (Backend)

### Endpoints REST

| Método | Ruta                  | Descripción                   |
|--------|-----------------------|-------------------------------|
| GET    | /permissions          | Listar todos los permisos     |
| GET    | /permissions/grouped  | Permisos agrupados por módulo |
| GET    | /permissions/modules  | Listar módulos                |
| GET    | /permissions/:id      | Obtener permiso por ID        |
| POST   | /permissions          | Crear nuevo permiso           |
| PUT    | /permissions/:id      | Actualizar permiso            |
| DELETE | /permissions/:id      | Eliminar permiso              |
| GET    | /permissions/search   | Buscar permisos               |

### Código del Handler

```go
type PermissionsHandler struct {
    db      *pgxpool.Pool
    queries *database.Queries
}

func NewPermissionsHandler(db *pgxpool.Pool, queries *database.Queries) *PermissionsHandler {
    return &PermissionsHandler{db: db, queries: queries}
}

func (h *PermissionsHandler) ListPermissions(c *gin.Context) {
    permissions, err := h.queries.ListAllPermissions(c)
    if err != nil {
        c.JSON(500, gin.H{"error": "failed to list permissions"})
        return
    }
    c.JSON(200, permissions)
}

func (h *PermissionsHandler) GetPermissionsGrouped(c *gin.Context) {
    grouped, err := h.queries.GetPermissionsGroupedByModule(c)
    if err != nil {
        c.JSON(500, gin.H{"error": "failed to get grouped permissions"})
        return
    }
    c.JSON(200, grouped)
}

func (h *PermissionsHandler) CreatePermission(c *gin.Context) {
    var req CreatePermissionRequest
    if err := c.ShouldBindJSON(&req); err != nil {
        c.JSON(400, gin.H{"error": err.Error()})
        return
    }
    
    // Construir código automáticamente si no se provee
    code := req.Code
    if code == "" {
        code = fmt.Sprintf("%s:%s", req.Module, req.Action)
        if req.Scope != "" {
            code = fmt.Sprintf("%s:%s", code, req.Scope)
        }
    }
    
    permission, err := h.queries.CreatePermission(c, database.CreatePermissionParams{
        Code:        code,
        Description: req.Description,
        Module:      req.Module,
        Action:      req.Action,
        Scope:       toOptionalString(req.Scope),
        IsSystem:    false,
        DisplayOrder: int32(req.DisplayOrder),
    })
    
    if err != nil {
        if strings.Contains(err.Error(), "duplicate") {
            c.JSON(409, gin.H{"error": "permission code already exists"})
            return
        }
        c.JSON(500, gin.H{"error": "failed to create permission"})
        return
    }
    
    c.JSON(201, permission)
}

func (h *PermissionsHandler) DeletePermission(c *gin.Context) {
    id := c.Param("id")
    pgID, _ := toPgUUID(id)
    
    // Verificar que no sea del sistema
    permission, err := h.queries.GetPermissionByID(c, pgID)
    if err != nil {
        c.JSON(404, gin.H{"error": "permission not found"})
        return
    }
    
    if permission.IsSystem {
        c.JSON(403, gin.H{"error": "cannot delete system permission"})
        return
    }
    
    if err := h.queries.DeletePermission(c, pgID); err != nil {
        c.JSON(500, gin.H{"error": "failed to delete permission"})
        return
    }
    
    c.JSON(200, gin.H{"message": "permission deleted"})
}
```

---

## Paso 4: DTOs (Go)

```go
type CreatePermissionRequest struct {
    Code         string `json:"code,omitempty"`
    Description  string `json:"description" binding:"required"`
    Module       string `json:"module" binding:"required"`
    Action       string `json:"action" binding:"required"`
    Scope        string `json:"scope,omitempty"`
    DisplayOrder int    `json:"display_order,omitempty"`
}

type UpdatePermissionRequest struct {
    Description  string `json:"description" binding:"required"`
    Module       string `json:"module" binding:"required"`
    Action       string `json:"action" binding:"required"`
    Scope        string `json:"scope,omitempty"`
    DisplayOrder int    `json:"display_order,omitempty"`
}

type PermissionResponse struct {
    ID           string  `json:"id"`
    Code         string  `json:"code"`
    Description  string  `json:"description,omitempty"`
    Module       string  `json:"module"`
    Action       string  `json:"action"`
    Scope        *string `json:"scope,omitempty"`
    IsSystem     bool    `json:"is_system"`
    DisplayOrder int     `json:"display_order"`
}

type PermissionGroupResponse struct {
    Module      string               `json:"module"`
    Permissions []PermissionResponse `json:"permissions"`
}
```

---

## Paso 5: Modelo Flutter

```dart
class Permission {
  final String id;
  final String code;
  final String? description;
  final String module;
  final String action;
  final String? scope;
  final bool isSystem;
  final int displayOrder;

  Permission({
    required this.id,
    required this.code,
    this.description,
    required this.module,
    required this.action,
    this.scope,
    this.isSystem = false,
    this.displayOrder = 0,
  });

  /// Nombre legible del permiso
  String get displayName {
    if (description != null && description!.isNotEmpty) {
      return description!;
    }
    return code.replaceAll(':', ' › ').replaceAll('_', ' ');
  }

  /// Ícono por acción
  IconData get actionIcon {
    switch (action) {
      case 'read': return Icons.visibility;
      case 'create': return Icons.add;
      case 'update': return Icons.edit;
      case 'delete': return Icons.delete;
      case 'assign': return Icons.person_add;
      case 'export': return Icons.download;
      default: return Icons.check;
    }
  }

  /// Color por acción
  Color get actionColor {
    switch (action) {
      case 'read': return Colors.blue;
      case 'create': return Colors.green;
      case 'update': return Colors.orange;
      case 'delete': return Colors.red;
      default: return Colors.grey;
    }
  }

  factory Permission.fromJson(Map<String, dynamic> json) => Permission(
    id: json['id'],
    code: json['code'],
    description: json['description'],
    module: json['module'],
    action: json['action'],
    scope: json['scope'],
    isSystem: json['is_system'] ?? false,
    displayOrder: json['display_order'] ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'description': description,
    'module': module,
    'action': action,
    'scope': scope,
    'is_system': isSystem,
    'display_order': displayOrder,
  };
}

class PermissionModule {
  final String code;
  final String name;
  final String? description;
  final String? icon;
  final List<Permission> permissions;

  PermissionModule({
    required this.code,
    required this.name,
    this.description,
    this.icon,
    this.permissions = const [],
  });
}
```

---

## Paso 6: Widget de Gestión Flutter

### Características

- Vista en acordeón por módulo
- Chips de acciones con colores
- Badges de "Sistema" para permisos no eliminables
- Botón de crear permiso personalizado
- Búsqueda global
- Dialog de creación con:
  - Selector de módulo
  - Selector de acción
  - Campo de scope opcional
  - Preview del código generado

---

## Convención de Códigos de Permiso

```text
{módulo}:{acción}[:{scope}]

Módulos: users, roles, tenants, settings, dashboard, reports, etc.
Acciones: read, create, update, delete, assign, export, view, manage
Scopes: own, all, team (opcional)

Ejemplos:
- users:read:own      → Leer solo perfil propio
- users:read:all      → Leer todos los usuarios
- roles:assign        → Asignar roles
- reports:export      → Exportar reportes
- settings:manage     → Gestionar configuración
```

---

## Integración con config-roles

Este skill se complementa con `config-roles`:

1. **config-roles** gestiona qué permisos tiene cada rol
2. **config-permissions** gestiona el catálogo de permisos disponibles

```dart
// En role_permissions_dialog.dart
final allPermissions = await permissionService.getPermissionsGrouped();
final rolePermissions = await roleService.getRolePermissions(roleId);

// Mostrar checkboxes agrupados por módulo
```
