# Stack Tecnológico Actualizado para SyMTickets CCTV

## 📋 Decisión Técnica: Go + Flutter (Basado en SystemCattle)

Tras analizar el proyecto **SystemCattle** que ya está en **producción**, se recomienda usar el mismo stack que ha demostrado ser confiable y escalable:

---

## 🛠️ Stack Completo (Probado en SystemCattle)

### **1. Backend: Go 1.21 + Gin Framework**

#### ¿Por qué Go?

| Aspecto | Node.js | Go |
|--------|---------|-------|
| **Rendimiento** | ~1000 req/s | ~10,000+ req/s |
| **Memoria** | 100-200 MB base | 10-20 MB base |
| **Startup Time** | 1-2 segundos | 10-50 ms |
| **Concurrencia** | Callbacks/Promises | Goroutines nativas |
| **Compilación** | Runtime interpretado | Binario único |
| **Mantenimiento** | Equipo necesita reentrenamiento | **Equipo ya capacitado** |

#### Stack Backend Detallado

```go
// go.mod - Dependencias principales (Go 1.23+)
require (
    // Web Framework
    github.com/gin-gonic/gin v1.9.1              // HTTP web framework
    github.com/gorilla/websocket v1.5.0          // WebSocket (notificaciones real-time)
    
    // Base de Datos - sqlc + pgx (Type-Safe SQL)
    github.com/jackc/pgx/v5 v5.5.0               // PostgreSQL driver moderno (mejor que lib/pq)
    github.com/sqlc-dev/sqlc v1.25.0             // sqlc - Genera Go desde SQL
    github.com/pressly/goose/v3 v3.18.0          // Migraciones de base de datos
    
    // Autenticación
    github.com/golang-jwt/jwt/v5 v5.0.0          // JWT tokens
    golang.org/x/crypto v0.40.0                  // Bcrypt/hashing
    
    // Caché & Messaging
    github.com/valkey-io/valkey-go v1.0.0        // Valkey (Redis alternativa, open-source)
    github.com/nats-io/nats.go v1.30.0           // NATS (messaging + events)
    
    // API Documentation
    github.com/swaggo/gin-swagger v1.6.0         // Swagger UI para Gin
    github.com/swaggo/swag v1.16.0               // Swagger parser
    
    // Utilidades
    github.com/joho/godotenv v1.5.1              // .env loading
    github.com/google/uuid v1.6.0                // UUID generation
    golang.org/x/sync v0.4.0                     // Sync utilities
    
    // Logging estructurado
    go.uber.org/zap v1.27.0                      // Logger de alta performance
    
    // Multimedia
    github.com/minio/minio-go/v7 v7.0.95         // MinIO S3-compatible storage
)
```

#### 🔄 Cambios Principales (sqlc + VALKEY + NATS)

**Antes (SQL Manual con Scan):**

```go
// repositories/ticket_repository.go
func (r *TicketRepository) GetByID(id string) (*Ticket, error) {
    row := r.db.QueryRow(
        `SELECT id, name, status FROM tickets WHERE id = $1`,
        id,
    )
    var t Ticket
    err := row.Scan(&t.ID, &t.Name, &t.Status) // Manual scan propenso a errores
    return &t, err
}
```

**Ahora (sqlc - Type-Safe SQL):**

```sql
-- database/queries/tickets.sql (SQL puro que escribes)
-- name: GetTicketByID :one
SELECT id, policy_id, title, description, status, priority, created_at
FROM tickets
WHERE id = $1;

-- name: GetTicketWithPolicy :one
SELECT 
    t.id, t.title, t.status, t.created_at,
    p.id as policy_id, p.name as policy_name, p.coverage
FROM tickets t
INNER JOIN policies p ON t.policy_id = p.id
WHERE t.id = $1;

-- name: ListPendingTickets :many
SELECT id, title, status, priority, created_at
FROM tickets
WHERE status = 'pending'
ORDER BY priority DESC, created_at ASC;
```

```go
// internal/database/sqlc/tickets.sql.go (Generado automáticamente por sqlc)
type Ticket struct {
    ID          uuid.UUID
    PolicyID    uuid.UUID
    Title       string
    Description string
    Status      string
    Priority    string
    CreatedAt   time.Time
}

func (q *Queries) GetTicketByID(ctx context.Context, id uuid.UUID) (Ticket, error) {
    // Código type-safe generado, cero reflexión
}

func (q *Queries) GetTicketWithPolicy(ctx context.Context, id uuid.UUID) (GetTicketWithPolicyRow, error) {
    // Type-safe, incluye datos de policy en una query
}

// Tu código de repositorio (limpio y simple):
// repositories/ticket_repository.go
type TicketRepository struct {
    queries *database.Queries
}

func (r *TicketRepository) GetByID(ctx context.Context, id uuid.UUID) (*database.Ticket, error) {
    ticket, err := r.queries.GetTicketByID(ctx, id)
    return &ticket, err
}

func (r *TicketRepository) GetWithPolicy(ctx context.Context, id uuid.UUID) (*database.GetTicketWithPolicyRow, error) {
    result, err := r.queries.GetTicketWithPolicy(ctx, id)
    return &result, err
}
```

**Ventajas de sqlc sobre SQL manual:**

