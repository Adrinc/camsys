# Guía de Uso de sqlc en SymTickets CCTV

## 📋 Introducción

Este proyecto utiliza **sqlc** para generar código type-safe de Go desde queries SQL. sqlc combina lo mejor de ambos mundos: control total sobre SQL y type safety en compile-time.

---

## 🚀 Instalación

### 1. Instalar sqlc

```bash
go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest
```

### 2. Verificar instalación

```bash
sqlc version
```

---

## 📁 Estructura del Proyecto

```text
symtickets-backend/
├── sqlc.yaml                    # Configuración de sqlc
├── migrations/                  # Migraciones SQL (esquema)
│   ├── 001_initial.up.sql
│   └── 001_initial.down.sql
├── internal/
│   └── db/
│       ├── queries/            # Queries SQL (aquí escribes SQL)
│       │   ├── policies.sql
│       │   ├── tickets.sql
│       │   ├── equipment.sql
│       │   └── invoices.sql
│       └── generated/          # Código generado (NO editar manualmente)
│           ├── db.go
│           ├── models.go
│           ├── querier.go
│           ├── policies_gen.go
│           └── tickets_gen.go
```

---

## ✍️ Escribir Queries SQL

### Sintaxis de sqlc

sqlc usa comentarios especiales para identificar queries:

```sql
-- name: NombreDeLaQuery :one o :many o :exec
SELECT ...
```

- `:one` - Retorna un solo registro
- `:many` - Retorna múltiples registros
- `:exec` - No retorna datos (INSERT, UPDATE, DELETE)

### Ejemplo Básico

```sql
-- queries/policies.sql

-- name: GetPolicyByID :one
SELECT 
    policy_id,
    policy_number,
    company_id,
    start_date,
    end_date,
    status,
    annual_cost
FROM cctv.policies
WHERE policy_id = $1;

-- name: GetPoliciesByCompany :many
SELECT 
    p.*,
    c.name as company_name
FROM cctv.policies p
JOIN cctv.companies c ON p.company_id = c.company_id
WHERE p.company_id = $1
ORDER BY p.created_at DESC;
```

### Parámetros

sqlc detecta automáticamente los parámetros:

```sql
-- $1, $2, $3 son parámetros posicionales
WHERE policy_id = $1 AND status = $2
```

### Queries con JOINs

```sql
-- name: GetPolicyWithDetails :one
SELECT 
    p.policy_id,
    p.policy_number,
    p.company_id,
    p.status,
    c.name as company_name,
    c.rfc as company_rfc,
    pp.name as plan_name
FROM cctv.policies p
JOIN cctv.companies c ON p.company_id = c.company_id
LEFT JOIN cctv.policy_plans pp ON p.plan_id = pp.plan_id
WHERE p.policy_id = $1;
```

### Queries con Filtros Opcionales

```sql
-- name: GetPoliciesWithFilters :many
SELECT 
    p.*,
    c.name as company_name
FROM cctv.policies p
JOIN cctv.companies c ON p.company_id = c.company_id
WHERE 
    ($1::text IS NULL OR p.status = $1)
    AND ($2::uuid IS NULL OR p.company_id = $2)
ORDER BY p.created_at DESC
LIMIT $3 OFFSET $4;
```

---

## 🔧 Generar Código

### Generar código desde queries

```bash
sqlc generate
```

Este comando:

1. Lee todas las queries en `internal/db/queries/`
2. Analiza el esquema en `migrations/`
3. Genera código type-safe en `internal/db/generated/`

### Verificar queries sin generar

```bash
sqlc vet
```

Valida que las queries sean correctas.

---

## 💻 Usar el Código Generado

### 1. Configurar Conexión

```go
// internal/db/db.go
package db

import (
    "context"
    "database/sql"
    
    "github.com/jackc/pgx/v5"
    "github.com/jackc/pgx/v5/stdlib"
    
    "symtickets-backend/internal/db/generated"
)

func NewDB(connectionString string) (*generated.Queries, error) {
    config, err := pgx.ParseConfig(connectionString)
    if err != nil {
        return nil, err
    }
    
    db := stdlib.OpenDB(*config)
    
    return generated.New(db), nil
}
```

### 2. Usar en Repositories

```go
// internal/repositories/policy_repository.go
package repositories

import (
    "context"
    
    "symtickets-backend/internal/db/generated"
)

type PolicyRepository struct {
    queries *generated.Queries
}

func NewPolicyRepository(queries *generated.Queries) *PolicyRepository {
    return &PolicyRepository{queries: queries}
}

func (r *PolicyRepository) GetByID(ctx context.Context, policyID string) (*generated.Policy, error) {
    return r.queries.GetPolicyByID(ctx, policyID)
}

func (r *PolicyRepository) GetByCompany(ctx context.Context, companyID string) ([]generated.GetPoliciesByCompanyRow, error) {
    return r.queries.GetPoliciesByCompany(ctx, companyID)
}
```

### 3. Usar en Handlers

```go
// internal/handlers/policy_handler.go
package handlers

import (
    "net/http"
    
    "github.com/gin-gonic/gin"
    "symtickets-backend/internal/repositories"
)

type PolicyHandler struct {
    repo *repositories.PolicyRepository
}

func (h *PolicyHandler) GetPolicy(c *gin.Context) {
    policyID := c.Param("id")
    
    policy, err := h.repo.GetByID(c.Request.Context(), policyID)
    if err != nil {
        c.JSON(http.StatusNotFound, gin.H{"error": "Policy not found"})
        return
    }
    
    c.JSON(http.StatusOK, policy)
}
```

---

## 📝 Mejores Prácticas

### 0. Multi-Tenancy con company_id (CRÍTICO)

