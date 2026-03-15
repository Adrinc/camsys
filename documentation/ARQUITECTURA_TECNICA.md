# Arquitectura Técnica Detallada - SyMTickets CCTV

## 📐 Diagramas de Arquitectura

### 1. Arquitectura General del Sistema

```text
┌─────────────────────────────────────────────────────────────────────┐
│                           USUARIOS                                   │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐     │
│  │  Admin   │    │  Sales   │    │Technician│    │  Client  │     │
│  │   Web    │    │   Web    │    │  Mobile  │    │  Mobile  │     │
│  └────┬─────┘    └────┬─────┘    └────┬─────┘    └────┬─────┘     │
└───────┼──────────────┼──────────────┼──────────────┼──────────────┘
        │              │              │              │
        └──────────────┴──────────────┴──────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────────┐
        │         LOAD BALANCER / CDN               │
        │         (CloudFront / Cloudflare)         │
        └───────────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────────┐
        │         API GATEWAY (Kong)                │
        │  - Authentication                         │
        │  - Rate Limiting                          │
        │  - Request Routing                        │
        │  - Response Caching                       │
        └───────────────────────────────────────────┘
                            │
        ┌───────────────────┼───────────────────┐
        │                   │                   │
        ▼                   ▼                   ▼
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│ Auth Service │    │Policies Svc  │    │ Tickets Svc  │
│   :3001      │    │   :3002      │    │   :3003      │
└──────┬───────┘    └──────┬───────┘    └──────┬───────┘
       │                   │                   │
       ├───────────────────┼───────────────────┤
       │                   │                   │
       ▼                   ▼                   ▼
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│Inventory Svc │    │ Billing Svc  │    │Collection Svc│
│   :3004      │    │   :3005      │    │   :3006      │
└──────┬───────┘    └──────┬───────┘    └──────┬───────┘
       │                   │                   │
       └───────────────────┴───────────────────┘
                            │
        ┌───────────────────┼───────────────────┐
        │                   │                   │
        ▼                   ▼                   ▼
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│  PostgreSQL  │    │    Redis     │    │   S3/Spaces  │
│   Database   │    │    Cache     │    │   Storage    │
└──────────────┘    └──────────────┘    └──────────────┘
        │                   │                   │
        ▼                   ▼                   ▼
┌──────────────────────────────────────────────────────┐
│         Message Queue (RabbitMQ / AWS SQS)           │
└──────────────────────────────────────────────────────┘
        │
        ▼
┌──────────────────────────────────────────────────────┐
│     Background Workers (Bull / Node cron)            │
│  - Email notifications                               │
│  - Push notifications                                │
│  - Report generation                                 │
│  - Data cleanup                                      │
└──────────────────────────────────────────────────────┘
```

---

## 🏛️ Arquitectura de Microservicios Detallada

### Principios de Diseño

1. **Single Responsibility** - Cada servicio tiene una única responsabilidad
2. **Loose Coupling** - Servicios independientes con APIs bien definidas
3. **High Cohesion** - Funcionalidades relacionadas agrupadas
4. **API-First** - Contratos de API definidos primero (OpenAPI)
5. **Database per Service** - Cada servicio con su propia BD (schemas separados)
6. **Event-Driven** - Comunicación asíncrona mediante eventos cuando sea apropiado

---

## 📦 Estructura de Proyecto (Monorepo Recomendado)

```text
symticketscctv/
│
├── apps/
│   ├── api-gateway/              # Kong configuración
│   │   ├── kong.yml
│   │   └── plugins/
│   │
│   ├── auth-service/             # Servicio de autenticación
│   │   ├── src/
│   │   │   ├── modules/
│   │   │   │   ├── auth/
│   │   │   │   ├── users/
│   │   │   │   └── roles/
│   │   │   ├── common/
│   │   │   │   ├── decorators/
│   │   │   │   ├── guards/
│   │   │   │   ├── filters/
│   │   │   │   └── interceptors/
│   │   │   ├── config/
│   │   │   └── main.ts
│   │   ├── prisma/
│   │   │   └── schema.prisma
│   │   ├── test/
│   │   ├── Dockerfile
│   │   └── package.json
│   │
│   ├── policies-service/         # Servicio de pólizas
│   │   └── [estructura similar]
│   │
│   ├── tickets-service/          # Servicio de tickets
│   │   └── [estructura similar]
│   │
│   ├── inventory-service/        # Servicio de inventario
│   │   └── [estructura similar]
│   │
│   ├── billing-service/          # Servicio de facturación
│   │   └── [estructura similar]
│   │
│   ├── collection-service/       # Servicio de cobranza
│   │   └── [estructura similar]
│   │
│   ├── notifications-service/    # Servicio de notificaciones
│   │   └── [estructura similar]
│   │
│   ├── web-admin/                # Panel web administrativo
│   │   ├── src/
│   │   │   ├── components/
│   │   │   │   ├── common/
│   │   │   │   ├── layout/
│   │   │   │   └── features/
│   │   │   ├── pages/
│   │   │   ├── services/
│   │   │   ├── store/
│   │   │   ├── hooks/
│   │   │   ├── utils/
│   │   │   └── App.tsx
│   │   ├── public/
│   │   ├── package.json
│   │   └── vite.config.ts
│   │
│   └── mobile-app/               # Aplicación móvil
│       ├── src/
│       │   ├── screens/
│       │   ├── components/
│       │   ├── navigation/
│       │   ├── services/
│       │   ├── store/
│       │   ├── hooks/
│       │   ├── utils/
│       │   └── App.tsx
│       ├── assets/
│       ├── app.json
│       └── package.json
│
├── packages/                     # Shared libraries
│   ├── shared-types/             # TypeScript types compartidos
│   │   ├── src/
│   │   │   ├── entities/
│   │   │   ├── dtos/
│   │   │   └── enums/
│   │   └── package.json
│   │
│   ├── shared-utils/             # Utilidades compartidas
│   │   ├── src/
│   │   │   ├── validators/
│   │   │   ├── formatters/
│   │   │   └── helpers/
│   │   └── package.json
│   │
│   └── shared-ui/                # Componentes UI compartidos
│       ├── src/
│       │   └── components/
│       └── package.json
│
├── infrastructure/               # IaC y configuración
│   ├── terraform/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── modules/
│   ├── kubernetes/
│   │   ├── namespaces/
│   │   ├── deployments/
│   │   ├── services/
│   │   └── ingress/
│   └── docker/
│       └── docker-compose.yml
│
├── scripts/                      # Scripts de utilidad
│   ├── setup.sh
│   ├── deploy.sh
│   └── seed-data.ts
│
├── docs/                         # Documentación
│   ├── api/
│   ├── architecture/
│   └── user-guides/
│
├── .github/
│   └── workflows/
│       ├── ci.yml
│       ├── cd-staging.yml
│       └── cd-production.yml
│
├── nx.json                       # Nx configuration (para monorepo)
├── package.json
├── turbo.json                    # Turborepo config (alternativa)
└── README.md
```

