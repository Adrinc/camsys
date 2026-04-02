# 📋 Análisis y Propuesta: Sistema de Menú Dinámico

## 🔍 Situación Actual

### Endpoint Existente

- **GET /api/v1/menu** - Obtiene menú dinámico basado en permisos

### Problema Identificado

❌ **El menú está hardcodeado en Go** (`menu.go`)
❌ **No hay tabla en la base de datos** para gestionar items del menú
❌ **No se pueden agregar/editar/eliminar opciones** sin modificar código
❌ **No es multi-tenant** (todos los tenants tienen el mismo menú)

### Código Actual

El menú se construye en la función `buildMenu()` con lógica hardcodeada:

```go
if permissions["tickets.read"] || permissions["tickets.write"] {
    menu = append(menu, MenuItem{
        ID: "tickets",
        Label: "Tickets",
        Icon: "assignment",
        // ...
    })
}
```

---

## 💡 Propuesta de Solución

### Opción 1: Sistema de Menú Persistente (RECOMENDADO) ⭐

Crear tabla `auth.menu_items` para gestionar el menú dinámicamente.

#### Ventajas Opción 1

✅ Totalmente dinámico y configurable
✅ Multi-tenant (cada tenant puede personalizar su menú)
✅ CRUD completo vía API
✅ Soporte para jerarquías (menús anidados)
✅ Control de orden y visibilidad
✅ Auditoría de cambios

#### Estructura de Tabla Propuesta

```sql
CREATE TABLE auth.menu_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID REFERENCES public.tenants(id), -- NULL = menú global
    
    -- Identificación
    code VARCHAR(50) NOT NULL, -- 'dashboard', 'tickets', 'clients'
    label VARCHAR(100) NOT NULL,
    icon VARCHAR(50),
    
    -- Navegación
    route VARCHAR(255),
    parent_id UUID REFERENCES auth.menu_items(id), -- Para submenús
    
    -- Permisos
    required_permission VARCHAR(100), -- 'tickets.read', 'users.write'
    
    -- Visualización
    display_order INT DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    is_visible BOOLEAN DEFAULT true,
    
    -- Badge (opcional)
    badge_text VARCHAR(20),
    badge_color VARCHAR(20),
    
    -- Metadata
    description TEXT,
    metadata JSONB DEFAULT '{}',
    
    -- Audit
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by UUID REFERENCES auth.users(id),
    
    CONSTRAINT uq_menu_item_code UNIQUE(tenant_id, code)
);
```

#### Endpoints Propuestos

**CRUD Completo:**

1. `GET /api/v1/menu` - Obtener menú del usuario (existente, mejorado)
2. `GET /api/v1/menu/items` - Listar todos los items (admin)
3. `GET /api/v1/menu/items/:id` - Obtener item específico
4. `POST /api/v1/menu/items` - Crear nuevo item
5. `PUT /api/v1/menu/items/:id` - Actualizar item
6. `PATCH /api/v1/menu/items/:id/toggle` - Activar/desactivar
7. `DELETE /api/v1/menu/items/:id` - Eliminar item
8. `PUT /api/v1/menu/items/reorder` - Reordenar items

---

### Opción 2: Menú Híbrido (Alternativa)

Mantener menú base en código + permitir personalización por tenant.

#### Ventajas Opción 2

✅ Menú base garantizado
✅ Personalización opcional
✅ Más simple de implementar

#### Desventajas Opción 2

❌ Menos flexible
❌ Requiere código para cambios al menú base

---

## 🎯 Recomendación

### Decisión Recomendada

Implementar Opción 1: Sistema de Menú Persistente

### Razones

1. **Escalabilidad**: Cada tenant puede tener su propio menú
2. **Flexibilidad**: Agregar/quitar opciones sin desplegar código
3. **Multi-idioma**: Fácil agregar traducciones
4. **Personalización**: Diferentes menús por rol o usuario
5. **Auditoría**: Saber quién modificó qué y cuándo

---

## 📋 Plan de Implementación

### Fase 1: Migración y Queries (30 min)

- [ ] Crear migración `000012_create_menu_items_table.up.sql`
- [ ] Crear seed con menú por defecto
- [ ] Crear queries SQL en `menu.sql`
- [ ] Ejecutar `sqlc generate`

### Fase 2: DTOs y Handlers (45 min)

- [ ] Agregar DTOs para CRUD de menú
- [ ] Crear/actualizar `MenuHandler` con nuevos endpoints
- [ ] Modificar `GetMenu()` para leer de BD

### Fase 3: Rutas y Testing (15 min)

- [ ] Registrar nuevas rutas en `main.go`
- [ ] Actualizar Swagger
- [ ] Probar endpoints

Tiempo total estimado: 1.5 horas

---

## 🔄 Migración de Datos

Al implementar, se debe:

1. Crear tabla `auth.menu_items`
2. Insertar menú actual como seed
3. Modificar `GetMenu()` para leer de BD
4. Mantener fallback al menú hardcodeado si la tabla está vacía

---

## 📊 Ejemplo de Datos

```sql
-- Dashboard (siempre visible)
INSERT INTO auth.menu_items (tenant_id, code, label, icon, route, display_order)
VALUES (NULL, 'dashboard', 'Dashboard', 'dashboard', '/dashboard', 1);

-- Tickets (requiere permiso)
INSERT INTO auth.menu_items (tenant_id, code, label, icon, route, required_permission, display_order)
VALUES (NULL, 'tickets', 'Tickets', 'assignment', '/tickets', 'tickets.read', 2);

-- Administración (menú padre)
INSERT INTO auth.menu_items (tenant_id, code, label, icon, required_permission, display_order)
VALUES (NULL, 'admin', 'Administración', 'admin_panel_settings', 'admin.read', 10);

-- Usuarios (submenú)
INSERT INTO auth.menu_items (tenant_id, code, label, icon, route, parent_id, required_permission)
VALUES (NULL, 'users', 'Usuarios', 'people', '/admin/users', 
        (SELECT id FROM auth.menu_items WHERE code = 'admin'), 'users.read');
```

---

## ❓ Decisión Requerida

¿Quieres que proceda con la **Opción 1** (Sistema de Menú Persistente)?

Si es así, implementaré:

1. ✅ Migración de tabla
2. ✅ Queries SQL
3. ✅ Endpoints CRUD
4. ✅ Seed con menú actual

¿Procedemos? 🚀
