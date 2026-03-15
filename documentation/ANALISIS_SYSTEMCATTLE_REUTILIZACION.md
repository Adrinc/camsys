# Análisis de Reutilización - SystemCattle → SymTickets CCTV

## 📋 Resumen Ejecutivo

Este documento analiza los módulos del proyecto **SystemCattle** que pueden ser reutilizados en el nuevo proyecto **SymTickets CCTV**, identificando componentes, servicios y estructuras que pueden adaptarse para evitar desarrollo desde cero.

## 🏗️ Arquitectura de SystemCattle

### Stack Tecnológico Identificado

**Backend:**

- **Lenguaje**: Go (Golang)
- **Framework**: Gin (HTTP web framework)
- **Base de Datos**: PostgreSQL
- **Autenticación**: JWT (JSON Web Tokens)
- **ORM**: SQL directo con `database/sql` y `sqlx`
- **Documentación API**: Swagger/OpenAPI

**Frontend Web:**

- **Framework**: Flutter Web
- **State Management**: Flutter Bloc + Provider
- **Routing**: Go Router
- **HTTP Client**: Dio
- **Local Storage**: SharedPreferences + Flutter Secure Storage

**Mobile App:**

- **Framework**: Flutter Mobile
- **State Management**: Flutter Bloc
- **HTTP Client**: Dio
- **Local Storage**: SharedPreferences + Flutter Secure Storage

**Infraestructura:**

- **Storage**: PocketBase (para multimedia)
- **Migrations**: Scripts SQL manuales
- **CORS**: Configurado en middleware

---

## 🔄 Módulos Reutilizables Identificados

### 1. Módulo de Autenticación y Autorización ✅

**Ubicación Backend:**

- `cattle_servermicro/internal/handlers/auth_handler.go`
- `cattle_servermicro/internal/services/auth_service.go`
- `cattle_servermicro/internal/repositories/auth_repository.go`
- `cattle_servermicro/internal/middleware/auth.go`

**Funcionalidades:**

- ✅ Login/Logout
- ✅ JWT Token generation y validación
- ✅ Refresh tokens
- ✅ Password reset
- ✅ Password change
- ✅ User profile management
- ✅ User verification
- ✅ User status management (active/inactive)
- ✅ User statistics
- ✅ Profile image upload/management

**Estructura de Base de Datos:**

- Schema: `auth`
- Tablas: `auth.users`, `auth.sessions`, `auth.user_roles`
- Migraciones: `database/migrations/001_create_auth_schemas.sql`

**APIs Disponibles:**

```text
POST   /api/v1/auth/login
POST   /api/v1/auth/refresh
POST   /api/v1/auth/reset-password
GET    /api/v1/auth/profile
PUT    /api/v1/auth/profile/language
GET    /api/v1/auth/users
GET    /api/v1/auth/users/stats
POST   /api/v1/auth/change-password
POST   /api/v1/auth/logout
POST   /api/v1/auth/users
PUT    /api/v1/auth/users/:id
PATCH  /api/v1/auth/users/:id/status
PATCH  /api/v1/auth/users/:id/verify
DELETE /api/v1/auth/users/:id
POST   /api/v1/auth/users/:id/reset-password
POST   /api/v1/auth/users/:id/profile-image
DELETE /api/v1/auth/users/:id/profile-image
```text

**Reutilización:**

- **100% Reutilizable** - Solo requiere ajustes menores en modelos de usuario si hay campos específicos

---

### 2. Módulo de Roles y Permisos (RBAC) ✅

**Ubicación Backend:**

- `cattle_servermicro/internal/handlers/role_handler.go`
- `cattle_servermicro/internal/handlers/permission_handler.go`
- `cattle_servermicro/internal/repositories/role_repository.go`
- `cattle_servermicro/internal/repositories/permission_repository.go`

**Funcionalidades:**

- ✅ CRUD completo de roles
- ✅ CRUD completo de permisos
- ✅ Asignación de permisos a roles
- ✅ Asignación de roles a usuarios
- ✅ Búsqueda y filtrado de roles
- ✅ Gestión de módulos del sistema
- ✅ Permisos por módulo
- ✅ Sincronización de permisos con módulos de menú

**Estructura de Base de Datos:**

- Schema: `permissions`
- Tablas: `permissions.roles`, `permissions.permissions`, `permissions.role_permissions`
- Tablas: `auth.user_roles`

**APIs Disponibles:**