---

## 🔐 Modelo de Seguridad Detallado

### Flujo de Autenticación JWT

```text
┌─────────┐                         ┌──────────────┐
│ Client  │                         │Auth Service  │
└────┬────┘                         └──────┬───────┘
     │                                     │
     │ POST /auth/login                    │
     │ { email, password }                 │
     ├────────────────────────────────────>│
     │                                     │
     │                    ┌────────────────┤
     │                    │ Validate       │
     │                    │ credentials    │
     │                    └────────────────┤
     │                                     │
     │                    ┌────────────────┤
     │                    │ Generate JWT   │
     │                    │ + RefreshToken │
     │                    └────────────────┤
     │                                     │
     │<────────────────────────────────────┤
     │ { accessToken, refreshToken }       │
     │                                     │
     │                                     │
     │ GET /tickets (with Bearer token)    │
     ├────────────────────────────────────>│
     │                                     │
     │                    ┌────────────────┤
     │                    │ Verify JWT     │
     │                    │ Check perms    │
     │                    └────────────────┤
     │                                     │
     │<────────────────────────────────────┤
     │ { data: [...] }                     │
     │                                     │
```

### Gestión de Permisos (RBAC)

```typescript
// Definición de permisos
enum Permission {
  // Users
  USERS_CREATE = 'users:create',
  USERS_READ = 'users:read',
  USERS_UPDATE = 'users:update',
  USERS_DELETE = 'users:delete',
  
  // Policies
  POLICIES_CREATE = 'policies:create',
  POLICIES_READ = 'policies:read',
  POLICIES_UPDATE = 'policies:update',
  POLICIES_DELETE = 'policies:delete',
  
  // Tickets
  TICKETS_CREATE = 'tickets:create',
  TICKETS_READ = 'tickets:read',
  TICKETS_UPDATE = 'tickets:update',
  TICKETS_ASSIGN = 'tickets:assign',
  TICKETS_CLOSE = 'tickets:close',
  
  // Invoices
  INVOICES_CREATE = 'invoices:create',
  INVOICES_READ = 'invoices:read',
  INVOICES_STAMP = 'invoices:stamp',
  
  // Payments
  PAYMENTS_CREATE = 'payments:create',
  PAYMENTS_READ = 'payments:read',
  
  // Inventory
  INVENTORY_CREATE = 'inventory:create',
  INVENTORY_READ = 'inventory:read',
  INVENTORY_UPDATE = 'inventory:update',
  INVENTORY_DELETE = 'inventory:delete',
}

// Definición de roles con sus permisos
const RolePermissions = {
  SUPER_ADMIN: Object.values(Permission), // Todos los permisos
  
  ADMIN: [
    Permission.USERS_READ,
    Permission.USERS_CREATE,
    Permission.USERS_UPDATE,
    Permission.POLICIES_CREATE,
    Permission.POLICIES_READ,
    Permission.POLICIES_UPDATE,
    Permission.TICKETS_READ,
    Permission.TICKETS_ASSIGN,
    Permission.INVOICES_READ,
    Permission.PAYMENTS_READ,
    Permission.INVENTORY_READ,
  ],
  
  SALES: [
    Permission.POLICIES_CREATE,
    Permission.POLICIES_READ,
    Permission.POLICIES_UPDATE,
    Permission.TICKETS_READ,
    Permission.INVENTORY_READ,
  ],
  
  BILLING: [
    Permission.INVOICES_CREATE,
    Permission.INVOICES_READ,
    Permission.INVOICES_STAMP,
    Permission.PAYMENTS_CREATE,
    Permission.PAYMENTS_READ,
  ],
  
  TECHNICIAN: [
    Permission.TICKETS_READ,
    Permission.TICKETS_UPDATE,
    Permission.INVENTORY_READ,
    Permission.INVENTORY_UPDATE,
  ],
  
  CLIENT: [
    Permission.TICKETS_CREATE,
    Permission.TICKETS_READ,
    Permission.INVOICES_READ,
    Permission.INVENTORY_READ,
  ],
};

// Guard para proteger rutas
@UseGuards(PermissionsGuard)
@RequirePermissions(Permission.POLICIES_CREATE)
@Post('policies')
async createPolicy() {
  // ...
}
```

---

## 🗄️ Modelo de Datos Completo (Multi-Tenant)

### Estrategia Multi-Tenant

| Aspecto | Implementación |
| ------- | -------------- |
| **Estrategia** | Shared Schema con columna `company_id` en tablas de negocio |
| **Aislamiento de Datos** | Filtros WHERE company_id en todas las queries + Índices compuestos |
| **Catálogos Globales** | Tablas de configuración y metadatos sin company_id |
| **Row-Level Security** | Opcional con políticas PostgreSQL RLS |
| **Middleware** | Validación de company_id en capa de aplicación (Gin) |
| **Relación Usuario-Compañía** | Tabla `company_users` con roles específicos por tenant |

#### Ventajas de esta Estrategia