- ✅ **Type-safe**: Errores detectados en compile-time
- ✅ **2x más rápido**: Sin reflexión, código directo
- ✅ **Queries explícitas**: Sabes exactamente qué SQL se ejecuta
- ✅ **Compatible con SystemCattle**: Migración fácil desde SQL puro
- ✅ **Genera código limpio**: Structs y funciones automáticas

**Notificaciones Real-Time (NATS + WebSocket):**

```go
// handlers/ticket_handler.go
func (h *TicketHandler) CreateTicket(c *gin.Context) {
    var req CreateTicketRequest
    c.BindJSON(&req)
    
    // Crear ticket con sqlc
    ticket, err := h.queries.CreateTicket(c.Request.Context(), database.CreateTicketParams{
        PolicyID: req.PolicyID,
        Title: req.Title,
        Status: "pending",
        Priority: req.Priority,
    })
    
    // Publicar evento NATS
    eventData, _ := json.Marshal(ticket)
    h.natsConn.Publish("tickets.created", eventData)
    
    c.JSON(201, ticket)
}

// services/notification_service.go
func (s *NotificationService) SubscribeToTickets(ws *websocket.Conn) {
    sub, _ := s.natsConn.Subscribe("tickets.created", func(m *nats.Msg) {
        ws.WriteMessage(websocket.TextMessage, m.Data) // WebSocket push a técnicos
    })
    defer sub.Unsubscribe()
}
```

#### Estructura de Carpetas (Clean Architecture)

```
cattle_servermicro/                 # (Renombrar a symtickets-backend)
├── cmd/
│   ├── main.go                      # Punto de entrada principal
│   └── tools/                       # Herramientas auxiliares
│       ├── reset_password/
│       ├── create_buckets/
│       └── generate_hash/
│
├── internal/
│   ├── config/                      # Configuración (vars de env)
│   │   ├── config.go
│   │   └── constants.go
│   │
│   ├── database/                    # PostgreSQL + sqlc
│   │   ├── connection.go            # Pool de conexiones PostgreSQL
│   │   ├── sqlc.yaml                # Configuración de sqlc
│   │   ├── schema/                  # Migraciones SQL
│   │   │   ├── 000001_init.up.sql
│   │   │   ├── 000001_init.down.sql
│   │   │   └── ...
│   │   ├── queries/                 # SQL queries (escribes aquí)
│   │   │   ├── users.sql
│   │   │   ├── tickets.sql
│   │   │   ├── policies.sql
│   │   │   ├── clients.sql
│   │   │   └── ...
│   │   └── sqlc/                    # Código generado por sqlc (no editar)
│   │       ├── db.go                # Interfaz Querier
│   │       ├── models.go            # Structs generadas
│   │       ├── users.sql.go         # Queries de users generadas
│   │       ├── tickets.sql.go       # Queries de tickets generadas
│   │       └── ...
│   │
│   ├── middleware/                  # Middleware HTTP
│   │   ├── auth.go                  # JWT validation
│   │   ├── cors.go
│   │   ├── logging.go
│   │   └── error_handler.go
│   │
│   ├── repositories/                # Acceso a datos (usa sqlc)
│   │   ├── auth_repository.go
│   │   ├── role_repository.go
│   │   ├── permission_repository.go
│   │   ├── client_repository.go    # NUEVO
│   │   ├── policy_repository.go    # NUEVO
│   │   ├── ticket_repository.go    # NUEVO
│   │   ├── equipment_repository.go # NUEVO
│   │   ├── invoice_repository.go   # NUEVO
│   │   ├── payment_repository.go   # NUEVO
│   │   └── ...
│   │
│   ├── services/                    # Lógica de negocio
│   │   ├── auth_service.go
│   │   ├── role_service.go
│   │   ├── permission_service.go
│   │   ├── client_service.go       # NUEVO
│   │   ├── policy_service.go       # NUEVO
│   │   ├── ticket_service.go       # NUEVO
│   │   ├── equipment_service.go    # NUEVO
│   │   ├── invoice_service.go      # NUEVO
│   │   ├── payment_service.go      # NUEVO
│   │   ├── notification_service.go # NUEVO
│   │   └── ...
│   │
│   ├── handlers/                    # HTTP handlers (REST endpoints)
│   │   ├── auth_handler.go
│   │   ├── role_handler.go
│   │   ├── permission_handler.go
│   │   ├── client_handler.go       # NUEVO
│   │   ├── policy_handler.go       # NUEVO
│   │   ├── ticket_handler.go       # NUEVO
│   │   ├── equipment_handler.go    # NUEVO
│   │   ├── invoice_handler.go      # NUEVO
│   │   ├── payment_handler.go      # NUEVO
│   │   └── ...
│   │
│   ├── clients/                     # Clientes externos
│   │   └── pocketbase_client.go     # Para multimedia
│   │
│   ├── storage/                     # Adaptadores de almacenamiento
│   │   ├── storage_adapter.go
│   │   ├── pocketbase_adapter.go
│   │   └── s3_adapter.go           # Opcional
│   │
│   ├── interfaces/                  # Interfaces
│   │   ├── repository.go
│   │   ├── storage_adapter.go
│   │   └── ...
│   │
│   ├── utils/                       # Funciones auxiliares
│   │   ├── validators.go
│   │   ├── formatters.go
│   │   ├── file_validator.go
│   │   └── jwt_utils.go
│   │
│   └── router/                      # Definición de rutas
│       └── router.go
│
├── docs/                            # Documentación Swagger
│   └── docs.go
│
├── migrations/                      # Migraciones SQL
│   ├── 001_create_auth_schemas.sql
│   ├── 002_insert_initial_data.sql
│   └── ...
│
├── Dockerfile                       # Containerización
├── docker-compose.yml               # Stack local
├── go.mod
├── go.sum
└── README.md
```

