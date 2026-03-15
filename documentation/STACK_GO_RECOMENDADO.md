# Stack de Go Recomendado para SyMTickets CCTV

## 📋 Resumen de Decisiones Técnicas

| Categoría | Decisión | Alternativa Descartada | Razón |
|-----------|----------|------------------------|-------|
| **Framework HTTP** | Gin | Fiber, Echo, Chi | Ya probado en SystemCattle, maduro |
| **Database Access** | sqlc | GORM | Type-safe, 2x más rápido, auditable |
| **PostgreSQL Driver** | pgx/v5 | lib/pq | Pool nativo, mejor performance, tipos modernos |
| **Migraciones** | goose v3 | golang-migrate | Mejor integración con sqlc, embebible |
| **Cache** | Valkey | Redis | 100% compatible, open-source (Linux Foundation) |

---

## 📦 Dependencias go.mod

```go
module symtickets-backend

go 1.23.0

require (
    // === FRAMEWORK HTTP ===
    github.com/gin-gonic/gin v1.9.1              // HTTP framework

    // === BASE DE DATOS (sqlc + pgx + goose) ===
    github.com/jackc/pgx/v5 v5.5.0               // PostgreSQL driver moderno
    github.com/pressly/goose/v3 v3.18.0          // Migraciones de BD
    // sqlc se ejecuta como herramienta CLI, no como dependencia

    // === AUTENTICACIÓN ===
    github.com/golang-jwt/jwt/v5 v5.0.0          // JWT tokens
    golang.org/x/crypto v0.40.0                  // Bcrypt/hashing

    // === VALIDACIÓN ===
    github.com/go-playground/validator/v10 v10.15.3

    // === LOGGING ===
    go.uber.org/zap v1.27.0                      // Logging estructurado

    // === CACHE ===
    github.com/valkey-io/valkey-go v1.0.0        // Valkey (Redis-compatible)

    // === API DOCUMENTATION ===
    github.com/swaggo/gin-swagger v1.6.0
    github.com/swaggo/swag v1.16.1

    // === STORAGE ===
    github.com/minio/minio-go/v7 v7.0.95         // MinIO (S3-compatible)

    // === WEBSOCKETS ===
    github.com/gorilla/websocket v1.5.0          // Real-time notifications

    // === MESSAGING ===
    github.com/nats-io/nats.go v1.30.0           // NATS (event-driven)

    // === UTILIDADES ===
    github.com/joho/godotenv v1.5.1              // .env loading
    github.com/google/uuid v1.6.0                // UUID generation
    github.com/robfig/cron/v3 v3.0.1             // Tareas programadas

    // === PDF ===
    github.com/jung-kurt/gofpdf/v2 v2.17.3       // Generación de PDFs

    // === EMAIL ===
    gopkg.in/mail.v2 v2.3.1                      // Envío de emails
)
```

---

## 🔧 Instalación de Herramientas CLI

```bash
# Instalar sqlc (generador de código)
go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest

# Instalar goose (migraciones)
go install github.com/pressly/goose/v3/cmd/goose@latest

# Instalar swag (documentación Swagger)
go install github.com/swaggo/swag/cmd/swag@latest

# Verificar instalación
sqlc version
goose --version
swag --version
```

---

## 📁 Estructura de Base de Datos

```
internal/database/
├── sqlc.yaml                    # Configuración de sqlc
├── connection.go                # Pool de conexiones pgx
├── migrations.go                # Runner de migraciones goose
├── schema/                      # Migraciones SQL (goose)
│   ├── 001_create_auth_schema.sql
│   ├── 002_create_tickets_schema.sql
│   ├── 003_create_inventory_schema.sql
│   ├── 004_create_billing_schema.sql
│   └── 005_create_collection_schema.sql
├── queries/                     # Queries SQL (sqlc)
│   ├── users.sql
│   ├── roles.sql
│   ├── permissions.sql
│   ├── clients.sql
│   ├── policies.sql
│   ├── tickets.sql
│   ├── equipment.sql
│   ├── invoices.sql
│   └── payments.sql
└── sqlc/                        # Código generado (NO editar)
    ├── db.go
    ├── models.go
    ├── users.sql.go
    ├── tickets.sql.go
    └── ...
```

---

## ⚡ Comandos de Desarrollo

```bash
# Generar código Go desde SQL (sqlc)
cd internal/database && sqlc generate

# Ejecutar migraciones
goose -dir internal/database/schema postgres "$DATABASE_URL" up

# Revertir última migración
goose -dir internal/database/schema postgres "$DATABASE_URL" down

# Ver estado de migraciones
goose -dir internal/database/schema postgres "$DATABASE_URL" status

# Generar documentación Swagger
swag init -g cmd/main.go -o docs

# Ejecutar servidor
go run cmd/main.go
```

---

## 🔄 Flujo de Trabajo con sqlc