1. **Eficiencia de Recursos**: Una sola base de datos y schema para todos los tenants
2. **Mantenimiento Simplificado**: Migraciones y backups centralizados
3. **Escalabilidad**: Agregar nuevos tenants sin provisionar infraestructura adicional
4. **Análisis Cross-Tenant**: Reportes y estadísticas globales cuando sea necesario
5. **Seguridad Robusta**: Aislamiento a nivel de query + RLS opcional como capa extra

#### Consideraciones de Seguridad

- **Validación Obligatoria**: Todas las queries DEBEN incluir `company_id`
- **Context Injection**: El `company_id` se obtiene del JWT del usuario autenticado
- **Índices Compuestos**: `(company_id, status)`, `(company_id, created_at)` para rendimiento
- **Auditoría**: Logs de acceso con company_id para trazabilidad

### Schema PostgreSQL Multi-Tenant

```sql
-- ============================================
-- TABLA PRINCIPAL: COMPANIES (TENANTS)
-- ============================================
CREATE TABLE companies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    legal_name VARCHAR(255),
    rfc VARCHAR(13) UNIQUE,
    email VARCHAR(255),
    phone VARCHAR(20),
    address TEXT,
    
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

CREATE INDEX idx_companies_rfc ON companies(rfc);
CREATE INDEX idx_companies_subscription_status ON companies(subscription_status);

-- ============================================
-- RELACIÓN USUARIO-COMPAÑÍA (MULTI-TENANT)
-- ============================================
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

CREATE INDEX idx_company_users_user_id ON company_users(user_id);
CREATE INDEX idx_company_users_role ON company_users(role);

-- ============================================
-- TABLAS DE NEGOCIO CON company_id
-- ============================================

-- TICKETS (con isolación multi-tenant)
CREATE TABLE tickets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    policy_id UUID NOT NULL,
    client_id UUID NOT NULL,
    technician_id UUID,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    status VARCHAR(50) DEFAULT 'pending',
    priority VARCHAR(20) DEFAULT 'medium',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Índices compuestos para multi-tenancy
CREATE INDEX idx_tickets_company_status ON tickets(company_id, status);
CREATE INDEX idx_tickets_company_priority ON tickets(company_id, priority DESC);
CREATE INDEX idx_tickets_company_created_at ON tickets(company_id, created_at DESC);

-- POLICIES (Pólizas por compañía)
CREATE TABLE policies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    policy_number VARCHAR(100) UNIQUE NOT NULL,
    client_id UUID NOT NULL,
    coverage_type VARCHAR(100),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    status VARCHAR(50) DEFAULT 'active',
    annual_cost DECIMAL(10,2),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_policies_company_status ON policies(company_id, status);

-- EQUIPMENT (Inventario CCTV por compañía)
CREATE TABLE equipment (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    policy_id UUID NOT NULL REFERENCES policies(id) ON DELETE CASCADE,
    equipment_type VARCHAR(100) NOT NULL,  -- camera, dvr, nvr, monitor, sensor
    brand VARCHAR(100),
    model VARCHAR(100),
    serial_number VARCHAR(100) UNIQUE,
    location_name VARCHAR(255),
    location_address TEXT,
    location_lat DECIMAL(10,8),
    location_lng DECIMAL(11,8),
    status VARCHAR(50) DEFAULT 'active',
    installation_date DATE,
    last_maintenance_date DATE,
    next_maintenance_date DATE,
    specifications JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_equipment_company_status ON equipment(company_id, status);
CREATE INDEX idx_equipment_company_type ON equipment(company_id, equipment_type);
CREATE INDEX idx_equipment_policy_id ON equipment(policy_id);

-- CLIENTS (Clientes por compañía)
CREATE TABLE clients (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255),
    phone VARCHAR(20),
    address TEXT,
    client_type VARCHAR(50) DEFAULT 'individual',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_clients_company_id ON clients(company_id);
```

### Flujo de Autenticación Multi-Tenant

```text
1. Usuario hace login → Auth Service valida credenciales
2. Auth Service genera JWT con claims:
   {
     "user_id": "uuid",
     "email": "user@example.com",
     "companies": [
       {
         "company_id": "uuid",
         "role": "admin",
         "permissions": [...]
       }
     ],
     "current_company_id": "uuid"  ← Compañía activa
   }
3. Frontend envía JWT en header: Authorization: Bearer <token>
4. Middleware Go extrae company_id del JWT
5. Todas las queries incluyen: WHERE company_id = $1
6. Validación: user tiene acceso a company_id solicitado
```

### Ejemplo de Middleware Go para Multi-Tenancy

```go
// middleware/tenant.go
package middleware

import (
    "net/http"
    "github.com/gin-gonic/gin"
    "github.com/golang-jwt/jwt/v5"
)

// TenantMiddleware extrae y valida company_id del JWT
func TenantMiddleware() gin.HandlerFunc {
    return func(c *gin.Context) {
        // 1. Extraer claims del JWT (ya validado por AuthMiddleware)
        claims := c.MustGet("claims").(jwt.MapClaims)
        
        // 2. Obtener company_id del claim
        companyID, ok := claims["current_company_id"].(string)
        if !ok || companyID == "" {
            c.JSON(http.StatusUnauthorized, gin.H{
                "error": "company_id not found in token",
            })
            c.Abort()
            return
        }
        
        // 3. Validar que el usuario tiene acceso a esta compañía
        companies := claims["companies"].([]interface{})
        hasAccess := false
        for _, comp := range companies {
            compData := comp.(map[string]interface{})
            if compData["company_id"] == companyID {
                hasAccess = true
                c.Set("user_role", compData["role"])
                break
            }
        }
        
        if !hasAccess {
            c.JSON(http.StatusForbidden, gin.H{
                "error": "no access to this company",
            })
            c.Abort()
            return
        }
        
        // 4. Inyectar company_id en el contexto
        c.Set("company_id", companyID)
        c.Next()
    }
}

// GetCompanyID helper para extraer company_id del contexto
func GetCompanyID(c *gin.Context) string {
    return c.GetString("company_id")
}
```