## 📊 Configuración de sqlc + pgx + goose + VALKEY + NATS

### 1. sqlc + pgx Setup (Base de Datos Type-Safe)

#### Configuración de sqlc (sqlc.yaml)

```yaml
# internal/database/sqlc.yaml
version: "2"
sql:
  - engine: "postgresql"
    queries: "queries/"
    schema: "schema/"
    gen:
      go:
        package: "sqlc"
        out: "sqlc"
        sql_package: "pgx/v5"
        emit_json_tags: true
        emit_db_tags: true
        emit_prepared_queries: true
        emit_interface: true
        emit_exact_table_names: false
        emit_empty_slices: true
```

#### Conexión PostgreSQL con pgx/v5

```go
// internal/database/connection.go
package database

import (
    "context"
    "github.com/jackc/pgx/v5/pgxpool"
    "symtickets/internal/database/sqlc"
)

type Database struct {
    Pool    *pgxpool.Pool
    Queries *sqlc.Queries
}

func NewDatabase(ctx context.Context, databaseURL string) (*Database, error) {
    // Crear pool de conexiones con pgx
    config, err := pgxpool.ParseConfig(databaseURL)
    if err != nil {
        return nil, err
    }
    
    // Configurar pool
    config.MaxConns = 25
    config.MinConns = 5
    
    pool, err := pgxpool.NewWithConfig(ctx, config)
    if err != nil {
        return nil, err
    }
    
    // Verificar conexión
    if err := pool.Ping(ctx); err != nil {
        return nil, err
    }
    
    // Crear instancia de queries sqlc
    queries := sqlc.New(pool)
    
    return &Database{
        Pool:    pool,
        Queries: queries,
    }, nil
}

func (db *Database) Close() {
    db.Pool.Close()
}
```

#### Queries SQL (escribes SQL puro)

```sql
-- internal/database/queries/tickets.sql

-- name: CreateTicket :one
INSERT INTO tickets.tickets (
    ticket_number, client_id, equipment_id, type, priority, 
    status, title, description, reported_by, sla_deadline
) VALUES (
    $1, $2, $3, $4, $5, $6, $7, $8, $9, $10
) RETURNING *;

-- name: GetTicketByID :one
SELECT * FROM tickets.tickets WHERE id = $1;

-- name: GetTicketWithDetails :one
SELECT 
    t.id, t.ticket_number, t.title, t.description, 
    t.status, t.priority, t.created_at, t.sla_deadline,
    c.company_name as client_name,
    e.serial_number as equipment_serial,
    u.first_name || ' ' || u.last_name as reported_by_name
FROM tickets.tickets t
LEFT JOIN policies.clients c ON t.client_id = c.id
LEFT JOIN inventory.equipment e ON t.equipment_id = e.id
LEFT JOIN auth.users u ON t.reported_by = u.id
WHERE t.id = $1;

-- name: ListTicketsByStatus :many
SELECT * FROM tickets.tickets 
WHERE status = $1 
ORDER BY 
    CASE priority 
        WHEN 'critical' THEN 1 
        WHEN 'high' THEN 2 
        WHEN 'medium' THEN 3 
        ELSE 4 
    END,
    created_at ASC;

-- name: ListTicketsByClient :many
SELECT * FROM tickets.tickets 
WHERE client_id = $1 
ORDER BY created_at DESC 
LIMIT $2 OFFSET $3;

-- name: UpdateTicketStatus :one
UPDATE tickets.tickets 
SET status = $2, updated_at = NOW() 
WHERE id = $1 
RETURNING *;

-- name: AssignTicketToTechnician :exec
INSERT INTO tickets.ticket_assignments (
    ticket_id, technician_id, assigned_at
) VALUES ($1, $2, NOW());

-- name: GetTicketsSLABreached :many
SELECT * FROM tickets.tickets 
WHERE status NOT IN ('completed', 'cancelled') 
  AND sla_deadline < NOW();
```

#### Código Generado por sqlc (NO editar, solo referencia)

