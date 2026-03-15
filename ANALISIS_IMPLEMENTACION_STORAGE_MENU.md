# Análisis: Implementación de Storage Configuration y Mejoras al Menu

## Fecha: 2026-01-15

## 1. Análisis del Schema Storage en SystemCattle

### 1.1 Tablas del Schema Storage en SystemCattle

El proyecto `systemcattle` utiliza el schema `storage` con las siguientes tablas principales:

#### **storage.storage_providers**
Catálogo de proveedores de almacenamiento disponibles:
- `provider_id`: ID único
- `provider_name`: Identificador (pocketbase, minio, supabase, aws_s3)
- `display_name`: Nombre para mostrar
- `description`: Descripción del proveedor
- `provider_type`: Tipo (database, cloud_storage, cdn)
- `is_active`: Estado activo
- `supports_collections`: Si soporta colecciones
- `supports_authentication`: Si requiere autenticación
- `supports_direct_upload`: Si soporta upload directo
- `max_file_size_mb`: Tamaño máximo de archivo
- `allowed_file_types`: Tipos de archivos permitidos
- `configuration_schema`: Schema JSON para configuración

#### **storage.storage_configurations**
Configuraciones específicas para cada proveedor:
- `config_id`: ID único
- `provider_id`: FK al proveedor
- `config_name`: Nombre de la configuración
- `is_default`: Si es configuración por defecto
- `is_active`: Estado activo
- `host`, `port`, `database_name`: Conexión
- `username`, `password_encrypted`: Credenciales
- `api_key_encrypted`, `secret_key_encrypted`, `base_url`: Para APIs cloud
- `bucket_name`, `region`, `project_id`: Configuración específica
- `additional_config`: Configuración adicional en JSON
- `module_mappings`: Mapeo de módulos a colecciones

#### **storage.module_storage_mappings**
Mapeo de módulos del sistema a colecciones:
- `mapping_id`: ID único
- `module_name`: Nombre del módulo (users, cattle, tickets)
- `collection_name`: Nombre de colección/bucket
- `config_id`: FK a configuración
- `max_file_size_mb`: Límite específico
- `allowed_file_types`: Tipos permitidos
- `auto_resize`: Redimensionar automáticamente
- `thumbnail_sizes`: Tamaños de thumbnails

### 1.2 Tablas del Schema Storage en SymTickets (Actual)

El proyecto `symticketscctv` tiene un schema `storage` diferente, enfocado en el registro de archivos:

- `storage.files`: Registros de archivos subidos
- `storage.file_processing`: Cola de procesamiento (AI, OCR)
- `storage.file_access_log`: Auditoría de accesos

**Problema**: No tiene tablas para configurar PROVEEDORES de almacenamiento.

---

## 2. Análisis del Sistema de Menú

### 2.1 Sistema de Menú en SystemCattle

El proyecto `systemcattle` utiliza:
- Tabla `auth.menu_modules` con campo `parent_id` para jerarquía
- Handler completo con CRUD y reordenamiento
- Frontend `MenuAdminTab` con vista de árbol y tabla
- Formulario `MenuModuleFormDialog` para crear/editar módulos

**Características clave:**
- Soporte completo para submódulos via `parent_id`
- Vista en árbol jerárquico
- Botón "Agregar Submódulo" en cada módulo
- Reordenamiento drag-and-drop

### 2.2 Sistema de Menú en SymTickets (Actual)

El proyecto `symticketscctv` tiene:
- Tabla `auth.menu_items` con `parent_id` y `template_id`
- Handler con CRUD básico
- Frontend con pestañas "Items de Menú" y "Plantillas"
- Sistema de plantillas para asignar menús a tenants

**Problema identificado**: En el frontend, al crear/editar un item, se puede seleccionar un `parent_id`, pero:
1. La vista muestra items principales con sus hijos
2. **PERO** no hay forma clara de agregar nuevos sub-items a un item existente
3. Falta un botón "Agregar Sub-item" en cada item de la lista

---

## 3. Plan de Implementación

### 3.1 Implementación de Storage Configuration

#### A. Nueva Migración para Tablas de Configuración Storage
Crear migración `000021_create_storage_config_tables.up.sql`:
- `storage.storage_providers`: Catálogo de proveedores
- `storage.storage_configurations`: Credenciales por proveedor
- `storage.module_storage_mappings`: Mapeo módulos-colecciones

#### B. Backend (Go)
- Crear queries SQLC en `storage.sql`
- Crear handler `storage_config_handler.go`
- Registrar rutas en `main.go`

#### C. Frontend (Flutter)
- Crear tab "Almacenamiento" en Administración Global
- Componentes: lista de proveedores, formulario de configuración

### 3.2 Mejoras al Sistema de Menú

#### A. Agregar Botón "Añadir Sub-item" en _MenuItemCard
Modificar el widget para incluir un botón que permita crear sub-items directamente.

#### B. Mejorar el Diálogo de Creación
Pre-seleccionar el `parent_id` cuando se crea desde un item específico.

---

## 4. Resumen de Cambios

| Componente | Archivo | Cambio |
|------------|---------|--------|
| DB | migrations/000021_*.sql | Tablas storage config |
| Backend | queries/storage.sql | Queries SQLC |
| Backend | handlers/storage_config_handler.go | CRUD endpoints |
| Backend | cmd/main.go | Registrar rutas |
| Frontend | menu_admin_tab.dart | Botón "Añadir Sub-item" |
| Frontend | storage_config_tab.dart | Nuevo tab de storage |
| Frontend | global_admin_page.dart | Agregar tab storage |