### Uso en Handlers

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
    companyID := middleware.GetCompanyID(c)  // Extraer del contexto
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
    
    tickets, err := h.repo.ListByStatus(c.Request.Context(), companyID, status)
    if err != nil {
        c.JSON(500, gin.H{"error": "failed to list tickets"})
        return
    }
    
    c.JSON(200, tickets)
}
```

### Row-Level Security (RLS) - Opcional

Para una capa adicional de seguridad, PostgreSQL RLS puede activarse:

```sql
-- Habilitar RLS en tablas
ALTER TABLE tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE policies ENABLE ROW LEVEL SECURITY;
ALTER TABLE equipment ENABLE ROW LEVEL SECURITY;

-- Crear políticas de aislamiento
CREATE POLICY company_isolation_policy ON tickets
    USING (company_id = current_setting('app.current_company_id', TRUE)::uuid);

CREATE POLICY company_isolation_policy ON policies
    USING (company_id = current_setting('app.current_company_id', TRUE)::uuid);

CREATE POLICY company_isolation_policy ON equipment
    USING (company_id = current_setting('app.current_company_id', TRUE)::uuid);
```

```go
// En la capa de base de datos, setear el company_id
db.Exec("SET app.current_company_id = $1", companyID)
```

**Nota**: RLS añade overhead de rendimiento. Evaluar según requisitos de seguridad vs performance.

---

## 🗄️ Schema Completo de Base de Datos

### AUTH SCHEMA (Multi-Tenant)

```sql
-- ============================================
-- TENANTS SCHEMA (Proveedores/Marcas)
-- ============================================
CREATE TABLE public.tenants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,              -- "SymSecurity", "VideoGuard"
    slug VARCHAR(100) UNIQUE NOT NULL,       -- "symsecurity" (subdominios)
    domain VARCHAR(255),                     -- "portal.symsecurity.com"
    logo_url TEXT,
    primary_color VARCHAR(7) DEFAULT '#1976D2',
    is_active BOOLEAN DEFAULT true,
    settings JSONB DEFAULT '{}',
    subscription_plan VARCHAR(50) DEFAULT 'basic',
    max_users INT DEFAULT 10,
    max_clients INT DEFAULT 50,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_tenants_slug ON public.tenants(slug);
CREATE INDEX idx_tenants_is_active ON public.tenants(is_active);

-- ============================================
-- AUTH SCHEMA (Multi-Tenant)
-- ============================================
CREATE SCHEMA IF NOT EXISTS auth;

CREATE TABLE auth.users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    email VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    is_active BOOLEAN DEFAULT true,
    email_verified BOOLEAN DEFAULT false,
    last_login_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(tenant_id, email)  -- Email único por tenant
);

CREATE TABLE auth.roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID REFERENCES public.tenants(id),  -- NULL = rol de sistema
    name VARCHAR(50) NOT NULL,
    description TEXT,
    is_system BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(tenant_id, name)
);

CREATE TABLE auth.permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(100) UNIQUE NOT NULL,  -- Global, sin tenant
    description TEXT,
    module VARCHAR(50),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE auth.role_permissions (
    role_id UUID REFERENCES auth.roles(id) ON DELETE CASCADE,
    permission_id UUID REFERENCES auth.permissions(id) ON DELETE CASCADE,
    PRIMARY KEY (role_id, permission_id)
);

CREATE TABLE auth.user_roles (
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    role_id UUID REFERENCES auth.roles(id) ON DELETE CASCADE,
    PRIMARY KEY (user_id, role_id)
);

CREATE TABLE auth.refresh_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    token TEXT NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Índices Multi-Tenant
CREATE INDEX idx_users_tenant ON auth.users(tenant_id);
CREATE INDEX idx_users_tenant_email ON auth.users(tenant_id, email);
CREATE INDEX idx_users_tenant_active ON auth.users(tenant_id, is_active);
CREATE INDEX idx_roles_tenant ON auth.roles(tenant_id);
CREATE INDEX idx_refresh_tokens_user ON auth.refresh_tokens(user_id);
CREATE INDEX idx_refresh_tokens_expires ON auth.refresh_tokens(expires_at);

-- ============================================
-- POLICIES SCHEMA (Multi-Tenant)
-- ============================================
CREATE SCHEMA IF NOT EXISTS policies;