```go
// internal/database/sqlc/tickets.sql.go (GENERADO AUTOMÁTICAMENTE)
// Ejecutar: sqlc generate

type Ticket struct {
    ID           pgtype.UUID        `json:"id" db:"id"`
    TicketNumber string             `json:"ticket_number" db:"ticket_number"`
    ClientID     pgtype.UUID        `json:"client_id" db:"client_id"`
    EquipmentID  pgtype.UUID        `json:"equipment_id" db:"equipment_id"`
    Type         TicketType         `json:"type" db:"type"`
    Priority     TicketPriority     `json:"priority" db:"priority"`
    Status       TicketStatus       `json:"status" db:"status"`
    Title        string             `json:"title" db:"title"`
    Description  pgtype.Text        `json:"description" db:"description"`
    ReportedBy   pgtype.UUID        `json:"reported_by" db:"reported_by"`
    ScheduledDate pgtype.Timestamptz `json:"scheduled_date" db:"scheduled_date"`
    CompletedAt  pgtype.Timestamptz `json:"completed_at" db:"completed_at"`
    SlaDeadline  pgtype.Timestamptz `json:"sla_deadline" db:"sla_deadline"`
    CreatedAt    pgtype.Timestamptz `json:"created_at" db:"created_at"`
    UpdatedAt    pgtype.Timestamptz `json:"updated_at" db:"updated_at"`
}

func (q *Queries) GetTicketByID(ctx context.Context, id pgtype.UUID) (Ticket, error) {
    // Implementación type-safe generada
}

func (q *Queries) ListTicketsByStatus(ctx context.Context, status TicketStatus) ([]Ticket, error) {
    // Implementación type-safe generada
}
```

#### Repository usando sqlc

```go
// internal/repositories/ticket_repository.go
package repositories

import (
    "context"
    "github.com/jackc/pgx/v5/pgtype"
    "symtickets/internal/database/sqlc"
)

type TicketRepository struct {
    queries *sqlc.Queries
}

func NewTicketRepository(queries *sqlc.Queries) *TicketRepository {
    return &TicketRepository{queries: queries}
}

func (r *TicketRepository) Create(ctx context.Context, params sqlc.CreateTicketParams) (*sqlc.Ticket, error) {
    ticket, err := r.queries.CreateTicket(ctx, params)
    return &ticket, err
}

func (r *TicketRepository) GetByID(ctx context.Context, id pgtype.UUID) (*sqlc.Ticket, error) {
    ticket, err := r.queries.GetTicketByID(ctx, id)
    return &ticket, err
}

func (r *TicketRepository) GetWithDetails(ctx context.Context, id pgtype.UUID) (*sqlc.GetTicketWithDetailsRow, error) {
    result, err := r.queries.GetTicketWithDetails(ctx, id)
    return &result, err
}

func (r *TicketRepository) ListByStatus(ctx context.Context, status sqlc.TicketStatus) ([]sqlc.Ticket, error) {
    return r.queries.ListTicketsByStatus(ctx, status)
}

func (r *TicketRepository) UpdateStatus(ctx context.Context, id pgtype.UUID, status sqlc.TicketStatus) (*sqlc.Ticket, error) {
    ticket, err := r.queries.UpdateTicketStatus(ctx, sqlc.UpdateTicketStatusParams{
        ID:     id,
        Status: status,
    })
    return &ticket, err
}
```

### 2. goose - Migraciones de Base de Datos

```go
// internal/database/migrations.go
package database

import (
    "database/sql"
    "embed"
    "github.com/pressly/goose/v3"
    _ "github.com/jackc/pgx/v5/stdlib" // Driver para database/sql
)

//go:embed schema/*.sql
var embedMigrations embed.FS

func RunMigrations(databaseURL string) error {
    db, err := sql.Open("pgx", databaseURL)
    if err != nil {
        return err
    }
    defer db.Close()
    
    goose.SetBaseFS(embedMigrations)
    
    if err := goose.SetDialect("postgres"); err != nil {
        return err
    }
    
    if err := goose.Up(db, "schema"); err != nil {
        return err
    }
    
    return nil
}
```

#### Ejemplo de migración goose

```sql
-- internal/database/schema/001_create_auth_schema.sql

-- +goose Up
CREATE SCHEMA IF NOT EXISTS auth;

CREATE TABLE auth.users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    is_active BOOLEAN DEFAULT true,
    email_verified BOOLEAN DEFAULT false,
    last_login_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE auth.roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(50) UNIQUE NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_users_email ON auth.users(email);
CREATE INDEX idx_users_is_active ON auth.users(is_active);

-- +goose Down
DROP TABLE IF EXISTS auth.roles;
DROP TABLE IF EXISTS auth.users;
DROP SCHEMA IF EXISTS auth;
```

#### Comandos de goose

```bash
# Ejecutar todas las migraciones pendientes
goose -dir internal/database/schema postgres "$DATABASE_URL" up

# Revertir última migración
goose -dir internal/database/schema postgres "$DATABASE_URL" down

# Ver estado de migraciones
goose -dir internal/database/schema postgres "$DATABASE_URL" status

# Crear nueva migración
goose -dir internal/database/schema create add_tickets_schema sql
```

### 2. VALKEY Setup (Caché - Alternativa Open-Source a Redis)

