# 🎯 Alineación: Estructura Multi-Tenant con tenant_id

## ✅ DECISIÓN CONFIRMADA

**Se adopta la estructura existente**: Migraciones 000001-000010 con `tenant_id + client_id`

- **Tabla Raíz**: `public.tenants` (proveedores/marcas)
- **Aislamiento**: `tenant_id` en todas las tablas de negocio
- **Schemas**: `public`, `auth`, `cctv`, `billing`
- **Seguridad**: RLS opcional (ya configurada en 000010_rls_policies.up.sql)

---

## 📊 Estructura de Tablas

### Schema: `public`

| Tabla | Descripción | Columnas Clave |
| --- | --- | --- |
| tenants | Raíz multi-tenant (proveedores/marcas) | id, code, name, plan_type, is_active |

### Schema: `auth`

| Tabla | Descripción | Aislamiento |
| --- | --- | --- |
| users | Usuarios del sistema | tenant_id (opcional - usuarios cross-tenant) |
| roles | Roles por tenant | tenant_id |
| role_permissions | Permisos de roles | tenant_id |
| user_roles | Asignación usuario-rol | tenant_id |
| permissions | Catálogo global de permisos | Sin tenant_id |
| sessions | Sesiones activas | tenant_id |

### Schema: `cctv` (Principal)

| Tabla | Descripción | FK Críticas |
| --- | --- | --- |
| clients | Empresas cliente | tenant_id → tenants |
| client_contacts | Contactos de clientes | tenant_id, client_id |
| sites | Sedes/ubicaciones de clientes | tenant_id, client_id |
| assets | Equipos CCTV inventario | tenant_id, site_id, client_id |
| policies | Pólizas/contratos | tenant_id, client_id, coverage_id |
| coverages | Catálogo de coberturas | tenant_id |
| tickets | Tickets de servicio | tenant_id, client_id, site_id, policy_id |
| ticket_comments | Comentarios en tickets | tenant_id, ticket_id |
| ticket_attachments | Archivos adjuntos a tickets | tenant_id, ticket_id |

### Schema: `billing`

| Tabla | Descripción | FK Críticas |
| --- | --- | --- |
| invoices | Facturas | tenant_id, client_id |
| invoice_items | Líneas de factura | tenant_id, invoice_id |
| payments | Pagos recibidos | tenant_id, invoice_id |

---

## 🔑 Patrones de Aislamiento

### Patrón 1: Consultas Filtradas por tenant_id

```sql
-- ✅ CORRECTO: Siempre incluir tenant_id en WHERE
SELECT * FROM cctv.tickets 
WHERE tenant_id = $1 AND status = $2
ORDER BY created_at DESC;

-- ❌ INCORRECTO: Sin validación de tenant
SELECT * FROM cctv.tickets 
WHERE id = $1;

-- ❌ INCORRECTO: Solo client_id (no valida tenant)
SELECT * FROM cctv.tickets 
WHERE client_id = $1;
```

### Patrón 2: Foreign Keys con ON DELETE CASCADE

```sql
-- tenant_id → tenants
FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE

-- Cuando un tenant se elimina, desaparecen:
-- ✅ Todos sus clients
-- ✅ Todos sus sites, assets
-- ✅ Todos sus policies, tickets
-- ✅ Todos sus invoices, payments
```

### Patrón 3: Índices Compuestos

```sql
-- ✅ CORRECTO: Índice con tenant_id primero
CREATE INDEX idx_tickets_tenant_status 
ON cctv.tickets(tenant_id, status);

-- ✅ RECOMENDADO: Índice para lista paginada
CREATE INDEX idx_tickets_tenant_created 
ON cctv.tickets(tenant_id, created_at DESC);

-- ❌ SUBÓPTIMO: Sin tenant_id en índice
CREATE INDEX idx_tickets_status 
ON cctv.tickets(status);
```