CREATE TABLE policies.clients (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    company_name VARCHAR(255) NOT NULL,
    rfc VARCHAR(13),
    address TEXT,
    city VARCHAR(100),
    state VARCHAR(100),
    postal_code VARCHAR(10),
    country VARCHAR(100) DEFAULT 'México',
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE policies.client_contacts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    client_id UUID REFERENCES policies.clients(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    position VARCHAR(100),
    email VARCHAR(255),
    phone VARCHAR(20),
    is_primary BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE policies.coverage_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID REFERENCES public.tenants(id),  -- NULL = plan global
    name VARCHAR(100) NOT NULL,
    description TEXT,
    preventive_visits_per_year INT DEFAULT 0,
    emergency_response_time_hours INT,
    includes_parts BOOLEAN DEFAULT false,
    includes_labor BOOLEAN DEFAULT true,
    monthly_price DECIMAL(10,2),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TYPE policy_status AS ENUM ('draft', 'active', 'suspended', 'expired', 'cancelled');

CREATE TABLE policies.policies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    policy_number VARCHAR(50) NOT NULL,
    client_id UUID REFERENCES policies.clients(id),
    coverage_plan_id UUID REFERENCES policies.coverage_plans(id),
    status policy_status DEFAULT 'draft',
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    monthly_payment DECIMAL(10,2) NOT NULL,
    payment_day INT CHECK (payment_day BETWEEN 1 AND 31),
    notes TEXT,
    created_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(tenant_id, policy_number)  -- Número único por tenant
);

CREATE TABLE policies.policy_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    policy_id UUID REFERENCES policies.policies(id),
    action VARCHAR(50),
    previous_status policy_status,
    new_status policy_status,
    notes TEXT,
    created_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Índices Multi-Tenant para Policies
CREATE INDEX idx_clients_tenant ON policies.clients(tenant_id);
CREATE INDEX idx_clients_tenant_active ON policies.clients(tenant_id, is_active);
CREATE INDEX idx_client_contacts_tenant ON policies.client_contacts(tenant_id);
CREATE INDEX idx_coverage_plans_tenant ON policies.coverage_plans(tenant_id);
CREATE INDEX idx_policies_tenant ON policies.policies(tenant_id);
CREATE INDEX idx_policies_tenant_status ON policies.policies(tenant_id, status);
CREATE INDEX idx_policies_client ON policies.policies(client_id);
CREATE INDEX idx_policy_history_tenant ON policies.policy_history(tenant_id);

-- ============================================
-- INVENTORY SCHEMA (Parcialmente Multi-Tenant)
-- Catálogos GLOBALES (sin tenant_id): equipment_types, brands, models
-- Datos de negocio con tenant_id: equipment, maintenance_history
-- ============================================
CREATE SCHEMA IF NOT EXISTS inventory;

-- Catálogos GLOBALES (compartidos por todos los tenants)
CREATE TABLE inventory.equipment_types (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    icon VARCHAR(50),  -- Para UI
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE inventory.brands (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) UNIQUE NOT NULL,
    logo_url TEXT,
    website VARCHAR(255),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE inventory.models (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    brand_id UUID REFERENCES inventory.brands(id),
    equipment_type_id UUID REFERENCES inventory.equipment_types(id),
    name VARCHAR(100) NOT NULL,
    part_number VARCHAR(100),
    specifications JSONB,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(brand_id, name)
);

CREATE TYPE equipment_status AS ENUM ('active', 'inactive', 'faulty', 'under_maintenance', 'retired');

-- Tablas MULTI-TENANT (datos de negocio)
CREATE TABLE inventory.equipment (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    client_id UUID REFERENCES policies.clients(id),
    model_id UUID REFERENCES inventory.models(id),
    equipment_type_id UUID REFERENCES inventory.equipment_types(id),
    serial_number VARCHAR(100),
    ip_address INET,
    mac_address MACADDR,
    status equipment_status DEFAULT 'active',
    installation_date DATE,
    warranty_expiry_date DATE,
    location_description TEXT,
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE inventory.maintenance_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    equipment_id UUID REFERENCES inventory.equipment(id),
    service_date DATE NOT NULL,
    service_type VARCHAR(50),
    performed_by UUID REFERENCES auth.users(id),
    description TEXT,
    parts_replaced JSONB,
    next_service_date DATE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Índices para Catálogos Globales
CREATE INDEX idx_models_brand ON inventory.models(brand_id);
CREATE INDEX idx_models_equipment_type ON inventory.models(equipment_type_id);

-- Índices Multi-Tenant para Inventory
CREATE INDEX idx_equipment_tenant ON inventory.equipment(tenant_id);
CREATE INDEX idx_equipment_tenant_client ON inventory.equipment(tenant_id, client_id);
CREATE INDEX idx_equipment_tenant_status ON inventory.equipment(tenant_id, status);
CREATE INDEX idx_equipment_serial ON inventory.equipment(serial_number);
CREATE INDEX idx_maintenance_history_tenant ON inventory.maintenance_history(tenant_id);
CREATE INDEX idx_maintenance_history_equipment ON inventory.maintenance_history(equipment_id);

-- ============================================
-- TICKETS SCHEMA (Multi-Tenant)
-- ============================================
CREATE SCHEMA IF NOT EXISTS tickets;

CREATE TYPE ticket_type AS ENUM ('preventive', 'corrective', 'emergency', 'installation');
CREATE TYPE ticket_priority AS ENUM ('low', 'medium', 'high', 'critical');
CREATE TYPE ticket_status AS ENUM ('open', 'assigned', 'in_progress', 'pending_parts', 'completed', 'cancelled');

CREATE TABLE tickets.tickets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    ticket_number VARCHAR(50) NOT NULL,
    client_id UUID REFERENCES policies.clients(id),
    equipment_id UUID REFERENCES inventory.equipment(id),
    type ticket_type NOT NULL,
    priority ticket_priority DEFAULT 'medium',
    status ticket_status DEFAULT 'open',
    title VARCHAR(255) NOT NULL,
    description TEXT,
    reported_by UUID REFERENCES auth.users(id),
    assigned_to UUID REFERENCES auth.users(id),
    scheduled_date TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    sla_deadline TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(tenant_id, ticket_number)
);

CREATE TABLE tickets.ticket_assignments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    ticket_id UUID REFERENCES tickets.tickets(id) ON DELETE CASCADE,
    technician_id UUID REFERENCES auth.users(id),
    assigned_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    accepted_at TIMESTAMPTZ,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    is_active BOOLEAN DEFAULT true
);

CREATE TABLE tickets.ticket_comments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    ticket_id UUID REFERENCES tickets.tickets(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id),
    comment TEXT NOT NULL,
    is_internal BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE tickets.ticket_evidences (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    ticket_id UUID REFERENCES tickets.tickets(id) ON DELETE CASCADE,
    file_url TEXT NOT NULL,
    file_type VARCHAR(50),
    file_size INT,
    description TEXT,
    uploaded_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE tickets.ticket_timeline (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    ticket_id UUID REFERENCES tickets.tickets(id) ON DELETE CASCADE,
    event_type VARCHAR(50),
    description TEXT,
    user_id UUID REFERENCES auth.users(id),
    metadata JSONB,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Índices Multi-Tenant para Tickets
CREATE INDEX idx_tickets_tenant ON tickets.tickets(tenant_id);
CREATE INDEX idx_tickets_tenant_status ON tickets.tickets(tenant_id, status);
CREATE INDEX idx_tickets_tenant_priority ON tickets.tickets(tenant_id, priority);
CREATE INDEX idx_tickets_client ON tickets.tickets(client_id);
CREATE INDEX idx_tickets_sla ON tickets.tickets(sla_deadline) WHERE status NOT IN ('completed', 'cancelled');
CREATE INDEX idx_ticket_assignments_tenant ON tickets.ticket_assignments(tenant_id);
CREATE INDEX idx_ticket_assignments_technician ON tickets.ticket_assignments(technician_id);
CREATE INDEX idx_ticket_comments_tenant ON tickets.ticket_comments(tenant_id);
CREATE INDEX idx_ticket_evidences_tenant ON tickets.ticket_evidences(tenant_id);
CREATE INDEX idx_ticket_timeline_tenant ON tickets.ticket_timeline(tenant_id);

-- ============================================
-- BILLING SCHEMA (Multi-Tenant)
-- ============================================
CREATE SCHEMA IF NOT EXISTS billing;

CREATE TYPE invoice_status AS ENUM ('draft', 'pending', 'stamped', 'paid', 'cancelled');

CREATE TABLE billing.invoices (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    invoice_number VARCHAR(50) NOT NULL,
    client_id UUID REFERENCES policies.clients(id),
    policy_id UUID REFERENCES policies.policies(id),
    status invoice_status DEFAULT 'draft',
    issue_date DATE NOT NULL,
    due_date DATE NOT NULL,
    subtotal DECIMAL(12,2) NOT NULL,
    tax_amount DECIMAL(12,2) NOT NULL,
    total DECIMAL(12,2) NOT NULL,
    currency VARCHAR(3) DEFAULT 'MXN',
    cfdi_uuid VARCHAR(100),
    xml_url TEXT,
    pdf_url TEXT,
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(tenant_id, invoice_number)
);

CREATE TABLE billing.invoice_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    invoice_id UUID REFERENCES billing.invoices(id) ON DELETE CASCADE,
    description TEXT NOT NULL,
    quantity DECIMAL(10,2) DEFAULT 1,
    unit_price DECIMAL(12,2) NOT NULL,
    tax_rate DECIMAL(5,2) DEFAULT 16.00,
    amount DECIMAL(12,2) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Índices Multi-Tenant para Billing
CREATE INDEX idx_invoices_tenant ON billing.invoices(tenant_id);
CREATE INDEX idx_invoices_tenant_status ON billing.invoices(tenant_id, status);
CREATE INDEX idx_invoices_tenant_dates ON billing.invoices(tenant_id, issue_date, due_date);
CREATE INDEX idx_invoices_client ON billing.invoices(client_id);
CREATE INDEX idx_invoice_items_tenant ON billing.invoice_items(tenant_id);

-- ============================================
-- COLLECTION SCHEMA (Multi-Tenant)
-- ============================================
CREATE SCHEMA IF NOT EXISTS collection;

CREATE TYPE payment_method AS ENUM ('cash', 'transfer', 'check', 'card', 'paypal', 'stripe');
CREATE TYPE payment_status AS ENUM ('pending', 'completed', 'failed', 'refunded');

CREATE TABLE collection.payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    payment_reference VARCHAR(100) NOT NULL,
    invoice_id UUID REFERENCES billing.invoices(id),
    client_id UUID REFERENCES policies.clients(id),
    amount DECIMAL(12,2) NOT NULL,
    payment_method payment_method NOT NULL,
    status payment_status DEFAULT 'pending',
    transaction_id VARCHAR(255),
    payment_date DATE NOT NULL,
    notes TEXT,
    created_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(tenant_id, payment_reference)
);

CREATE TABLE collection.account_statements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    client_id UUID REFERENCES policies.clients(id),
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    opening_balance DECIMAL(12,2) DEFAULT 0,
    charges DECIMAL(12,2) DEFAULT 0,
    payments DECIMAL(12,2) DEFAULT 0,
    closing_balance DECIMAL(12,2) DEFAULT 0,
    generated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Índices Multi-Tenant para Collection
CREATE INDEX idx_payments_tenant ON collection.payments(tenant_id);
CREATE INDEX idx_payments_tenant_status ON collection.payments(tenant_id, status);
CREATE INDEX idx_payments_invoice ON collection.payments(invoice_id);
CREATE INDEX idx_payments_client ON collection.payments(client_id);
CREATE INDEX idx_payments_date ON collection.payments(payment_date);
CREATE INDEX idx_account_statements_tenant ON collection.account_statements(tenant_id);
CREATE INDEX idx_account_statements_client ON collection.account_statements(client_id);

-- ============================================
-- INDICES PARA OPTIMIZACIÓN
-- ============================================

-- Auth
CREATE INDEX idx_users_email ON auth.users(email);
CREATE INDEX idx_users_is_active ON auth.users(is_active);
CREATE INDEX idx_refresh_tokens_user ON auth.refresh_tokens(user_id);
CREATE INDEX idx_refresh_tokens_expires ON auth.refresh_tokens(expires_at);

-- Policies
CREATE INDEX idx_clients_company ON policies.clients(company_name);
CREATE INDEX idx_policies_client ON policies.policies(client_id);
CREATE INDEX idx_policies_status ON policies.policies(status);
CREATE INDEX idx_policies_dates ON policies.policies(start_date, end_date);

-- Inventory
CREATE INDEX idx_equipment_client ON inventory.equipment(client_id);
CREATE INDEX idx_equipment_status ON inventory.equipment(status);
CREATE INDEX idx_equipment_serial ON inventory.equipment(serial_number);

-- Tickets
CREATE INDEX idx_tickets_client ON tickets.tickets(client_id);
CREATE INDEX idx_tickets_status ON tickets.tickets(status);
CREATE INDEX idx_tickets_priority ON tickets.tickets(priority);
CREATE INDEX idx_tickets_created ON tickets.tickets(created_at);
CREATE INDEX idx_ticket_assignments_technician ON tickets.ticket_assignments(technician_id);
CREATE INDEX idx_ticket_assignments_active ON tickets.ticket_assignments(is_active);

-- Billing
CREATE INDEX idx_invoices_client ON billing.invoices(client_id);
CREATE INDEX idx_invoices_status ON billing.invoices(status);
CREATE INDEX idx_invoices_dates ON billing.invoices(issue_date, due_date);

-- Collection
CREATE INDEX idx_payments_client ON collection.payments(client_id);
CREATE INDEX idx_payments_invoice ON collection.payments(invoice_id);
CREATE INDEX idx_payments_status ON collection.payments(status);
CREATE INDEX idx_payments_date ON collection.payments(payment_date);
```

---

## 🔄 Comunicación entre Servicios

### Sincrónica (REST)

```text
Cliente → API Gateway → Servicio específico
```

### Asincrónica (Event-Driven)

```text
Servicio A → Message Queue → Servicio B
```

### Ejemplos de Eventos

```typescript
// events/ticket-events.ts
export enum TicketEvents {
  TICKET_CREATED = 'ticket.created',
  TICKET_ASSIGNED = 'ticket.assigned',
  TICKET_STATUS_CHANGED = 'ticket.status_changed',
  TICKET_COMPLETED = 'ticket.completed',
}

// Publicar evento
await eventBus.publish(TicketEvents.TICKET_CREATED, {
  ticketId: '123',
  clientId: '456',
  type: 'corrective',
  priority: 'high',
});

// Suscribirse a evento (en Notifications Service)
@OnEvent(TicketEvents.TICKET_CREATED)
async handleTicketCreated(payload: TicketCreatedEvent) {
  // Enviar notificación al cliente
  await this.sendPushNotification(payload.clientId, {
    title: 'Nuevo ticket creado',
    body: `Ticket #${payload.ticketId} ha sido registrado`,
  });
}
```

---

## 📱 Arquitectura de la Aplicación Móvil

### Estructura de Navegación

```text
App
│
├── Auth Stack (No autenticado)
│   ├── Login
│   ├── Register
│   └── ForgotPassword
│
└── Main Stack (Autenticado)
    │
    ├── Tab Navigator (Cliente)
    │   ├── Home (Dashboard)
    │   ├── Inventory (Lista de equipos)
    │   ├── Tickets (Mis tickets)
    │   ├── Documents (Pólizas y facturas)
    │   └── Profile
    │
    └── Tab Navigator (Técnico)
        ├── Home (Dashboard técnico)
        ├── Assigned Tickets
        ├── Route Map
        └── Profile
```

### Estado Global (Zustand)

```typescript
// stores/authStore.ts
interface AuthState {
  user: User | null;
  accessToken: string | null;
  refreshToken: string | null;
  isAuthenticated: boolean;
  login: (credentials: LoginDto) => Promise<void>;
  logout: () => void;
  refreshAccessToken: () => Promise<void>;
}

// stores/ticketsStore.ts
interface TicketsState {
  tickets: Ticket[];
  loading: boolean;
  error: string | null;
  fetchTickets: () => Promise<void>;
  createTicket: (data: CreateTicketDto) => Promise<void>;
  updateTicketStatus: (id: string, status: TicketStatus) => Promise<void>;
}

// stores/inventoryStore.ts
interface InventoryState {
  equipment: Equipment[];
  loading: boolean;
  fetchEquipment: () => Promise<void>;
  getEquipmentById: (id: string) => Equipment | undefined;
}
```

---

## 🧪 Estrategia de Testing

### Unit Tests (Jest)

```typescript
// auth.service.spec.ts
describe('AuthService', () => {
  let service: AuthService;
  let userRepository: Repository<User>;

  beforeEach(async () => {
    const module = await Test.createTestingModule({
      providers: [
        AuthService,
        {
          provide: getRepositoryToken(User),
          useClass: Repository,
        },
      ],
    }).compile();

    service = module.get<AuthService>(AuthService);
    userRepository = module.get<Repository<User>>(getRepositoryToken(User));
  });

  describe('login', () => {
    it('should return tokens for valid credentials', async () => {
      const mockUser = { /* ... */ };
      jest.spyOn(userRepository, 'findOne').mockResolvedValue(mockUser);
      
      const result = await service.login({
        email: 'test@example.com',
        password: 'password123',
      });

      expect(result).toHaveProperty('accessToken');
      expect(result).toHaveProperty('refreshToken');
    });

    it('should throw UnauthorizedException for invalid credentials', async () => {
      jest.spyOn(userRepository, 'findOne').mockResolvedValue(null);

      await expect(
        service.login({ email: 'test@example.com', password: 'wrong' })
      ).rejects.toThrow(UnauthorizedException);
    });
  });
});
```

### Integration Tests

```typescript
// tickets.e2e.spec.ts
describe('Tickets API (e2e)', () => {
  let app: INestApplication;
  let accessToken: string;

  beforeAll(async () => {
    const moduleFixture = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication();
    await app.init();

    // Authenticate
    const loginResponse = await request(app.getHttpServer())
      .post('/auth/login')
      .send({ email: 'test@example.com', password: 'password' });
    
    accessToken = loginResponse.body.accessToken;
  });

  it('/tickets (POST)', () => {
    return request(app.getHttpServer())
      .post('/tickets')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        title: 'Test ticket',
        description: 'Test description',
        priority: 'high',
        type: 'corrective',
      })
      .expect(201)
      .expect((res) => {
        expect(res.body).toHaveProperty('id');
        expect(res.body.title).toBe('Test ticket');
      });
  });
});
```

---

## 🚀 CI/CD Pipeline

### GitHub Actions Workflow

```yaml
# .github/workflows/ci.yml
name: CI