```go
// internal/cache/valkey.go
package cache

import (
    "context"
    "github.com/valkey-io/valkey-go"
)

type ValkeyCache struct {
    client valkey.Client
}

func InitValkeyCache() (*ValkeyCache, error) {
    // Conexión a Valkey (puerto 6379 como Redis)
    client, err := valkey.NewClient(valkey.ClientOption{
        InitAddress: []string{"127.0.0.1:6379"},
    })
    if err != nil {
        return nil, err
    }
    
    return &ValkeyCache{client: client}, nil
}

// Métodos auxiliares
func (vc *ValkeyCache) Set(ctx context.Context, key string, value interface{}, ttl int64) error {
    return vc.client.Do(ctx, vc.client.B().Set().Key(key).Value(value).Ex(ttl).Build()).Error()
}

func (vc *ValkeyCache) Get(ctx context.Context, key string) (string, error) {
    return vc.client.Do(ctx, vc.client.B().Get().Key(key).Build()).ToString()
}

func (vc *ValkeyCache) Delete(ctx context.Context, key string) error {
    return vc.client.Do(ctx, vc.client.B().Del().Key(key).Build()).Error()
}

// Uso en servicios
// services/policy_service.go
type PolicyService struct {
    repo  *repositories.PolicyRepository
    cache *cache.ValkeyCache
}

func (s *PolicyService) GetPolicy(ctx context.Context, id uuid.UUID) (*models.Policy, error) {
    cacheKey := fmt.Sprintf("policy:%s", id)
    
    // Intenta obtener del caché
    if cached, err := s.cache.Get(ctx, cacheKey); err == nil {
        var p models.Policy
        json.Unmarshal([]byte(cached), &p)
        return &p, nil
    }
    
    // Si no está en caché, obtiene de BD
    policy, err := s.repo.GetByID(id)
    if err != nil {
        return nil, err
    }
    
    // Guarda en caché por 1 hora
    data, _ := json.Marshal(policy)
    s.cache.Set(ctx, cacheKey, string(data), 3600)
    
    return policy, nil
}
```

### 3. NATS Setup (Mensajería en Tiempo Real)

```go
// internal/messaging/nats.go
package messaging

import (
    "github.com/nats-io/nats.go"
)

type NATSMessenger struct {
    conn *nats.Conn
    js   nats.JetStreamContext
}

func InitNATS(url string) (*NATSMessenger, error) {
    nc, err := nats.Connect(url) // nats://127.0.0.1:4222
    if err != nil {
        return nil, err
    }
    
    js, err := nc.JetStream()
    if err != nil {
        return nil, err
    }
    
    // Crear streams para diferentes eventos
    setupStreams(js)
    
    return &NATSMessenger{conn: nc, js: js}, nil
}

func setupStreams(js nats.JetStreamContext) error {
    // Stream para tickets
    js.AddStream(&nats.StreamConfig{
        Name: "tickets",
        Subjects: []string{"tickets.>"},
    })
    
    // Stream para notificaciones
    js.AddStream(&nats.StreamConfig{
        Name: "notifications",
        Subjects: []string{"notifications.>"},
    })
    
    return nil
}

// Publicar evento cuando se crea un ticket
// handlers/ticket_handler.go
func (h *TicketHandler) CreateTicket(c *gin.Context) {
    var req CreateTicketRequest
    c.BindJSON(&req)
    
    ticket, err := h.ticketService.Create(c.Request.Context(), &req)
    if err != nil {
        c.JSON(400, gin.H{"error": err.Error()})
        return
    }
    
    // Publicar evento NATS (asíncrono)
    eventData, _ := json.Marshal(ticket)
    h.natsMessenger.Publish("tickets.created", eventData)
    
    // Notificar a técnicos suscritos
    h.natsMessenger.Publish("notifications.new_ticket", eventData)
    
    c.JSON(201, ticket)
}

// Suscribirse a eventos en servicios
// services/notification_service.go
type NotificationService struct {
    nats *messaging.NATSMessenger
    wsHub *WSHub // Para WebSockets
}

func (s *NotificationService) SubscribeToNewTickets() {
    s.nats.js.Subscribe("notifications.new_ticket", func(m *nats.Msg) {
        var ticket models.Ticket
        json.Unmarshal(m.Data, &ticket)
        
        // Enviar a técnicos conectados vía WebSocket
        s.wsHub.BroadcastToRole("technician", &ticket)
        
        // Guardar notificación en BD para histórico
        s.saveNotificationToDB(&ticket)
        
        m.Ack() // Confirmar procesamiento
    }, nats.Durable("notification-worker"))
}

// WebSocket handler para notificaciones real-time
// handlers/ws_handler.go
type WSHub struct {
    clients    map[string][]*Client
    broadcast  chan interface{}
    register   chan *Client
    unregister chan *Client
}

func (h *WSHandler) HandleWebSocket(c *gin.Context) {
    upgrader := websocket.Upgrader{
        CheckOrigin: func(r *http.Request) bool {
            return true // Validar origen en producción
        },
    }
    
    ws, err := upgrader.Upgrade(c.Writer, c.Request, nil)
    if err != nil {
        return
    }
    
    client := &Client{
        userID: c.GetString("user_id"),
        role:   c.GetString("user_role"),
        conn:   ws,
    }
    
    h.hub.register <- client
    
    // Escuchar mensajes del cliente
    go func() {
        for {
            var msg map[string]interface{}
            if err := ws.ReadJSON(&msg); err != nil {
                h.hub.unregister <- client
                break
            }
        }
    }()
}
```

#### Endpoints REST API (Ej auth_handler.go)