### Patrón 4: RLS (Row Level Security)

```sql
-- Ya implementado en 000010_rls_policies.up.sql
-- Valida automáticamente tenant_id en cada query

-- Ejemplo (de 000010):
CREATE POLICY tickets_rls_policy ON cctv.tickets
    FOR ALL USING (
        tenant_id = current_setting('app.current_tenant_id', true)::uuid
    );
```

---

## 🛠️ Implementación en Go

### 1. Middleware de Extracción de Tenant

```go
package middleware

import (
    "context"
    "fmt"
    "github.com/gin-gonic/gin"
    "github.com/golang-jwt/jwt/v5"
    "uuid"
)

type TenantClaims struct {
    TenantID string `json:"tenant_id"`
    UserID   string `json:"user_id"`
    jwt.RegisteredClaims
}

// TenantMiddleware extrae tenant_id del JWT y lo valida
func TenantMiddleware() gin.HandlerFunc {
    return func(c *gin.Context) {
        authHeader := c.GetHeader("Authorization")
        if authHeader == "" {
            c.AbortWithStatusJSON(401, gin.H{"error": "missing authorization header"})
            return
        }

        // Parsear JWT
        token, err := jwt.ParseWithClaims(
            authHeader[7:], // Saltar "Bearer "
            &TenantClaims{},
            func(token *jwt.Token) (interface{}, error) {
                // Verificar firma
                return []byte("secret_key"), nil
            },
        )

        if err != nil || !token.Valid {
            c.AbortWithStatusJSON(401, gin.H{"error": "invalid token"})
            return
        }

        claims := token.Claims.(*TenantClaims)
        tenantID, err := uuid.Parse(claims.TenantID)
        if err != nil {
            c.AbortWithStatusJSON(400, gin.H{"error": "invalid tenant_id in token"})
            return
        }

        // Inyectar en contexto
        ctx := context.WithValue(c.Request.Context(), "tenant_id", tenantID)
        ctx = context.WithValue(ctx, "user_id", claims.UserID)
        c.Request = c.Request.WithContext(ctx)

        // Para RLS (si está habilitado)
        c.Set("tenant_id", tenantID.String())

        c.Next()
    }
}

// GetTenantID extrae tenant_id del contexto
func GetTenantID(c *gin.Context) (uuid.UUID, error) {
    tenantID, exists := c.Get("tenant_id")
    if !exists {
        return uuid.Nil, fmt.Errorf("tenant_id not found in context")
    }

    tenantUUID, err := uuid.Parse(tenantID.(string))
    if err != nil {
        return uuid.Nil, err
    }

    return tenantUUID, nil
}
```

### 2. Repository con Aislamiento Automático

```go
package repository

import (
    "context"
    "github.com/google/uuid"
    "github.com/jackc/pgx/v5/pgxpool"
    "symtickets/internal/db/generated"
)

type TicketRepository struct {
    db *pgxpool.Pool
    q  *generated.Queries
}

// GetTicket - Obtiene un ticket validando tenant_id
func (r *TicketRepository) GetTicket(
    ctx context.Context,
    tenantID uuid.UUID,
    ticketID uuid.UUID,
) (*generated.Ticket, error) {
    // La query generada por sqlc incluye:
    // WHERE id = $1 AND tenant_id = $2
    return r.q.GetTicket(ctx, generated.GetTicketParams{
        TenantID: tenantID,
        TicketID: ticketID,
    })
}

// ListTickets - Lista tickets de un tenant
func (r *TicketRepository) ListTickets(
    ctx context.Context,
    tenantID uuid.UUID,
    status string,
    limit int32,
    offset int32,
) ([]generated.Ticket, error) {
    // La query incluye: WHERE tenant_id = $1 AND status = $2
    return r.q.ListTickets(ctx, generated.ListTicketsParams{
        TenantID: tenantID,
        Status:   status,
        Limit:    limit,
        Offset:   offset,
    })
}

// CreateTicket - Crea ticket asegurando tenant_id
func (r *TicketRepository) CreateTicket(
    ctx context.Context,
    params generated.CreateTicketParams,
) (*generated.Ticket, error) {
    // Validar que tenant_id coincida (defensa en profundidad)
    if params.TenantID == uuid.Nil {
        return nil, fmt.Errorf("tenant_id cannot be nil")
    }

    return r.q.CreateTicket(ctx, params)
}
```