on:
  push:
    branches: [main, develop]
  pull_request:
    branches: [main, develop]

jobs:
  test:
    runs-on: ubuntu-latest
    
    services:
      postgres:
        image: postgres:16
        env:
          POSTGRES_PASSWORD: postgres
          POSTGRES_DB: test_db
        options: >-
          --health-cmd pg_isready
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5
      
      redis:
        image: redis:7
        options: >-
          --health-cmd "redis-cli ping"
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5

    steps:
      - uses: actions/checkout@v3
      
      - name: Setup Node.js
        uses: actions/setup-node@v3
        with:
          node-version: '20'
          cache: 'npm'
      
      - name: Install dependencies
        run: npm ci
      
      - name: Run linter
        run: npm run lint
      
      - name: Run unit tests
        run: npm run test:cov
      
      - name: Run integration tests
        run: npm run test:e2e
      
      - name: Upload coverage
        uses: codecov/codecov-action@v3

  build:
    needs: test
    runs-on: ubuntu-latest
    
    steps:
      - uses: actions/checkout@v3
      
      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v2
      
      - name: Login to Container Registry
        uses: docker/login-action@v2
        with:
          registry: ghcr.io
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}
      
      - name: Build and push
        uses: docker/build-push-action@v4
        with:
          context: .
          push: true
          tags: |
            ghcr.io/${{ github.repository }}/api:latest
            ghcr.io/${{ github.repository }}/api:${{ github.sha }}
          cache-from: type=gha
          cache-to: type=gha,mode=max

  deploy-staging:
    needs: build
    if: github.ref == 'refs/heads/develop'
    runs-on: ubuntu-latest
    
    steps:
      - name: Deploy to staging
        run: |
          # Deploy commands here
          echo "Deploying to staging..."
