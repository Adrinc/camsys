# Setup sqlc para SyMTickets CCTV

Este documento explica cómo configurar y usar sqlc para generar código Go type-safe desde SQL.

## 🎯 ¿Qué es sqlc?

**sqlc** genera código Go desde SQL puro:
- ✅ Escribes SQL → sqlc genera funciones Go type-safe
- ✅ Errores detectados en compile-time
- ✅ 2x más rápido que ORMs (sin reflexión)
- ✅ Zero runtime dependencies

---

## 📦 Instalación

```bash
# Instalar sqlc
go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest

# Instalar golang-migrate (para migraciones)
go install -tags 'postgres' github.com/golang-migrate/migrate/v4/cmd/migrate@latest

# Verificar instalación
sqlc version
migrate -version
```

---

## 🗂️ Estructura de Carpetas

```
database/
├── migrations/              # Migraciones SQL (golang-migrate)
│   ├── 000001_init_tickets.up.sql
│   ├── 000001_init_tickets.down.sql
│   └── ...
│
├── queries/                 # SQL queries (escribes aquí)
│   ├── tickets.sql
│   ├── policies.sql
│   ├── clients.sql
│   └── ...
│
└── sqlc/                    # Código generado (NO EDITAR)
    ├── db.go
    ├── models.go
    ├── tickets.sql.go
    └── ...
```

---

## 🚀 Workflow Completo

### 1. Crear Migración SQL

```bash
# Crear nueva migración
migrate create -ext sql -dir database/migrations -seq create_tickets_table

# Editar archivos generados:
# - database/migrations/000001_create_tickets_table.up.sql
# - database/migrations/000001_create_tickets_table.down.sql
```

### 2. Ejecutar Migración

```bash
# Aplicar migraciones
migrate -path database/migrations \
  -database "postgres://symtickets:password@localhost:5432/symtickets_db?sslmode=disable" \
  up

# Ver estado
migrate -path database/migrations \
  -database "postgres://..." \
  version

# Rollback (si es necesario)
migrate -path database/migrations \
  -database "postgres://..." \
  down 1
```

### 3. Escribir Queries SQL

```sql
-- database/queries/tickets.sql

-- name: GetTicketByID :one
SELECT id, title, status, priority, created_at
FROM tickets
WHERE id = $1;

-- name: ListPendingTickets :many
SELECT id, title, priority, created_at
FROM tickets
WHERE status = 'pending'
ORDER BY priority DESC, created_at ASC;

-- name: CreateTicket :one
INSERT INTO tickets (policy_id, client_id, title, priority)
VALUES ($1, $2, $3, $4)
RETURNING id, title, status, created_at;

-- name: UpdateTicketStatus :exec
UPDATE tickets
SET status = $2, updated_at = NOW()
WHERE id = $1;
```

### 4. Generar Código Go con sqlc

```bash
# Generar desde raíz del proyecto
sqlc generate

# O desde carpeta database
cd database
sqlc generate
```

**Resultado:** sqlc crea automáticamente:
- `database/sqlc/db.go` - Interfaz Querier
- `database/sqlc/models.go` - Structs de modelos
- `database/sqlc/tickets.sql.go` - Funciones type-safe

---

## 💻 Usar Código Generado

### Inicializar Base de Datos

```go
// internal/database/connection.go
package database

import (
    "database/sql"
    _ "github.com/lib/pq"
    "symtickets/internal/database/sqlc"
)

func InitDB(dsn string) (*sql.DB, *sqlc.Queries, error) {
    db, err := sql.Open("postgres", dsn)
    if err != nil {
        return nil, nil, err
    }
    
    // Configurar pool
    db.SetMaxOpenConns(25)
    db.SetMaxIdleConns(5)
    
    if err := db.Ping(); err != nil {
        return nil, nil, err
    }
    
    queries := sqlc.New(db)
    return db, queries, nil
}
```

### Repository Pattern