### 3. Handler con Extracción de Tenant

```go
package handler

import (
    "github.com/gin-gonic/gin"
    "symtickets/internal/middleware"
    "symtickets/internal/repository"
)

type TicketHandler struct {
    repo *repository.TicketRepository
}

// GetTicket obtiene un ticket, validando que el usuario tenga acceso
// GET /tickets/:ticket_id
func (h *TicketHandler) GetTicket(c *gin.Context) {
    // Extraer tenant_id del contexto (inyectado por middleware)
    tenantID, err := middleware.GetTenantID(c)
    if err != nil {
        c.JSON(400, gin.H{"error": "invalid tenant"})
        return
    }

    ticketID := c.Param("ticket_id")

    ticket, err := h.repo.GetTicket(c.Request.Context(), tenantID, ticketID)
    if err != nil {
        c.JSON(500, gin.H{"error": "ticket not found"})
        return
    }

    // ✅ Garantizado que ticket.TenantID == tenantID
    c.JSON(200, ticket)
}

// ListTickets lista tickets del tenant actual
// GET /tickets?status=open&page=1&limit=20
func (h *TicketHandler) ListTickets(c *gin.Context) {
    tenantID, _ := middleware.GetTenantID(c)
    status := c.DefaultQuery("status", "open")
    page := c.DefaultQuery("page", "1")
    limit := 20

    // Convertir page a offset
    var p int
    fmt.Sscanf(page, "%d", &p)
    offset := (p - 1) * limit

    tickets, err := h.repo.ListTickets(
        c.Request.Context(),
        tenantID,
        status,
        int32(limit),
        int32(offset),
    )
    if err != nil {
        c.JSON(500, gin.H{"error": "error fetching tickets"})
        return
    }

    c.JSON(200, gin.H{
        "tickets": tickets,
        "total":   len(tickets),
    })
}
```

---

## 📝 Generación de Código con sqlc

### sqlc.yaml (Configuración)

```yaml
version: "2"
sql:
  - engine: "postgresql"
    queries: "./database/queries"
    schema: "./database/migrations"
    gen:
      go:
        out: "./internal/db/generated"
        package: "generated"
        sql_package: "pgx"
```

### Plantilla de Query SQL

```sql
-- name: GetTicket :one
SELECT * FROM cctv.tickets
WHERE id = $1 AND tenant_id = $2;

-- name: ListTickets :many
SELECT * FROM cctv.tickets
WHERE tenant_id = $1 AND status = $2
ORDER BY created_at DESC
LIMIT $3 OFFSET $4;

-- name: CreateTicket :one
INSERT INTO cctv.tickets (
    tenant_id, client_id, site_id, policy_id,
    ticket_number, ticket_type, priority,
    title, description, status, source,
    reported_by, created_by
) VALUES (
    $1, $2, $3, $4,
    $5, $6, $7,
    $8, $9, $10, $11,
    $12, $13
)
RETURNING *;

-- name: UpdateTicketStatus :one
UPDATE cctv.tickets
SET status = $2, updated_at = NOW(), updated_by = $3
WHERE id = $1 AND tenant_id = $4
RETURNING *;
```

**Código generado (automático)**:

