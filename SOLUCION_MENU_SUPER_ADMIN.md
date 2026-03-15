# Solución: Rol super_admin no muestra todas las opciones de menú

## Problema Identificado

El rol `super_admin` no mostraba todas las opciones del menú lateral porque:

1. **Permisos faltantes**: Los items de menú requerían permisos que no existían en la tabla `auth.permissions`
2. **Filtrado por permisos**: El backend filtra los items de menú basándose en los permisos del usuario (función `buildMenuFromDB` en `menu_handler.go`)
3. **Permisos requeridos vs disponibles**: Los items de menú requerían permisos como:
   - `admin.read`
   - `billing.read`
   - `reports.read`
   - `tenants.read`
   - `configuration.read`
   - `storage.read`
   - `ai_models.read`

   Pero estos permisos **no existían** en la base de datos.

## Solución Implementada

### 1. Migración 000026: Agregar permisos faltantes

Se creó la migración `000026_add_missing_menu_permissions` que:

- **Agrega los permisos faltantes** con sus variantes de scope (`all` y `own`):
  - `admin.read`, `admin:read:all`, `admin:read:own`
  - `billing.read`, `billing:read:all`, `billing:read:own`
  - `reports.read`, `reports:read:all`, `reports:read:own`
  - `tenants.read`
  - `configuration.read`, `configuration:read:all`, `configuration:read:own`
  - `storage.read`, `storage:read:all`, `storage:read:own`
  - `ai_models.read`, `ai_models:read:all`, `ai_models:read:own`

- **Asigna automáticamente** estos permisos a los roles:
  - `super_admin`: Recibe todos los permisos con scope `all`
  - `tenant_admin`: Recibe todos los permisos con scope `own`

### 2. Actualización del script de migraciones

Se actualizó `scripts/migrate.sh` para:

- Buscar el archivo `.env` en `cctv_server/.env` (ubicación correcta)
- Soportar tanto variables `DATABASE_*` como `DB_*` para compatibilidad
- Usar la ruta correcta de migraciones: `cctv_server/internal/database/migrations`

## Archivos Modificados

1. **Nueva migración**:
   - `/cctv_server/internal/database/migrations/000026_add_missing_menu_permissions.up.sql`
   - `/cctv_server/internal/database/migrations/000026_add_missing_menu_permissions.down.sql`

2. **Script actualizado**:
   - `/scripts/migrate.sh`

## Resultado

Después de ejecutar `make migrate-up`, el rol `super_admin` ahora tiene todos los permisos necesarios para ver todas las opciones del menú lateral, incluyendo:

- Dashboard
- Tickets
- Clientes
- Inventario
- Pólizas
- Facturación (con submenús)
- Reportes (con submenús)
- Administración (con submenús: Usuarios, Roles, Configuración, Tenants)
- Configuración del Sistema
- Almacenamiento
- Modelos de IA

## Verificación

Para verificar que los permisos se asignaron correctamente, puedes ejecutar:

```sql
-- Ver permisos del rol super_admin
SELECT p.code, p.description, p.scope
FROM auth.permissions p
INNER JOIN auth.role_permissions rp ON p.id = rp.permission_id
INNER JOIN auth.roles r ON rp.role_id = r.id
WHERE r.name = 'super_admin'
ORDER BY p.module, p.code;

-- Contar permisos por rol
SELECT r.name, COUNT(rp.permission_id) as total_permisos
FROM auth.roles r
LEFT JOIN auth.role_permissions rp ON r.id = rp.role_id
GROUP BY r.name
ORDER BY r.name;
```

## Notas Técnicas

- El sistema de menú dinámico filtra items basándose en el campo `required_permission` de cada item
- Si un usuario no tiene el permiso requerido, el item no se muestra en el menú
- El rol `super_admin` debe tener todos los permisos con scope `all` para acceso completo
- La migración es reversible con `make migrate-down`
