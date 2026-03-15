# Guía de Implementación Multi-Tenant - SyMTickets CCTV

## 📋 Índice

1. [Introducción](#-introducción)
2. [Estrategia Multi-Tenant](#️-estrategia-multi-tenant)
3. [Modelo de Datos](#️-modelo-de-datos)
4. [Implementación en Backend](#-implementación-en-backend)
5. [Queries SQL y sqlc](#-queries-sql-y-sqlc)
6. [Seguridad y Aislamiento](#-seguridad-y-aislamiento)
7. [Testing Multi-Tenant](#-testing-multi-tenant)
8. [Mejores Prácticas](#-mejores-prácticas)

---

## 🎯 Introducción

SyMTickets CCTV implementa una arquitectura **multi-tenant** que permite que múltiples compañías (tenants) utilicen la misma aplicación mientras mantienen sus datos completamente aislados y seguros.

### ¿Qué es Multi-Tenancy?

Multi-tenancy es un patrón arquitectónico donde una sola instancia de la aplicación sirve a múltiples clientes (tenants), cada uno con sus propios datos, usuarios y configuraciones, mientras comparte la misma infraestructura.

### ¿Por Qué Multi-Tenant?

**Ventajas**:

- ✅ **Eficiencia de Costos**: Una sola base de datos para todos los tenants
- ✅ **Mantenimiento Simplificado**: Actualizaciones y migraciones centralizadas
- ✅ **Escalabilidad**: Agregar nuevos clientes sin provisionar infraestructura
- ✅ **Gestión Unificada**: Análisis y reportes cross-tenant cuando sea necesario

**Desventajas Consideradas**:

- ⚠️ Requiere disciplina estricta en queries (siempre incluir `company_id`)
- ⚠️ Mayor complejidad en testing (validar aislamiento entre tenants)
- ⚠️ Riesgo de data leakage si no se implementa correctamente

---

## 🏗️ Estrategia Multi-Tenant

### Modelo Seleccionado: Shared Schema + company_id

```text
┌─────────────────────────────────────────────────────┐
│            UNA BASE DE DATOS COMPARTIDA             │
│                                                     │
│  ┌─────────────────────────────────────────────┐  │
│  │           SCHEMA PÚBLICO (shared)           │  │
│  │                                             │  │
│  │  ┌─────────────────────────────────────┐   │  │
│  │  │   Tabla: tickets                    │   │  │
│  │  │   - company_id (FK a companies)     │   │  │
│  │  │   - Datos de Company A              │   │  │
│  │  │   - Datos de Company B              │   │  │
│  │  │   - Datos de Company C              │   │  │
│  │  └─────────────────────────────────────┘   │  │
│  │                                             │  │
│  │  Aislamiento mediante:                      │  │
│  │  - WHERE company_id = $1                    │  │
│  │  - Índices compuestos (company_id, ...)    │  │
│  │  - Middleware de validación                 │  │
│  └─────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────┘
```

### Alternativas Descartadas

| Estrategia | Pros | Cons | Decisión |
| ---------- | ---- | ---- | -------- |
| **DB por Tenant** | Aislamiento total | Alto costo, mantenimiento complejo | ❌ No escalable |
| **Schema por Tenant** | Aislamiento bueno | Migraciones por schema, límite de schemas | ❌ Complejidad innecesaria |
| **Shared Schema + company_id** | Eficiente, simple, escalable | Requiere disciplina en queries | ✅ **SELECCIONADO** |

---

## 🗄️ Modelo de Datos

### Tabla Principal: Companies

```sql
CREATE TABLE companies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    legal_name VARCHAR(255),
    rfc VARCHAR(13) UNIQUE,
    email VARCHAR(255),
    phone VARCHAR(20),
    
    -- Suscripción
    plan_type VARCHAR(50) DEFAULT 'basic',
    subscription_status VARCHAR(50) DEFAULT 'active',
    subscription_start_date TIMESTAMP,
    subscription_end_date TIMESTAMP,
    
    -- Límites y cuotas
    max_users INT DEFAULT 5,
    max_policies INT DEFAULT 10,
    max_storage_gb INT DEFAULT 5,
    
    -- Configuración
    settings JSONB DEFAULT '{}',
    metadata JSONB DEFAULT '{}',
    
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_at TIMESTAMPTZ
);
```

### Tabla de Relación: company_users

```sql
CREATE TABLE company_users (
    company_id UUID REFERENCES companies(id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    role VARCHAR(50) NOT NULL,  -- owner, admin, manager, technician, viewer
    status VARCHAR(50) DEFAULT 'active',
    permissions JSONB DEFAULT '[]',
    joined_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    PRIMARY KEY (company_id, user_id)
);
```

### Tablas de Negocio con company_id

Todas las tablas principales incluyen `company_id`:

- ✅ `tickets` → company_id + policy_id + client_id
- ✅ `policies` → company_id + client_id
- ✅ `equipment` → company_id + policy_id
- ✅ `clients` → company_id
- ✅ `invoices` → company_id
- ✅ `media_assets` → company_id

**Catálogos Globales** (sin company_id):

- `equipment_types` (camera, dvr, nvr, etc.)
- `brands` (Hikvision, Dahua, etc.)
- `models` (DS-2CD2385G1-I, etc.)

---

## 💻 Implementación en Backend

### 1. Middleware de Tenant

```go
// middleware/tenant.go
package middleware

import (
    "net/http"
    "github.com/gin-gonic/gin"
    "github.com/golang-jwt/jwt/v5"
)

func TenantMiddleware() gin.HandlerFunc {
    return func(c *gin.Context) {
        // Extraer claims del JWT
        claims := c.MustGet("claims").(jwt.MapClaims)
        
        // Obtener company_id del claim
        companyID, ok := claims["current_company_id"].(string)
        if !ok || companyID == "" {
            c.JSON(http.StatusUnauthorized, gin.H{
                "error": "company_id not found in token",
            })
            c.Abort()
            return
        }
        
        // Validar acceso del usuario a esta compañía
        if !hasCompanyAccess(claims, companyID) {
            c.JSON(http.StatusForbidden, gin.H{
                "error": "no access to this company",
            })
            c.Abort()
            return
        }
        
        // Inyectar company_id en el contexto
        c.Set("company_id", companyID)
        c.Next()
    }
}

func GetCompanyID(c *gin.Context) string {
    return c.GetString("company_id")
}
```

### 2. Handler con Multi-Tenancy

```go
// handlers/ticket_handler.go
package handlers

import (
    "github.com/gin-gonic/gin"
    "symtickets/middleware"
    "symtickets/repositories"
)

type TicketHandler struct {
    repo *repositories.TicketRepository
}

func (h *TicketHandler) GetTicket(c *gin.Context) {
    companyID := middleware.GetCompanyID(c)  // ← Extraer del contexto
    ticketID := c.Param("id")
    
    // Query automáticamente filtrada por company_id
    ticket, err := h.repo.GetByID(c.Request.Context(), ticketID, companyID)
    if err != nil {
        c.JSON(404, gin.H{"error": "ticket not found"})
        return
    }
    
    c.JSON(200, ticket)
}

func (h *TicketHandler) ListTickets(c *gin.Context) {
    companyID := middleware.GetCompanyID(c)
    status := c.Query("status")
    limit := 50
    offset := 0
    
    tickets, err := h.repo.ListByStatus(c.Request.Context(), companyID, status, limit, offset)
    if err != nil {
        c.JSON(500, gin.H{"error": "failed to list tickets"})
        return
    }
    
    c.JSON(200, tickets)
}
```

### 3. Repository Pattern

```go
// repositories/ticket_repository.go
package repositories

import (
    "context"
    "symtickets/internal/db/generated"
)

type TicketRepository struct {
    queries *generated.Queries
}

func NewTicketRepository(queries *generated.Queries) *TicketRepository {
    return &TicketRepository{queries: queries}
}

func (r *TicketRepository) GetByID(ctx context.Context, ticketID, companyID string) (*generated.Ticket, error) {
    // sqlc genera esta función con company_id como parámetro obligatorio
    return r.queries.GetTicketByID(ctx, ticketID, companyID)
}

func (r *TicketRepository) ListByStatus(ctx context.Context, companyID, status string, limit, offset int) ([]generated.Ticket, error) {
    return r.queries.ListTicketsByStatus(ctx, companyID, status, limit, offset)
}
```

---

## 🔍 Queries SQL y sqlc

### Patrón de Query Multi-Tenant

**✅ CORRECTO**:

```sql
-- name: GetTicketByID :one
SELECT * FROM tickets
WHERE id = $1 AND company_id = $2;

-- name: ListTicketsByStatus :many
SELECT * FROM tickets
WHERE company_id = $1 AND status = $2
ORDER BY created_at DESC
LIMIT $3 OFFSET $4;
```

**❌ INCORRECTO** (violación de seguridad):

```sql
-- name: GetTicketByID :one
SELECT * FROM tickets WHERE id = $1;  -- ❌ Falta company_id

-- name: ListAllTickets :many
SELECT * FROM tickets;  -- ❌ Sin filtro de tenant
```

### Orden de Parámetros

1. **company_id** (SIEMPRE primero para aislamiento)
2. Filtros de negocio (status, type, etc.)
3. Paginación (LIMIT, OFFSET)

```sql
-- Patrón óptimo
-- name: ListFilteredTickets :many
SELECT * FROM tickets
WHERE company_id = $1          -- $1: tenant isolation
  AND status = $2              -- $2: filtro de negocio
  AND priority = $3            -- $3: filtro adicional
ORDER BY created_at DESC
LIMIT $4 OFFSET $5;            -- $4-$5: paginación
```

### Queries con JOINs

```sql
-- name: GetTicketWithDetails :one
SELECT 
    t.*,
    p.policy_number,
    c.name as client_name
FROM tickets t
INNER JOIN policies p ON t.policy_id = p.id
INNER JOIN clients c ON t.client_id = c.id
WHERE t.id = $1 
  AND t.company_id = $2        -- ← Filtro de tenant
  AND p.company_id = $2        -- ← Validación adicional
  AND c.company_id = $2;       -- ← Validación en todas las tablas
```

### Índices Compuestos Necesarios

```sql
-- Los índices DEBEN empezar con company_id
CREATE INDEX idx_tickets_company_status ON tickets(company_id, status);
CREATE INDEX idx_tickets_company_priority ON tickets(company_id, priority DESC);
CREATE INDEX idx_tickets_company_created_at ON tickets(company_id, created_at DESC);
CREATE INDEX idx_tickets_company_technician ON tickets(company_id, technician_id);
```

---

## 🔒 Seguridad y Aislamiento

### Flujo de Autenticación Multi-Tenant

```text
1. Usuario hace login
   ↓
2. Auth Service valida credenciales
   ↓
3. Auth Service genera JWT con claims:
   {
     "user_id": "uuid",
     "email": "user@example.com",
     "companies": [
       {
         "company_id": "uuid-company-a",
         "role": "admin",
         "permissions": ["tickets.create", "tickets.view"]
       },
       {
         "company_id": "uuid-company-b",
         "role": "viewer",
         "permissions": ["tickets.view"]
       }
     ],
     "current_company_id": "uuid-company-a"  ← Compañía activa
   }
   ↓
4. Frontend envía JWT en header: Authorization: Bearer <token>
   ↓
5. Middleware Go extrae company_id del JWT
   ↓
6. Todas las queries incluyen: WHERE company_id = $1
   ↓
7. Validación: user tiene acceso a company_id solicitado
```

### Validaciones de Seguridad

**En Middleware**:

```go
func TenantMiddleware() gin.HandlerFunc {
    return func(c *gin.Context) {
        claims := c.MustGet("claims").(jwt.MapClaims)
        companyID, _ := claims["current_company_id"].(string)
        
        // ✅ Validar que el usuario tiene acceso
        if !userHasAccessToCompany(claims, companyID) {
            c.AbortWithStatusJSON(403, gin.H{"error": "no access"})
            return
        }
        
        c.Set("company_id", companyID)
        c.Next()
    }
}
```

**En Repository**:

```go
func (r *TicketRepository) GetByID(ctx context.Context, ticketID, companyID string) (*Ticket, error) {
    // ✅ sqlc garantiza que company_id esté en la query
    return r.queries.GetTicketByID(ctx, ticketID, companyID)
}
```

### Row-Level Security (RLS) - Opcional

Para una capa adicional de seguridad:

```sql
-- Habilitar RLS
ALTER TABLE tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE policies ENABLE ROW LEVEL SECURITY;

-- Crear políticas
CREATE POLICY company_isolation ON tickets
    USING (company_id = current_setting('app.current_company_id', TRUE)::uuid);

CREATE POLICY company_isolation ON policies
    USING (company_id = current_setting('app.current_company_id', TRUE)::uuid);
```

```go
// En conexión de DB
_, err := db.Exec("SET app.current_company_id = $1", companyID)
```

**⚠️ Advertencia**: RLS añade overhead. Usar solo si los requisitos de seguridad lo justifican.

---

## 🧪 Testing Multi-Tenant

### 1. Unit Tests - Aislamiento de Queries

```go
func TestGetTicketByID_MultiTenant(t *testing.T) {
    db := setupTestDB(t)
    repo := NewTicketRepository(db)
    
    companyA := createCompany(t, db, "Company A")
    companyB := createCompany(t, db, "Company B")
    
    ticketA := createTicket(t, db, companyA.ID, "Ticket A")
    ticketB := createTicket(t, db, companyB.ID, "Ticket B")
    
    // ✅ Usuario de Company A solo ve su ticket
    ticket, err := repo.GetByID(ctx, ticketA.ID, companyA.ID)
    assert.NoError(t, err)
    assert.Equal(t, ticketA.ID, ticket.ID)
    
    // ❌ Usuario de Company A NO puede ver ticket de Company B
    _, err = repo.GetByID(ctx, ticketB.ID, companyA.ID)
    assert.Error(t, err)  // Debe fallar
}
```

### 2. Integration Tests - Middleware

```go
func TestTenantMiddleware_AccessControl(t *testing.T) {
    router := setupTestRouter()
    
    // Usuario con acceso a Company A solamente
    tokenA := generateJWT(userID, []string{companyA_ID})
    
    // ✅ Puede acceder a recursos de Company A
    req := httptest.NewRequest("GET", "/api/tickets/123", nil)
    req.Header.Set("Authorization", "Bearer "+tokenA)
    req.Header.Set("X-Company-ID", companyA_ID)
    
    w := httptest.NewRecorder()
    router.ServeHTTP(w, req)
    assert.Equal(t, 200, w.Code)
    
    // ❌ NO puede acceder a recursos de Company B
    req.Header.Set("X-Company-ID", companyB_ID)
    w = httptest.NewRecorder()
    router.ServeHTTP(w, req)
    assert.Equal(t, 403, w.Code)
}
```

### 3. E2E Tests - Cambio de Tenant

```go
func TestSwitchCompany_DataIsolation(t *testing.T) {
    user := createUserWithMultipleCompanies(t)
    
    // Login y obtener token
    token := loginUser(t, user.Email, user.Password)
    
    // Cambiar a Company A
    switchCompany(t, token, companyA_ID)
    ticketsA := listTickets(t, token)
    assert.Len(t, ticketsA, 5)
    
    // Cambiar a Company B
    switchCompany(t, token, companyB_ID)
    ticketsB := listTickets(t, token)
    assert.Len(t, ticketsB, 3)
    
    // Verificar que no hay overlap
    for _, ticketA := range ticketsA {
        for _, ticketB := range ticketsB {
            assert.NotEqual(t, ticketA.ID, ticketB.ID)
        }
    }
}
```

---

## ✅ Mejores Prácticas

### 1. SIEMPRE Incluir company_id

```sql
-- ✅ CORRECTO
WHERE id = $1 AND company_id = $2

-- ❌ INCORRECTO
WHERE id = $1
```

### 2. Índices Compuestos

```sql
-- ✅ Índice compuesto empieza con company_id
CREATE INDEX idx_tickets_company_status ON tickets(company_id, status);

-- ❌ Índice sin company_id (no aísla por tenant)
CREATE INDEX idx_tickets_status ON tickets(status);
```

### 3. Validación en Middleware

```go
// ✅ Validar acceso antes de procesar request
func TenantMiddleware() gin.HandlerFunc {
    return func(c *gin.Context) {
        companyID := extractCompanyID(c)
        if !userHasAccess(c, companyID) {
            c.Abort()
            return
        }
        c.Set("company_id", companyID)
        c.Next()
    }
}
```

### 4. Queries con JOINs

```sql
-- ✅ Validar company_id en TODAS las tablas del JOIN
WHERE t.company_id = $1 
  AND p.company_id = $1 
  AND c.company_id = $1
```

### 5. Soft Deletes

```sql
-- ✅ Usar deleted_at en lugar de DELETE
UPDATE companies SET deleted_at = NOW() WHERE id = $1;

-- ✅ Filtrar en queries
WHERE company_id = $1 AND deleted_at IS NULL;
```

### 6. Logging y Auditoría

```go
// ✅ Incluir company_id en logs
log.Info("ticket created", 
    "ticket_id", ticket.ID,
    "company_id", companyID,  // ← Importante para auditoría
    "user_id", userID)
```

### 7. Limitar Queries Cross-Tenant

```go
// ❌ Evitar queries que cruzan tenants
SELECT * FROM tickets;  // Expone datos de todos los tenants

// ✅ Usar solo para admin/superadmin con validación explícita
if !user.IsSuperAdmin() {
    return ErrUnauthorized
}
SELECT * FROM tickets WHERE company_id = $1;
```

---

## 🚀 Checklist de Implementación

- [ ] Migración 000002_multi_tenant.up.sql ejecutada
- [ ] Índices compuestos creados
- [ ] Middleware de tenant implementado
- [ ] Todas las queries actualizadas con company_id
- [ ] Unit tests para aislamiento de datos
- [ ] Integration tests para middleware
- [ ] Documentación actualizada
- [ ] Code review de seguridad multi-tenant
- [ ] Testing en staging con múltiples tenants
- [ ] Monitoring de queries sin company_id

---

## 📚 Recursos

- [ARQUITECTURA_TECNICA.md](ARQUITECTURA_TECNICA.md) - Arquitectura completa
- [GUIA_SQLC.md](GUIA_SQLC.md) - Guía de sqlc con multi-tenancy
- [database/migrations/000002_multi_tenant.up.sql](database/migrations/000002_multi_tenant.up.sql) - Migración completa
- [database/queries/](database/queries/) - Ejemplos de queries multi-tenant

---

Última actualización: Enero 2026