```go
type GetTicketParams struct {
    ID       uuid.UUID
    TenantID uuid.UUID
}

type ListTicketsParams struct {
    TenantID uuid.UUID
    Status   string
    Limit    int32
    Offset   int32
}

func (q *Queries) GetTicket(ctx context.Context, arg GetTicketParams) (*Ticket, error) {
    row := q.db.QueryRow(ctx,
        `SELECT id, tenant_id, client_id, site_id, policy_id,
                ticket_number, ticket_type, priority, title, description,
                status, source, affected_assets, assigned_to, assigned_at,
                reported_by, reporter_name, reporter_email, reporter_phone,
                sla_response_due_at, sla_resolution_due_at, first_response_at,
                resolved_at, sla_response_met, sla_resolution_met,
                closed_at, closed_by, resolution_summary, satisfaction_rating,
                satisfaction_comment, created_at, updated_at, created_by, updated_by
         FROM cctv.tickets
         WHERE id = $1 AND tenant_id = $2`,
        arg.ID, arg.TenantID,
    )
    // ... parse result ...
}

// ✅ OBLIGATORIO pasar tenantID
ticket, err := q.GetTicket(ctx, generated.GetTicketParams{
    ID:       ticketID,
    TenantID: tenantID, // ← Compilará error si se omite
})
```

---

## ✅ Checklist de Validación

### Migraciones (Completadas - 000001-000010)

- [x] 000001_init_schemas.up.sql - Schemas: public, auth, cctv, billing
- [x] 000001_init_tickets.up.sql - (Legacy - revisar contenido)
- [x] 000002_tenants.up.sql - Tabla `public.tenants` (raíz)
- [x] 000003_auth_schema.up.sql - Auth, usuarios, roles, permisos
- [x] 000004_cctv_clients.up.sql - Clientes con tenant_id
- [x] 000005_cctv_sites.up.sql - Sedes con tenant_id
- [x] 000006_cctv_assets.up.sql - Equipos con tenant_id
- [x] 000007_cctv_policies.up.sql - Pólizas con tenant_id
- [x] 000008_cctv_tickets.up.sql - Tickets con tenant_id
- [x] 000009_billing.up.sql - Facturación con tenant_id
- [x] 000010_rls_policies.up.sql - RLS para aislamiento adicional

### Queries SQL - Pendiente Crear

- [ ] database/queries/tickets.sql - GetTicket, ListTickets, CreateTicket, UpdateTicketStatus, etc.
- [ ] database/queries/clients.sql - GetClient, ListClients, CreateClient, etc.
- [ ] database/queries/policies.sql - GetPolicy, ListPolicies, CreatePolicy, etc.
- [ ] database/queries/tenants.sql - GetTenant, ListTenants, CreateTenant, etc.
- [ ] database/queries/auth.sql - Login, GetUser, UpdateUser, etc.

### Código Go - Pendiente Crear

- [ ] internal/middleware/tenant.go - TenantMiddleware, GetTenantID
- [ ] internal/repository/ticket_repository.go - Métodos con tenant_id
- [ ] internal/handler/ticket_handler.go - Handlers con extracción de tenant
- [ ] cmd/server/main.go - Registrar middleware en router

### Documentación - Pendiente Actualizar

- [ ] ARQUITECTURA_TECNICA.md - Cambiar company_id → tenant_id
- [ ] MULTI_TENANT_GUIDE.md - Actualizar ejemplos
- [ ] GUIA_SQLC.md - Ejemplos con tenant_id
- [ ] Eliminar ANALISIS_CONFLICTO_MIGRACIONES.md (ya resuelto)

---

## 📋 Próximos Pasos

1. ✅ **Confirmar estructura de migraciones** → HECHO
2. 📝 **Crear queries SQL** con aislamiento tenant_id
3. 🔧 **Generar código Go con sqlc**
4. 🏗️ **Implementar middleware**
5. 🧪 **Testing de aislamiento multi-tenant**
6. 🚀 **Deploy**

---

Última actualización: 8 de enero de 2026
Estructura: tenant_id + client_id en schema compartido con RLS opcional