### 1. Escribir migración (goose)

```sql
-- schema/006_create_preventive_maintenance.sql

-- +goose Up
CREATE TABLE tickets.preventive_maintenance (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    policy_id UUID REFERENCES policies.policies(id),
    scheduled_date DATE NOT NULL,
    completed_date DATE,
    technician_id UUID REFERENCES auth.users(id),
    status VARCHAR(20) DEFAULT 'scheduled',
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- +goose Down
DROP TABLE IF EXISTS tickets.preventive_maintenance;
```

### 2. Escribir queries (sqlc)

```sql
-- queries/preventive_maintenance.sql

-- name: CreatePreventiveMaintenance :one
INSERT INTO tickets.preventive_maintenance (
    policy_id, scheduled_date, technician_id
) VALUES ($1, $2, $3)
RETURNING *;

-- name: ListUpcomingMaintenances :many
SELECT pm.*, p.policy_number, c.company_name
FROM tickets.preventive_maintenance pm
JOIN policies.policies p ON pm.policy_id = p.id
JOIN policies.clients c ON p.client_id = c.id
WHERE pm.scheduled_date BETWEEN $1 AND $2
  AND pm.status = 'scheduled'
ORDER BY pm.scheduled_date;

-- name: CompleteMaintenanceVisit :one
UPDATE tickets.preventive_maintenance
SET status = 'completed', 
    completed_date = NOW(),
    notes = $2
WHERE id = $1
RETURNING *;
```

### 3. Generar código

```bash
sqlc generate
```

### 4. Usar en repositorio

```go
// repositories/preventive_maintenance_repository.go
func (r *PMRepository) Create(ctx context.Context, params sqlc.CreatePreventiveMaintenanceParams) (*sqlc.PreventiveMaintenance, error) {
    pm, err := r.queries.CreatePreventiveMaintenance(ctx, params)
    return &pm, err
}

func (r *PMRepository) ListUpcoming(ctx context.Context, startDate, endDate time.Time) ([]sqlc.ListUpcomingMaintenancesRow, error) {
    return r.queries.ListUpcomingMaintenances(ctx, sqlc.ListUpcomingMaintenancesParams{
        Column1: pgtype.Date{Time: startDate, Valid: true},
        Column2: pgtype.Date{Time: endDate, Valid: true},
    })
}
```

---

## 🆚 Comparación: sqlc vs GORM

| Aspecto | sqlc | GORM |
|---------|------|------|
| **Performance** | ⭐⭐⭐⭐⭐ Sin reflexión, código nativo | ⭐⭐⭐ Reflexión en runtime |
| **Type Safety** | ⭐⭐⭐⭐⭐ Errores en compile-time | ⭐⭐⭐ Errores en runtime |
| **SQL Control** | ⭐⭐⭐⭐⭐ SQL puro que conoces | ⭐⭐⭐ Aprende API propia |
| **Debugging** | ⭐⭐⭐⭐⭐ Queries visibles en repo | ⭐⭐ Queries ocultas |
| **Auditoría OEA** | ⭐⭐⭐⭐⭐ SQL versionado | ⭐⭐ Difícil auditar |
| **JOINs/CTEs** | ⭐⭐⭐⭐⭐ Natural en SQL | ⭐⭐ Requiere raw SQL |
| **Curva aprendizaje** | ⭐⭐⭐⭐ Si conoces SQL | ⭐⭐⭐ API que aprender |
| **Migraciones** | ❌ Requiere goose/migrate | ⭐⭐⭐⭐ AutoMigrate |

**Conclusión:** sqlc es superior para SyMTickets porque:
- Los cálculos de SLA requieren queries complejas
- La auditoría OEA necesita SQL versionado
- Los reportes y dashboards usan JOINs/agregaciones avanzadas

---

## 🆚 Comparación: pgx/v5 vs lib/pq

| Aspecto | pgx/v5 | lib/pq |
|---------|--------|--------|
| **Performance** | ⭐⭐⭐⭐⭐ Binary protocol nativo | ⭐⭐⭐ Protocol estándar |
| **Connection Pool** | ⭐⭐⭐⭐⭐ pgxpool integrado | ❌ Requiere externa |
| **Tipos PostgreSQL** | ⭐⭐⭐⭐⭐ Soporte completo (arrays, JSON, etc) | ⭐⭐⭐ Básico |
| **Context Support** | ⭐⭐⭐⭐⭐ First-class | ⭐⭐⭐ Añadido después |
| **sqlc Compatibility** | ⭐⭐⭐⭐⭐ Recomendado | ⭐⭐⭐ Soportado |
| **Mantenimiento** | ⭐⭐⭐⭐⭐ Activo | ⭐⭐⭐ Estable pero lento |

**Conclusión:** pgx/v5 es el estándar moderno para PostgreSQL en Go.

---

*Documento actualizado: Enero 2026*