```text
# Roles
GET    /api/v1/roles
GET    /api/v1/roles/with-permissions
GET    /api/v1/roles/search
POST   /api/v1/roles
GET    /api/v1/roles/:id
PUT    /api/v1/roles/:id
DELETE /api/v1/roles/:id

# Permisos
GET    /api/v1/permissions
GET    /api/v1/permissions/modules
GET    /api/v1/permissions/module/:module
GET    /api/v1/permissions/:id
POST   /api/v1/permissions
PUT    /api/v1/permissions/:id
DELETE /api/v1/permissions/:id
POST   /api/v1/permissions/sync-menu-modules

# Asignaciones
GET    /api/v1/role-permissions
GET    /api/v1/role-permissions/role/:role_id
POST   /api/v1/role-permissions/assign
POST   /api/v1/role-permissions/assign-by-name
POST   /api/v1/role-permissions/revoke
GET    /api/v1/users/:id/roles
```text

**Reutilización:**

- **100% Reutilizable** - Sistema RBAC completo y flexible

---

### 3. Módulo de Configuración del Sistema ✅

**Ubicación Backend:**

- `cattle_servermicro/internal/handlers/system_config_handler.go`
- `cattle_servermicro/internal/services/system_config_service.go`
- `cattle_servermicro/internal/repositories/system_config_repository.go`
- `cattle_servermicro/internal/models/system_config.go`

**Funcionalidades:**

- ✅ CRUD completo de configuraciones
- ✅ Configuraciones por categoría
- ✅ Bulk update de configuraciones
- ✅ Búsqueda y paginación
- ✅ Validación de claves

**Estructura de Base de Datos:**

- Tabla: `auth.system_config`
- Campos: `config_key`, `config_value`, `category`, `description`

**APIs Disponibles:**

```text
GET    /api/v1/system-config
GET    /api/v1/system-config/keys
GET    /api/v1/system-config/category?category={prefix}
GET    /api/v1/system-config/:key
POST   /api/v1/system-config
PUT    /api/v1/system-config/:key
DELETE /api/v1/system-config/:key
PATCH  /api/v1/system-config/bulk-update
```text

**Categorías de Configuración en SystemCattle:**

- `notifications.*` - Configuraciones de notificaciones
- `backup.*` - Configuraciones de respaldo
- `security.*` - Configuraciones de seguridad
- `audit.*` - Configuraciones de auditoría

**Reutilización:**

- **100% Reutilizable** - Sistema genérico de configuración muy flexible

---

### 4. Módulo de Menú Dinámico ✅

**Ubicación Backend:**

- `cattle_servermicro/internal/handlers/menu_handler.go`
- `cattle_servermicro/internal/services/menu_service.go`
- `cattle_servermicro/internal/repositories/menu_repository.go`

**Funcionalidades:**

- ✅ Menú dinámico basado en permisos del usuario
- ✅ Gestión de módulos de menú
- ✅ Configuración UI del menú (colapsado, tamaño de iconos, etc.)
- ✅ Reordenamiento de módulos
- ✅ Permisos por rol para módulos

**Estructura de Base de Datos:**

- Tablas: `auth.menu_modules`, `auth.menu_role_permissions`, `auth.menu_ui_config`

**APIs Disponibles:**

```text
GET    /api/v1/menu/current-user
GET    /api/v1/menu/ui-config
PUT    /api/v1/menu/ui-config
GET    /api/v1/menu/modules
GET    /api/v1/menu/modules/:id
POST   /api/v1/menu/modules
PUT    /api/v1/menu/modules/:id
DELETE /api/v1/menu/modules/:id
PUT    /api/v1/menu/modules/reorder
GET    /api/v1/menu/permissions/role/:role_id
```text

**Reutilización:**

- **100% Reutilizable** - Sistema de menú completamente dinámico

---

### 5. Módulo de Gestión de Temas ✅

**Ubicación Frontend (Flutter):**

- `webcattle_backend/lib/core/theme/theme_provider.dart`
- `webcattle_backend/lib/core/theme/app_theme.dart`
- `appcattlemobile/lib/features/profile/presentation/providers/theme_provider.dart`

**Funcionalidades:**

- ✅ Múltiples temas predefinidos (Verde, Azul, Morado, Naranja)
- ✅ Modo claro/oscuro
- ✅ Color primario personalizable
- ✅ Tamaño de iconos configurable
- ✅ Opacidad de iconos configurable
- ✅ Persistencia en SharedPreferences

**Reutilización:**

- **100% Reutilizable** - Solo requiere ajustar colores según branding

---

### 6. Módulo de Multimedia/Storage ✅

**Ubicación Backend:**

- `cattle_servermicro/internal/handlers/multimedia_handler.go`
- `cattle_servermicro/internal/services/multimedia_service.go`
- `cattle_servermicro/internal/interfaces/storage_adapter.go`
- `cattle_servermicro/internal/storage/`

**Funcionalidades:**