```go
// Auth endpoints
POST   /api/v1/auth/register
POST   /api/v1/auth/login
POST   /api/v1/auth/refresh-token
POST   /api/v1/auth/logout
POST   /api/v1/auth/change-password
GET    /api/v1/auth/me

// Roles & Permissions
GET    /api/v1/roles
POST   /api/v1/roles
GET    /api/v1/roles/:id
PUT    /api/v1/roles/:id
DELETE /api/v1/roles/:id

// Clients (NUEVO)
GET    /api/v1/clients
POST   /api/v1/clients
GET    /api/v1/clients/:id
PUT    /api/v1/clients/:id
DELETE /api/v1/clients/:id

// Policies (NUEVO)
GET    /api/v1/policies
POST   /api/v1/policies
GET    /api/v1/policies/:id
PUT    /api/v1/policies/:id
DELETE /api/v1/policies/:id

// Tickets (NUEVO)
GET    /api/v1/tickets
POST   /api/v1/tickets
GET    /api/v1/tickets/:id
PATCH  /api/v1/tickets/:id/status
POST   /api/v1/tickets/:id/assign

// Equipment (NUEVO)
GET    /api/v1/equipment
POST   /api/v1/equipment
GET    /api/v1/equipment/:id
PUT    /api/v1/equipment/:id

// Invoices (NUEVO)
GET    /api/v1/invoices
POST   /api/v1/invoices
GET    /api/v1/invoices/:id/pdf
POST   /api/v1/invoices/:id/stamp

// Payments (NUEVO)
GET    /api/v1/payments
POST   /api/v1/payments
GET    /api/v1/account-statements/:clientId
```

#### Ejemplo de Auth Handler (Go)

```go
package handlers

import (
    "net/http"
    "github.com/gin-gonic/gin"
)

type AuthHandler struct {
    authService *services.AuthService
}

// POST /api/v1/auth/login
// @Summary User login
// @Accept json
// @Produce json
// @Param input body LoginRequest true "Login credentials"
// @Success 200 {object} LoginResponse
// @Router /auth/login [post]
func (h *AuthHandler) Login(c *gin.Context) {
    var req LoginRequest
    if err := c.ShouldBindJSON(&req); err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
        return
    }

    // Llamar servicio
    token, refreshToken, err := h.authService.Login(c.Request.Context(), req.Email, req.Password)
    if err != nil {
        c.JSON(http.StatusUnauthorized, gin.H{"error": "Invalid credentials"})
        return
    }

    c.JSON(http.StatusOK, gin.H{
        "access_token":  token,
        "refresh_token": refreshToken,
    })
}
```

---

### **2. Base de Datos: PostgreSQL 16 + Redis**

#### PostgreSQL Schemas

```sql
-- Autenticación (reutilizar de SystemCattle)
SCHEMA: public
  - users
  - roles
  - permissions
  - role_permissions
  - user_roles
  - modules
  - menus

-- Nuevos para SyMTickets
SCHEMA: policies
  - clients
  - client_contacts
  - coverage_plans
  - policies
  - policy_history

SCHEMA: tickets
  - tickets
  - ticket_assignments
  - ticket_comments
  - ticket_evidences
  - ticket_timeline

SCHEMA: equipment
  - equipment_types
  - equipment_brands
  - equipment_models
  - equipment
  - maintenance_history
  - equipment_locations

SCHEMA: billing
  - invoices
  - invoice_items
  - tax_configurations

SCHEMA: collection
  - payments
  - payment_methods
  - account_statements

SCHEMA: storage
  - storage_providers
  - storage_configurations
  - multimedia
```

#### Redis (Caché y Sesiones)

```
// Caché de datos
cache:users:{userId}
cache:roles:{roleId}
cache:menus:{userId}

// Sesiones
session:{sessionId}

// Rate limiting
ratelimit:{ip}:{endpoint}

// Jobs
job:queue:notifications
job:queue:reports
```

---

### **3. Frontend Móvil: Flutter (Dart)**

#### Stack Flutter

```yaml
# pubspec.yaml - Dependencias principales
dependencies:
  flutter:
    sdk: flutter
  
  # HTTP y API
  dio: ^5.3.0                        # Cliente HTTP con interceptores
  
  # State Management
  get_it: ^7.6.0                     # Inyección de dependencias
  bloc: ^8.1.0                       # BLoC pattern
  flutter_bloc: ^8.1.0               # BLoC para Flutter
  
  # Routing
  go_router: ^10.0.0                 # Routing moderno
  
  # Almacenamiento local
  hive: ^2.2.0                       # Base de datos local
  hive_flutter: ^1.1.0
  
  # Multimedia
  image_picker: ^0.8.8               # Cámara y galería
  cached_network_image: ^3.3.0       # Caché de imágenes
  
  # Permisos
  permission_handler: ^11.4.0        # Gestión de permisos
  
  # GPS y Maps
  geolocator: ^9.0.0                # GPS
  google_maps_flutter: ^2.4.0        # Mapas
  
  # Internacionalización
  intl: ^0.18.0                      # Dates, numbers, locales
  
  # UI
  flutter_svg: ^2.0.0
  shimmer: ^3.0.0
  
  # Otros
  equatable: ^2.0.0                  # Value equality
  connectivity_plus: ^4.0.0          # Detección de conectividad
```

#### Estructura Flutter (Móvil)

