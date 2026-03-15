# Plan de Implementación - Endpoints de Configuración

## 📋 Objetivo
Crear endpoints para gestionar menú dinámico, permisos completos, temas y configuración del sistema.

## 🎯 Endpoints a Implementar

### 1. Permisos (Extensión)
**Ya tenemos** en roles.go, pero agregar:
- `GET /api/v1/permissions` - Listar todos los permisos disponibles
- `POST /api/v1/permissions` - Crear nuevo permiso (solo admin)

### 2. Menú Dinámico
**Nuevo módulo: menu.go**
- `GET /api/v1/menu` - Obtener menú basado en permisos del usuario
  - Retorna estructura jerárquica de menú
  - Filtra opciones según permisos
  - Incluye iconos, rutas, badges

### 3. Configuración del Tenant
**Nuevo módulo: settings.go**
- `GET /api/v1/settings` - Obtener configuración del tenant
- `PUT /api/v1/settings` - Actualizar configuración
  - Temas (colores, logo)
  - Límites (usuarios, clientes)
  - Preferencias del sistema

### 4. Temas
**Parte de settings, estructura JSON:**
```json
{
  "theme": {
    "primary_color": "#1976D2",
    "secondary_color": "#424242",
    "logo_url": "https://...",
    "dark_mode": false,
    "sidebar_color": "#FFFFFF"
  },
  "features": {
    "enable_notifications": true,
    "enable_reports": true,
    "enable_exports": true
  },
  "preferences": {
    "timezone": "America/Mexico_City",
    "date_format": "DD/MM/YYYY",
    "language": "es"
  }
}
```

## 📁 Archivos a Crear/Modificar

### Crear:
1. **handlers/permissions.go** - Handler completo de permisos
2. **handlers/menu.go** - Generador de menú dinámico
3. **handlers/settings.go** - Configuración del tenant
4. **database/queries/permissions.sql** - Queries de permisos
5. **database/queries/tenants.sql** - Queries de configuración

### Modificar:
1. **handlers/dtos.go** - Agregar DTOs para menu y settings
2. **cmd/main.go** - Registrar nuevas rutas

## 🔧 Estructura del Menú Dinámico

```go
type MenuItem struct {
    ID          string      `json:"id"`
    Label       string      `json:"label"`
    Icon        string      `json:"icon"`
    Route       string      `json:"route,omitempty"`
    Permission  string      `json:"permission,omitempty"`
    Badge       *Badge      `json:"badge,omitempty"`
    Children    []MenuItem  `json:"children,omitempty"`
    Order       int         `json:"order"`
}

type MenuResponse struct {
    Items       []MenuItem  `json:"items"`
    UserInfo    UserInfo    `json:"user_info"`
}
```

## 🎨 Ejemplo de Menú Generado

```json
{
  "items": [
    {
      "id": "dashboard",
      "label": "Dashboard",
      "icon": "dashboard",
      "route": "/dashboard",
      "order": 1
    },
    {
      "id": "tickets",
      "label": "Tickets",
      "icon": "assignment",
      "permission": "tickets.read",
      "route": "/tickets",
      "badge": {
        "value": "5",
        "color": "error"
      },
      "order": 2
    },
    {
      "id": "admin",
      "label": "Administración",
      "icon": "settings",
      "permission": "admin.read",
      "order": 10,
      "children": [
        {
          "id": "users",
          "label": "Usuarios",
          "icon": "people",
          "route": "/admin/users",
          "permission": "users.read"
        },
        {
          "id": "roles",
          "label": "Roles",
          "icon": "security",
          "route": "/admin/roles",
          "permission": "roles.read"
        }
      ]
    }
  ],
  "user_info": {
    "name": "Admin Sistema",
    "email": "admin@demo.com",
    "avatar": null,
    "role": "Administrador"
  }
}
```

## ✅ Checklist de Implementación

- [ ] Crear queries SQL para permisos
- [ ] Crear queries SQL para tenants/settings
- [ ] Ejecutar sqlc generate
- [ ] Crear handlers/permissions.go
- [ ] Crear handlers/menu.go
- [ ] Crear handlers/settings.go
- [ ] Agregar DTOs en dtos.go
- [ ] Registrar rutas en main.go
- [ ] Compilar y probar
- [ ] Actualizar Swagger
- [ ] Crear datos de prueba para menú

## 🚀 Prioridad de Implementación

1. **Permisos** (más simple, base para menús)
2. **Settings** (configuración del tenant)
3. **Menú Dinámico** (depende de permisos)

---

¿Procedemos con la implementación?