- ✅ Upload de archivos multimedia
- ✅ Gestión de storage providers (PocketBase, MinIO, S3, etc.)
- ✅ Configuración de storage por módulo
- ✅ Proxy de imágenes con seguridad
- ✅ Validación de tipos de archivo
- ✅ Gestión de configuraciones de storage

**APIs Disponibles:**

```text
POST   /api/v1/multimedia/upload
GET    /api/v1/multimedia/:id
DELETE /api/v1/multimedia/:id
GET    /api/v1/storage-providers
GET    /api/v1/storage-configurations
POST   /api/v1/storage-configurations
```text

**Reutilización:**

- **90% Reutilizable** - Sistema flexible de storage, solo requiere configuración

---

### 7. Módulo de Dashboard ✅

**Ubicación Backend:**

- `cattle_servermicro/internal/handlers/dashboard_handler.go`
- `cattle_servermicro/internal/services/dashboard_service.go`

**Funcionalidades:**

- ✅ Estadísticas generales del sistema
- ✅ Métricas personalizables
- ✅ Endpoints para datos de dashboard

**Reutilización:**

- **70% Reutilizable** - Estructura base reutilizable, métricas específicas del dominio

---

### 8. Módulo de Módulos del Sistema ✅

**Ubicación Backend:**

- `cattle_servermicro/internal/handlers/module_handler.go`
- `cattle_servermicro/internal/services/module_service.go`
- `cattle_servermicro/internal/repositories/module_repository.go`

**Funcionalidades:**

- ✅ Gestión de módulos del sistema
- ✅ Estadísticas de módulos
- ✅ Validación de existencia de módulos
- ✅ Módulos con permisos asociados

**APIs Disponibles:**

```text
GET    /api/v1/modules
GET    /api/v1/modules/summary
GET    /api/v1/modules/with-permissions
GET    /api/v1/modules/stats
GET    /api/v1/modules/:id
GET    /api/v1/modules/name/:name
GET    /api/v1/modules/:id/validate
POST   /api/v1/modules
PUT    /api/v1/modules/:id
DELETE /api/v1/modules/:id
```text

**Reutilización:**

- **100% Reutilizable** - Sistema genérico de gestión de módulos

---

## 📦 Componentes Frontend Reutilizables

### 1. Sistema de Autenticación Flutter ✅

**Ubicación:**

- `webcattle_backend/lib/features/auth/`
- `appcattlemobile/lib/features/auth/`

**Componentes:**

- ✅ Login screen
- ✅ Auth repository
- ✅ Auth service
- ✅ Token manager
- ✅ Auth guard
- ✅ Auth state management

**Reutilización:**

- **95% Reutilizable** - Solo requiere ajustar UI según diseño

---

### 2. Sistema de Configuración Flutter ✅

**Ubicación:**

- `webcattle_backend/lib/features/configuration/`

**Componentes:**

- ✅ Página de configuración
- ✅ Tabs: Usuarios, Roles, Permisos, Temas, Configuración del Sistema
- ✅ Servicios de configuración
- ✅ Providers de estado

**Reutilización:**

- **90% Reutilizable** - Estructura completa, solo ajustar contenido específico

---

### 3. Core Components Flutter ✅

**Ubicación:**

- `webcattle_backend/lib/core/`

**Componentes:**

- ✅ Theme provider
- ✅ API client (Dio)
- ✅ Token manager
- ✅ Auth guard
- ✅ Permission guard
- ✅ Logger
- ✅ Widgets comunes

**Reutilización:**

- **100% Reutilizable** - Componentes base del sistema

---

## 🗄️ Estructura de Base de Datos Reutilizable

### Schemas Identificados

1. **`auth` Schema:**
   - `users` - Usuarios del sistema
   - `sessions` - Sesiones activas
   - `user_roles` - Asignación de roles a usuarios
   - `menu_modules` - Módulos del menú
   - `menu_role_permissions` - Permisos de menú por rol
   - `menu_ui_config` - Configuración UI del menú
   - `system_config` - Configuraciones del sistema

2. **`permissions` Schema:**
   - `roles` - Roles del sistema
   - `permissions` - Permisos disponibles
   - `role_permissions` - Asignación de permisos a roles

3. **`storage` Schema:**
   - `storage_providers` - Proveedores de storage
   - `storage_configurations` - Configuraciones de storage

### Migraciones Disponibles

- `database/migrations/001_create_auth_schemas.sql` - Schema completo de autenticación
- Scripts de inicialización de datos

**Reutilización:**

- **100% Reutilizable** - Estructura base sólida, solo agregar tablas específicas del dominio

---

## 🔧 Middleware y Utilidades Reutilizables

### 1. Auth Middleware ✅