```
appcattlemobile/
├── lib/
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_constants.dart
│   │   │   ├── permission_constants.dart
│   │   │   └── colors.dart
│   │   │
│   │   ├── theme/
│   │   │   ├── app_theme.dart
│   │   │   └── text_styles.dart
│   │   │
│   │   ├── utils/
│   │   │   ├── validators.dart
│   │   │   ├── formatters.dart
│   │   │   └── date_utils.dart
│   │   │
│   │   ├── widgets/
│   │   │   ├── custom_app_bar.dart
│   │   │   ├── custom_drawer.dart
│   │   │   ├── loading_widget.dart
│   │   │   └── error_widget.dart
│   │   │
│   │   ├── network/
│   │   │   ├── dio_client.dart
│   │   │   ├── interceptors/
│   │   │   │   ├── auth_interceptor.dart
│   │   │   │   └── logging_interceptor.dart
│   │   │   └── api_endpoints.dart
│   │   │
│   │   └── errors/
│   │       └── exceptions.dart
│   │
│   ├── features/
│   │   ├── auth/
│   │   │   ├── data/
│   │   │   │   ├── datasources/
│   │   │   │   ├── models/
│   │   │   │   └── repositories/
│   │   │   ├── domain/
│   │   │   │   ├── entities/
│   │   │   │   ├── repositories/
│   │   │   │   └── usecases/
│   │   │   └── presentation/
│   │   │       ├── bloc/
│   │   │       ├── pages/
│   │   │       └── widgets/
│   │   │
│   │   ├── dashboard/
│   │   ├── tickets/
│   │   ├── inventory/
│   │   ├── policies/
│   │   ├── billing/
│   │   └── settings/
│   │
│   ├── services/
│   │   ├── auth_service.dart
│   │   ├── api_service.dart
│   │   ├── storage_service.dart
│   │   └── notification_service.dart
│   │
│   ├── injection_container.dart      # Setup de GetIt
│   └── main.dart
│
├── assets/
│   ├── icons/
│   ├── images/
│   ├── fonts/
│   └── l10n/
│
├── test/
├── android/
├── ios/
├── pubspec.yaml
└── pubspec.lock
```

#### Ejemplo: Auth Feature (BLoC Pattern)

```dart
// features/auth/presentation/bloc/auth_bloc.dart
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthService authService;
  
  AuthBloc(this.authService) : super(AuthInitial()) {
    on<LoginEvent>((event, emit) async {
      emit(AuthLoading());
      try {
        final token = await authService.login(
          event.email,
          event.password,
        );
        emit(AuthSuccess(token: token));
      } catch (e) {
        emit(AuthError(message: e.toString()));
      }
    });
  }
}

// features/auth/presentation/pages/login_page.dart
class LoginPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Login')),
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthSuccess) {
            Navigator.of(context).pushReplacementNamed('/home');
          }
        },
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            if (state is AuthLoading) {
              return Center(child: CircularProgressIndicator());
            }
            return LoginForm();
          },
        ),
      ),
    );
  }
}
```

---

### **4. Frontend Web: Flutter Web (Dart)**

#### Estructura Flutter Web

```
webcattle_backend/          # (Renombrar a symtickets-web)
├── lib/
│   ├── core/
│   │   ├── constants/
│   │   ├── theme/
│   │   ├── utils/
│   │   ├── widgets/
│   │   ├── network/
│   │   └── errors/
│   │
│   ├── features/
│   │   ├── auth/
│   │   ├── dashboard/
│   │   ├── clients/
│   │   ├── policies/
│   │   ├── tickets/
│   │   ├── equipment/
│   │   ├── invoices/
│   │   ├── payments/
│   │   └── reports/
│   │
│   ├── layout/
│   │   ├── admin_layout.dart
│   │   ├── app_bar.dart
│   │   ├── sidebar.dart
│   │   └── responsive_layout.dart
│   │
│   ├── routes/
│   │   └── app_router.dart
│   │
│   ├── services/
│   │   ├── auth_service.dart
│   │   ├── api_service.dart
│   │   └── ...
│   │
│   ├── l10n/
│   │   ├── app_es.arb
│   │   └── app_en.arb
│   │
│   ├── injection_container.dart
│   └── main.dart
│
├── web/
│   ├── index.html
│   ├── favicon.png
│   └── icons/
│
├── assets/
├── test/
├── pubspec.yaml
└── pubspec.lock
```

#### Ventajas de Flutter Web

- ✅ **Código compartido** entre móvil y web
- ✅ **Responsive design** automático
- ✅ **Material Design 3** consistente
- ✅ **Hot reload** para desarrollo rápido
- ✅ **Compilación a web moderno** (JavaScript optimizado)
- ✅ **Offline first** con caché local

---

## 🔄 Comparativa: VALKEY vs Redis vs NATS

| Aspecto | **VALKEY** | **Redis** | **NATS Jetstream** |
| --- | --- | --- | --- |
| **Licencia** | GPL (Open) | SSPL (Comercial) | MIT (Open) |
| **Caché** | ✅ Excelente | ✅ Excelente | ❌ No es caché |
| **Pub/Sub** | ✅ Sí | ✅ Sí | ✅ Sí (mejor) |
| **Persistencia** | ✅ Opcional (RDB/AOF) | ✅ Sí | ✅ Built-in |
| **Mensajería** | ⚠️ Básica | ⚠️ Básica | ✅ Avanzada |
| **Rendimiento** | ~50k ops/s | ~48k ops/s | ~20k msg/s |
| **Memoria** | Bajo consumo | Bajo consumo | Medio |
| **Replicación** | Manual | Manual | ✅ Automática |
| **Cluster** | ✅ Sí | ✅ Sí | ✅ Sí |
| **Caso de uso ideal** | Caché/Rate limit | Caché/Sessions | Eventos/Notificaciones |
| **Compatible con código Redis** | ✅ 100% | - | ❌ No (diferente API) |