**⚠️ REGLA OBLIGATORIA**: Todas las queries de tablas de negocio DEBEN incluir `company_id`.

```sql
-- ✅ CORRECTO - Incluye company_id en WHERE
-- name: GetTicketByID :one
SELECT * FROM tickets 
WHERE id = $1 AND company_id = $2;

-- ✅ CORRECTO - company_id como primer filtro
-- name: ListTicketsByStatus :many
SELECT * FROM tickets 
WHERE company_id = $1 AND status = $2
ORDER BY created_at DESC;

-- ❌ INCORRECTO - Falta company_id (violación de seguridad)
-- name: GetTicketByID :one
SELECT * FROM tickets WHERE id = $1;

-- ❌ INCORRECTO - company_id después de LIMIT (índice no se usa)
-- name: ListTickets :many
SELECT * FROM tickets
WHERE status = $1
LIMIT $2 OFFSET $3
AND company_id = $4;  -- ❌ Debe ir en WHERE principal
```

**Orden de parámetros recomendado**:

1. `company_id` (siempre primero para aislamiento)
2. Otros filtros de negocio (status, type, etc.)
3. Paginación (LIMIT, OFFSET)

```sql
-- Patrón óptimo
-- name: ListFilteredTickets :many
SELECT * FROM tickets
WHERE company_id = $1          -- Parámetro 1: tenant isolation
  AND status = $2              -- Parámetro 2: filtro de negocio
  AND priority = $3            -- Parámetro 3: filtro adicional
ORDER BY created_at DESC
LIMIT $4 OFFSET $5;            -- Parámetros 4-5: paginación
```

**Índices compuestos necesarios**:

```sql
-- Los índices deben empezar con company_id
CREATE INDEX idx_tickets_company_status ON tickets(company_id, status);
CREATE INDEX idx_tickets_company_priority ON tickets(company_id, priority DESC);
CREATE INDEX idx_tickets_company_created_at ON tickets(company_id, created_at DESC);
```

### 1. Nombres de Queries

Usa nombres descriptivos y consistentes:

```sql
-- ✅ Bueno
-- name: GetPolicyByID :one
-- name: GetPoliciesByCompany :many
-- name: CreatePolicy :one
-- name: UpdatePolicyStatus :one

-- ❌ Evitar
-- name: Get1 :one
-- name: Query :many
```

### 2. Estructura de Queries

Agrupa queries relacionadas en el mismo archivo:

```text
queries/
├── policies.sql      # Todas las queries de pólizas
├── tickets.sql       # Todas las queries de tickets
└── equipment.sql     # Todas las queries de equipos
```

### 3. SELECT * vs Columnas Específicas

**Para queries simples:**

```sql
-- ✅ OK usar SELECT *
SELECT * FROM cctv.policies WHERE policy_id = $1;
```

**Para queries con JOINs:**

```sql
-- ✅ Mejor especificar columnas
SELECT 
    p.policy_id,
    p.policy_number,
    c.name as company_name
FROM cctv.policies p
JOIN cctv.companies c ON p.company_id = c.company_id;
```

### 4. Manejo de NULL

sqlc genera tipos nullable automáticamente:

```go
// Si una columna puede ser NULL, sqlc genera:
var description sql.NullString

// Si es NOT NULL, genera:
var name string
```

### 5. Transacciones

Para transacciones, usa el método `WithTx`:

```go
func (r *PolicyRepository) CreateWithEquipment(ctx context.Context, policyData PolicyData, equipment []EquipmentData) error {
    return r.queries.WithTx(ctx, func(q *generated.Queries) error {
        // Crear policy
        policy, err := q.CreatePolicy(ctx, ...)
        if err != nil {
            return err
        }
        
        // Crear equipment
        for _, eq := range equipment {
            _, err := q.CreateEquipment(ctx, ...)
            if err != nil {
                return err
            }
        }
        
        return nil
    })
}
```

---

## 🔄 Flujo de Trabajo

### 1. Escribir Query SQL

```sql
-- queries/policies.sql
-- name: GetActivePolicies :many
SELECT * FROM cctv.policies WHERE status = 'active';
```

### 2. Generar Código

```bash
sqlc generate
```

### 3. Usar en Código

```go
policies, err := queries.GetActivePolicies(ctx)
```

### 4. Si cambias el esquema

1. Actualizar migración SQL
2. Ejecutar migración
3. Regenerar código: `sqlc generate`

---

## 🐛 Troubleshooting

### Error: "column not found"

**Problema**: El esquema en `migrations/` no coincide con la query.

**Solución**:

1. Verifica que la migración esté actualizada
2. Ejecuta `sqlc vet` para validar

### Error: "type mismatch"

**Problema**: El tipo de parámetro no coincide.

**Solución**:

1. Verifica los tipos en la query
2. Usa casts explícitos si es necesario: `$1::uuid`

### Código no se regenera

**Solución**:

1. Verifica `sqlc.yaml` está correcto
2. Limpia y regenera: `rm -rf internal/db/generated && sqlc generate`

---

## 📚 Recursos

- [Documentación oficial de sqlc](https://docs.sqlc.dev/)
- [Ejemplos de sqlc](https://github.com/sqlc-dev/sqlc/tree/main/examples)
- [PostgreSQL types en sqlc](https://docs.sqlc.dev/en/latest/reference/postgresql/types.html)

---

## ✅ Checklist de Implementación

- [ ] Instalar sqlc
- [ ] Configurar `sqlc.yaml`
- [ ] Crear estructura de directorios
- [ ] Escribir queries iniciales
- [ ] Generar código
- [ ] Integrar en repositories
- [ ] Testing
- [ ] Documentar queries complejas

---

Última actualización: Enero 2026