```

---

## 📊 Monitoreo y Observabilidad

### Métricas Clave (KPIs)

```typescript
// Prometheus metrics
import { Counter, Histogram, Gauge } from 'prom-client';

// Request metrics
const httpRequestDuration = new Histogram({
  name: 'http_request_duration_seconds',
  help: 'Duration of HTTP requests in seconds',
  labelNames: ['method', 'route', 'status_code'],
});

const httpRequestTotal = new Counter({
  name: 'http_requests_total',
  help: 'Total number of HTTP requests',
  labelNames: ['method', 'route', 'status_code'],
});

// Business metrics
const ticketsCreated = new Counter({
  name: 'tickets_created_total',
  help: 'Total number of tickets created',
  labelNames: ['type', 'priority'],
});

const activeTickets = new Gauge({
  name: 'active_tickets',
  help: 'Number of currently active tickets',
  labelNames: ['status'],
});

// Database metrics
const dbConnectionPoolSize = new Gauge({
  name: 'db_connection_pool_size',
  help: 'Current database connection pool size',
});
```

### Logging Structure

```typescript
// Logger configuration
import { WinstonModule } from 'nest-winston';
import * as winston from 'winston';

export const loggerConfig = WinstonModule.createLogger({
  transports: [
    new winston.transports.Console({
      format: winston.format.combine(
        winston.format.timestamp(),
        winston.format.colorize(),
        winston.format.printf(({ timestamp, level, message, ...meta }) => {
          return `${timestamp} [${level}]: ${message} ${
            Object.keys(meta).length ? JSON.stringify(meta, null, 2) : ''
          }`;
        }),
      ),
    }),
    new winston.transports.File({
      filename: 'logs/error.log',
      level: 'error',
      format: winston.format.combine(
        winston.format.timestamp(),
        winston.format.json(),
      ),
    }),
    new winston.transports.File({
      filename: 'logs/combined.log',
      format: winston.format.combine(
        winston.format.timestamp(),
        winston.format.json(),
      ),
    }),
  ],
});