- `cattle_servermicro/internal/middleware/auth.go`
- Validación de JWT tokens
- Extracción de claims del usuario
- **100% Reutilizable**

### 2. CORS Middleware ✅

- Configurado en `main.go`
- **100% Reutilizable**

### 3. Logging Middleware ✅

- `cattle_servermicro/internal/middleware/logging.go`
- **100% Reutilizable**

---

## 📋 Plan de Reutilización Propuesto

### Fase 1: Base del Sistema (Semana 1-2)

1. **Copiar estructura base de backend:**
   - Configuración (config/)
   - Database connection (database/)
   - Middleware (middleware/)
   - Router base (router/)

2. **Migrar módulos core:**
   - Autenticación completa
   - Roles y permisos
   - Configuración del sistema
   - Menú dinámico

3. **Configurar base de datos:**
   - Ejecutar migraciones de auth y permissions
   - Adaptar schemas si es necesario

### Fase 2: Frontend Base (Semana 2-3)

1. **Copiar estructura Flutter:**
   - Core components
   - Auth module
   - Configuration module
   - Theme system

2. **Adaptar UI:**
   - Ajustar colores y branding
   - Adaptar textos y labels
   - Configurar rutas específicas

### Fase 3: Módulos Específicos (Semana 3+)

1. **Desarrollar módulos nuevos:**
   - Pólizas
   - Tickets
   - Facturación
   - Cobranza
   - Inventario

2. **Integrar con módulos reutilizados:**
   - Usar sistema de permisos
   - Integrar con menú dinámico
   - Usar sistema de configuración

---

## ⚠️ Consideraciones de Adaptación

### Cambios Necesarios

1. **Modelos de Usuario:**
   - Verificar si se requieren campos adicionales
   - Adaptar validaciones si es necesario

2. **Roles Específicos:**
   - Definir roles específicos del dominio CCTV:
     - `super_admin`
     - `admin`
     - `tecnico`
     - `cliente`
     - `facturacion`
   - Crear permisos específicos del dominio

3. **Configuraciones del Sistema:**
   - Agregar configuraciones específicas:
     - `notifications.email.tickets`
     - `billing.invoice.prefix`
     - `tickets.auto_assignment`
     - etc.

4. **Menú:**
   - Crear módulos de menú específicos:
     - Pólizas
     - Tickets
     - Facturación
     - Cobranza
     - Inventario

5. **Branding:**
   - Ajustar colores y temas
   - Actualizar logos e imágenes
   - Personalizar textos

---

## 📊 Estimación de Ahorro

### Desarrollo desde Cero vs Reutilización

| Módulo | Tiempo desde Cero | Tiempo con Reutilización | Ahorro |
|--------|-------------------|--------------------------|--------|
| Autenticación | 3-4 semanas | 1 semana | 75% |
| Roles y Permisos | 2-3 semanas | 1 semana | 66% |
| Configuración Sistema | 1-2 semanas | 3 días | 70% |
| Menú Dinámico | 2 semanas | 3 días | 80% |
| Temas | 1 semana | 2 días | 70% |
| Multimedia/Storage | 2 semanas | 1 semana | 50% |
| **TOTAL** | **11-14 semanas** | **3-4 semanas** | **~70%** |

---

## ✅ Checklist de Reutilización

### Backend

- [ ] Copiar estructura base de Go (config, database, middleware)
- [ ] Migrar módulo de autenticación
- [ ] Migrar módulo de roles y permisos
- [ ] Migrar módulo de configuración del sistema
- [ ] Migrar módulo de menú dinámico
- [ ] Migrar módulo de multimedia/storage
- [ ] Adaptar modelos según dominio CCTV
- [ ] Configurar base de datos con migraciones
- [ ] Crear roles y permisos específicos del dominio
- [ ] Configurar endpoints específicos del dominio

### Frontend Web

- [ ] Copiar estructura base Flutter
- [ ] Migrar módulo de autenticación
- [ ] Migrar módulo de configuración
- [ ] Migrar sistema de temas
- [ ] Adaptar UI según branding
- [ ] Configurar rutas específicas
- [ ] Integrar con nuevos módulos

### Mobile App

- [ ] Copiar estructura base Flutter Mobile
- [ ] Migrar módulo de autenticación
- [ ] Adaptar UI móvil
- [ ] Integrar con nuevos módulos

---

## 🚀 Próximos Pasos

1. **Revisar y aprobar módulos a reutilizar**
2. **Crear branch de desarrollo para reutilización**
3. **Copiar módulos base identificados**
4. **Adaptar según dominio CCTV**
5. **Configurar base de datos**
6. **Iniciar desarrollo de módulos específicos**

---

*Documento creado: Enero 2026*
*Versión: 1.0*