---

### **5. Almacenamiento Multimedia: PocketBase + MinIO**

#### PocketBase Integration

```go
// Configuración en config.go
type PocketBaseConfig struct {
    BaseURL  string // ej: http://localhost:8090
    Email    string
    Password string
}

// Client en clients/pocketbase_client.go
type PocketbaseClient struct {
    baseURL string
    client  *pocketbase.Client
}

// Métodos de almacenamiento
func (c *PocketbaseClient) Upload(file *multipart.File, collection string) (url string, err error)
func (c *PocketbaseClient) Delete(fileID string, collection string) error
func (c *PocketbaseClient) GetURL(fileID string, collection string) string
```

#### Colecciones en PocketBase

```
Collections:
├── users_photos          # Fotos de usuarios
├── ticket_evidences      # Evidencias de tickets (antes/después)
├── invoice_documents     # PDFs de facturas
├── policy_documents      # Documentos de pólizas
├── equipment_photos      # Fotos de equipos
└── payment_receipts      # Recibos de pago
```

---

### **6. Documentación API: Swagger/OpenAPI**

#### Generación Automática (Go)

```go
// Instalación
go install github.com/swaggo/swag/cmd/swag@latest

// Comando para generar docs
swag init

// En main.go
import _ "symtickets/docs"

// Endpoint Swagger UI
r.GET("/swagger/*any", ginSwagger.WrapHandler(swaggerFiles.Handler))

// URL: http://localhost:8080/swagger/index.html
```

#### Anotaciones en Handlers

```go
// @Summary User login
// @Accept json
// @Produce json
// @Param input body LoginRequest true "Login credentials"
// @Success 200 {object} LoginResponse
// @Failure 401 {object} ErrorResponse
// @Router /auth/login [post]
func (h *AuthHandler) Login(c *gin.Context) {
    // ...
}
```

---

## 📊 Comparación: Node.js vs Go

| Característica | Node.js | Go |
|---|---|---|
| **Rendimiento** | 1,000 req/s | 10,000+ req/s |
| **Memoria (base)** | 100-200 MB | 10-20 MB |
| **Startup time** | 1-2 seg | 10-50 ms |
| **Concurrencia** | Event loop (callbacks) | Goroutines (nativas) |
| **Compilación** | Interpretado (V8) | Binario estático |
| **Tamaño deploy** | 500 MB+ (node_modules) | 20-50 MB (binario) |
| **Dependencias** | 500+ | <20 |
| **Complejidad** | Media-Alta | Baja |
| **Curva aprendizaje** | Media | Baja |
| **Equipo capacitado** | NO | **SÍ (SystemCattle)** |
| **En producción** | - | **Sí, 1+ año** |

---

## 🚀 Ventajas Clave del Stack Propuesto

### **Para Desarrollo:**

1. ✅ **Reutilización** de 40-60% del código de SystemCattle
2. ✅ **Equipo capacitado** en Go + Flutter
3. ✅ **Arquitectura conocida** y probada
4. ✅ **Desarrollo rápido** con hot reload
5. ✅ **Debugging fácil** con herramientas Go

### **Para Operaciones:**

1. ✅ **Deployment simple** (binario único)
2. ✅ **Bajo consumo** de recursos (CPU, memoria)
3. ✅ **Escalabilidad** comprobada
4. ✅ **Monitoreo fácil** (métricas integradas)
5. ✅ **Recovery rápido** tras fallos

### **Para Mantenimiento:**

1. ✅ **Código limpio** y legible (Go enfatiza simplicity)
2. ✅ **Menos dependencias** (vulnerabilidades reducidas)
3. ✅ **Patrones consistentes** entre proyectos
4. ✅ **Documentación automática** (Swagger)
5. ✅ **Testing integrado** (testing.T)

---

## 📈 Timeline Realista

Con reutilización de SystemCattle:

```
Semana 1-2:   Setup + Migraciones de Auth
Semana 3-4:   Módulos de Pólizas + Clientes
Semana 5-6:   Módulo de Tickets
Semana 7-8:   Facturación + Cobranza
Semana 9-10:  Inventario + Equipos
Semana 11-12: Flutter Mobile Adaptation
Semana 13-14: Flutter Web Adaptation
Semana 15-16: Testing + Documentación
Semana 17-18: Beta + Lanzamiento

Total: 4.5 meses (vs 8 meses sin reutilización)
```

---

## ✅ Decisión Final

**RECOMENDACIÓN: Usar Go + Flutter (Stack de SystemCattle)**

**Motivos:**

1. 🎯 Probado en producción (SystemCattle)
2. 🚀 40-60% más rápido en desarrollo
3. 💪 Mayor rendimiento y estabilidad
4. 👥 Equipo ya capacitado
5. 💰 Menor costo operacional (menos recursos)
6. 🔄 Fácil mantenimiento y escalabilidad

---

**Documento actualizado:** Enero 8, 2026  
**Basado en:** SystemCattle v1.0 (En Producción)