```go
// repositories/ticket_repository.go
package repositories

import (
    "context"
    "github.com/google/uuid"
    "symtickets/internal/database/sqlc"
)

type TicketRepository struct {
    queries *sqlc.Queries
}

func NewTicketRepository(queries *sqlc.Queries) *TicketRepository {
    return &TicketRepository{queries: queries}
}

func (r *TicketRepository) GetByID(ctx context.Context, id uuid.UUID) (sqlc.Ticket, error) {
    return r.queries.GetTicketByID(ctx, id)
}

func (r *TicketRepository) ListPending(ctx context.Context) ([]sqlc.Ticket, error) {
    return r.queries.ListPendingTickets(ctx)
}

func (r *TicketRepository) Create(ctx context.Context, params sqlc.CreateTicketParams) (sqlc.Ticket, error) {
    return r.queries.CreateTicket(ctx, params)
}

func (r *TicketRepository) UpdateStatus(ctx context.Context, id uuid.UUID, status string) error {
    return r.queries.UpdateTicketStatus(ctx, sqlc.UpdateTicketStatusParams{
        ID:     id,
        Status: status,
    })
}
```

### Uso en Handlers

```go
// handlers/ticket_handler.go
func (h *TicketHandler) CreateTicket(c *gin.Context) {
    var req CreateTicketRequest
    if err := c.BindJSON(&req); err != nil {
        c.JSON(400, gin.H{"error": err.Error()})
        return
    }
    
    // Usar sqlc
    ticket, err := h.repo.Create(c.Request.Context(), sqlc.CreateTicketParams{
        PolicyID: req.PolicyID,
        ClientID: req.ClientID,
        Title:    req.Title,
        Priority: req.Priority,
    })
    
    if err != nil {
        c.JSON(500, gin.H{"error": "Failed to create ticket"})
        return
    }
    
    c.JSON(201, ticket)
}
```

---

## 📝 Anotaciones sqlc

### Tipos de Query

- `:one` - Retorna un registro (error si 0 o >1)
- `:many` - Retorna slice de registros
- `:exec` - No retorna datos (solo error)
- `:execrows` - Retorna número de filas afectadas
- `:execresult` - Retorna sql.Result

### Parámetros

```sql
-- Posicionales (recomendado)
SELECT * FROM tickets WHERE id = $1 AND status = $2;

-- Nombrados (opcional)
-- name: GetTicket :one
-- @param ticket_id uuid
SELECT * FROM tickets WHERE id = @ticket_id;
```

---

## 🔥 Ventajas sobre GORM

| Aspecto | sqlc | GORM |
|---------|------|------|
| **Rendimiento** | Excelente (~2x) | Bueno |
| **Type Safety** | Compile-time | Runtime |
| **Control** | Total (SQL puro) | Limitado (API ORM) |
| **Queries complejas** | Sin límites | Difíciles |
| **Debugging** | Fácil (SQL visible) | Difícil (magic) |
| **Curva aprendizaje** | Baja (SQL estándar) | Media (nueva API) |
| **Overhead** | Zero | Reflexión en runtime |

---

## 🛠️ Comandos Útiles

```bash
# Generar código
sqlc generate

# Validar configuración
sqlc verify

# Ver diferencias
sqlc diff

# Ejecutar migraciones
migrate -path database/migrations -database $DATABASE_URL up

# Rollback última migración
migrate -path database/migrations -database $DATABASE_URL down 1

# Forzar versión específica
migrate -path database/migrations -database $DATABASE_URL force 1
```

---

## ⚠️ Best Practices

1. **Nunca editar código generado** en `database/sqlc/`
2. **Commit queries SQL** en `database/queries/`
3. **Usar transactions** para operaciones múltiples
4. **Migrations versionadas** (no alterar migraciones aplicadas)
5. **Context timeout** en todas las queries
6. **Prepared statements** para queries repetitivas

---

## 📚 Recursos

- [sqlc Documentation](https://docs.sqlc.dev/)
- [golang-migrate](https://github.com/golang-migrate/migrate)
- [PostgreSQL Docs](https://www.postgresql.org/docs/)