// Usage
logger.info('User logged in', {
  userId: user.id,
  email: user.email,
  ip: req.ip,
});

logger.error('Failed to create ticket', {
  error: error.message,
  stack: error.stack,
  userId: user.id,
});
```

---

## 🔧 Configuración de Entornos

### Variables de Entorno

```bash
# .env.example

# Application
NODE_ENV=development
PORT=3000
API_PREFIX=api

# Database
DATABASE_URL=postgresql://user:password@localhost:5432/symtickets
DATABASE_POOL_MIN=2
DATABASE_POOL_MAX=10

# Redis
REDIS_URL=redis://localhost:6379
REDIS_TTL=3600

# JWT
JWT_SECRET=your-super-secret-key-change-in-production
JWT_EXPIRATION=15m
JWT_REFRESH_SECRET=your-refresh-secret-key
JWT_REFRESH_EXPIRATION=7d

# AWS / S3
AWS_REGION=us-east-1
AWS_ACCESS_KEY_ID=your-access-key
AWS_SECRET_ACCESS_KEY=your-secret-key
S3_BUCKET_NAME=symtickets-files

# Email (SendGrid)
SENDGRID_API_KEY=your-sendgrid-api-key
FROM_EMAIL=noreply@symtickets.com

# Push Notifications (Firebase)
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_PRIVATE_KEY=your-private-key
FIREBASE_CLIENT_EMAIL=your-client-email

# PAC (Timbrado CFDI - México)
PAC_API_URL=https://api.pac-provider.com
PAC_API_KEY=your-pac-api-key
PAC_RFC=your-rfc

# External APIs
GOOGLE_MAPS_API_KEY=your-google-maps-key

# Monitoring
SENTRY_DSN=https://your-sentry-dsn
NEW_RELIC_LICENSE_KEY=your-newrelic-key

# Feature Flags
ENABLE_SMS_NOTIFICATIONS=false
ENABLE_PAYMENT_GATEWAY=true
```

---

## 📈 Plan de Escalamiento

### Fase 1: Monolito Modular (0-100 clientes)

- Single server
- Database única
- Redis cache
- Deployment manual o básico CI/CD

### Fase 2: Microservicios Iniciales (100-500 clientes)

- Servicios separados
- Load balancer
- Database con read replicas
- Auto-scaling básico
- Monitoring completo

### Fase 3: Arquitectura Distribuida (500+ clientes)

- Kubernetes orchestration
- Database sharding
- CDN global
- Multi-region deployment
- Advanced caching strategies
- Message queues para eventos

---

Este documento proporciona una base sólida para implementar el sistema. ¿Deseas que profundice en alguna sección específica o que genere código de ejemplo para algún componente?
