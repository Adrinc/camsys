# Arquitectura Multi-Tenant - SymTickets CCTV

## 📋 Objetivo

Diseñar e implementar un modelo multi-tenant que permita gestionar múltiples compañías (tenants) de forma aislada, donde cada compañía solo puede acceder a sus propios datos (pólizas, equipos, tickets, facturas, etc.).

---

## 🏗️ Estrategia de Multi-Tenancy

### Estrategia Seleccionada: **Shared Database, Shared Schema**

**Justificación:**
- ✅ Más fácil de mantener y escalar
- ✅ Mejor performance (una sola base de datos)
- ✅ Compatible con sqlc
- ✅ Costos más bajos
- ✅ Migraciones más simples
- ✅ Backup y mantenimiento centralizado

**Implementación:**
- Cada tabla incluye `company_id` (tenant_id)
- Filtrado automático por `company_id` en todas las queries
- Middleware para inyectar `company_id` desde JWT token
- Row Level Security (RLS) en PostgreSQL como capa adicional de seguridad

---

## 📊 Modelo de Datos Multi-Tenant

### Estructura de Tablas

Todas las tablas del dominio CCTV incluyen `company_id` como clave foránea:

```sql
-- Tabla base de compañías (tenants)
CREATE TABLE cctv.companies (
    company_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    rfc VARCHAR(20) UNIQUE,
    email VARCHAR(255),
    phone VARCHAR(20),
    address TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Todas las tablas incluyen company_id
CREATE TABLE cctv.policies (
    policy_id UUID PRIMARY KEY,
    company_id UUID NOT NULL REFERENCES cctv.companies(company_id) ON DELETE CASCADE,
    -- ... otros campos
);

CREATE TABLE cctv.equipment (
    equipment_id UUID PRIMARY KEY,
    company_id UUID NOT NULL REFERENCES cctv.companies(company_id) ON DELETE CASCADE,
    -- ... otros campos
);

CREATE TABLE cctv.tickets (
    ticket_id UUID PRIMARY KEY,
    company_id UUID NOT NULL REFERENCES cctv.companies(company_id) ON DELETE CASCADE,
    -- ... otros campos
);
```

---

## 🔐 Seguridad Multi-Tenant

### 1. Row Level Security (RLS) en PostgreSQL

Implementar RLS como capa adicional de seguridad:

```sql
-- Habilitar RLS en todas las tablas
ALTER TABLE cctv.policies ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.equipment ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.invoices ENABLE ROW LEVEL SECURITY;

-- Políticas RLS
CREATE POLICY policies_tenant_isolation ON cctv.policies
    FOR ALL
    USING (company_id = current_setting('app.current_company_id')::UUID);

CREATE POLICY equipment_tenant_isolation ON cctv.equipment
    FOR ALL
    USING (company_id = current_setting('app.current_company_id')::UUID);

-- Similar para todas las tablas
```

### 2. Middleware de Aislamiento

En el backend Go, inyectar `company_id` en cada request:

```go
// internal/middleware/tenant.go
func TenantMiddleware() gin.HandlerFunc {
    return func(c *gin.Context) {
        // Obtener company_id del JWT token
        claims, _ := c.Get("claims")
        companyID := claims.(*JWTClaims).CompanyID
        
        // Establecer en contexto de PostgreSQL
        db := c.MustGet("db").(*sql.DB)
        db.Exec("SET app.current_company_id = $1", companyID)
        
        c.Set("company_id", companyID)
        c.Next()
    }
}
```

### 3. Validación en Repositories

Siempre validar que el `company_id` coincida:

```go
func (r *PolicyRepository) GetByID(ctx context.Context, policyID string, companyID string) (*Policy, error) {
    policy, err := r.queries.GetPolicyByIDAndCompany(ctx, GetPolicyByIDAndCompanyParams{
        PolicyID: policyID,
        CompanyID: companyID,
    })
    
    if err != nil {
        return nil, err
    }
    
    // Validación adicional
    if policy.CompanyID != companyID {
        return nil, ErrUnauthorized
    }
    
    return policy, nil
}
```

---

## 📝 Actualización de Queries SQL (sqlc)

### Patrón para Todas las Queries

Todas las queries deben incluir `company_id` como parámetro:

```sql
-- ❌ ANTES (sin multi-tenant)
-- name: GetPolicyByID :one
SELECT * FROM cctv.policies WHERE policy_id = $1;

-- ✅ DESPUÉS (con multi-tenant)
-- name: GetPolicyByID :one
SELECT * FROM cctv.policies 
WHERE policy_id = $1 AND company_id = $2;
```

### Ejemplo: Policies

```sql
-- queries/policies.sql

-- name: GetPolicyByID :one
SELECT 
    policy_id,
    policy_number,
    company_id,
    plan_id,
    start_date,
    end_date,
    status,
    annual_cost,
    created_at,
    updated_at
FROM cctv.policies
WHERE policy_id = $1 AND company_id = $2;

-- name: GetPoliciesByCompany :many
SELECT 
    policy_id,
    policy_number,
    plan_id,
    start_date,
    end_date,
    status,
    annual_cost,
    created_at,
    updated_at
FROM cctv.policies
WHERE company_id = $1
ORDER BY created_at DESC
LIMIT $2 OFFSET $3;

-- name: CreatePolicy :one
INSERT INTO cctv.policies (
    policy_number,
    company_id,  -- Siempre requerido
    plan_id,
    start_date,
    end_date,
    status,
    annual_cost
) VALUES (
    $1, $2, $3, $4, $5, $6, $7
)
RETURNING *;

-- name: UpdatePolicy :one
UPDATE cctv.policies
SET 
    plan_id = COALESCE($3, plan_id),
    start_date = COALESCE($4, start_date),
    end_date = COALESCE($5, end_date),
    status = COALESCE($6, status),
    annual_cost = COALESCE($7, annual_cost),
    updated_at = CURRENT_TIMESTAMP
WHERE policy_id = $1 AND company_id = $2  -- Validar tenant
RETURNING *;

-- name: DeletePolicy :exec
DELETE FROM cctv.policies
WHERE policy_id = $1 AND company_id = $2;  -- Validar tenant
```

---

## 🗄️ Esquema de Base de Datos Multi-Tenant

### Migración Inicial

```sql
-- migrations/001_create_multi_tenant_schema.sql

-- ============================================
-- SCHEMA: cctv
-- ============================================
CREATE SCHEMA IF NOT EXISTS cctv;

-- ============================================
-- TABLA: companies (Tenants)
-- ============================================
CREATE TABLE cctv.companies (
    company_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    rfc VARCHAR(20) UNIQUE,
    email VARCHAR(255),
    phone VARCHAR(20),
    address TEXT,
    city VARCHAR(100),
    state VARCHAR(100),
    zip_code VARCHAR(20),
    country VARCHAR(100) DEFAULT 'México',
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_companies_rfc ON cctv.companies(rfc);
CREATE INDEX idx_companies_is_active ON cctv.companies(is_active);

-- ============================================
-- TABLA: policy_plans
-- ============================================
CREATE TABLE cctv.policy_plans (
    plan_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    coverage_details JSONB,
    price DECIMAL(10,2) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- TABLA: policies (Multi-tenant)
-- ============================================
CREATE TABLE cctv.policies (
    policy_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    policy_number VARCHAR(50) UNIQUE NOT NULL,
    company_id UUID NOT NULL REFERENCES cctv.companies(company_id) ON DELETE CASCADE,
    plan_id UUID REFERENCES cctv.policy_plans(plan_id),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'active',
    annual_cost DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT check_dates CHECK (end_date > start_date),
    CONSTRAINT check_status CHECK (status IN ('active', 'expired', 'cancelled'))
);

CREATE INDEX idx_policies_company_id ON cctv.policies(company_id);
CREATE INDEX idx_policies_status ON cctv.policies(status);
CREATE INDEX idx_policies_end_date ON cctv.policies(end_date);

-- ============================================
-- TABLA: equipment (Multi-tenant)
-- ============================================
CREATE TABLE cctv.equipment (
    equipment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES cctv.companies(company_id) ON DELETE CASCADE,
    policy_id UUID REFERENCES cctv.policies(policy_id) ON DELETE SET NULL,
    serial_number VARCHAR(100) NOT NULL,
    brand VARCHAR(100),
    model VARCHAR(100),
    type VARCHAR(50),  -- camera, dvr, nvr, etc.
    location VARCHAR(255),
    installation_date DATE,
    status VARCHAR(20) DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT check_equipment_status CHECK (status IN ('active', 'inactive', 'maintenance'))
);

CREATE INDEX idx_equipment_company_id ON cctv.equipment(company_id);
CREATE INDEX idx_equipment_policy_id ON cctv.equipment(policy_id);
CREATE INDEX idx_equipment_serial ON cctv.equipment(serial_number);
CREATE UNIQUE INDEX idx_equipment_company_serial ON cctv.equipment(company_id, serial_number);

-- ============================================
-- TABLA: tickets (Multi-tenant)
-- ============================================
CREATE TABLE cctv.tickets (
    ticket_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ticket_number VARCHAR(50) UNIQUE NOT NULL,
    company_id UUID NOT NULL REFERENCES cctv.companies(company_id) ON DELETE CASCADE,
    equipment_id UUID REFERENCES cctv.equipment(equipment_id) ON DELETE SET NULL,
    created_by UUID NOT NULL REFERENCES auth.users(user_id),
    assigned_to UUID REFERENCES auth.users(user_id),
    type VARCHAR(20) NOT NULL,
    priority VARCHAR(20) NOT NULL DEFAULT 'medium',
    status VARCHAR(20) NOT NULL DEFAULT 'open',
    title VARCHAR(255) NOT NULL,
    description TEXT,
    resolution_notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    resolved_at TIMESTAMP,
    
    CONSTRAINT check_ticket_type CHECK (type IN ('preventive', 'unplanned')),
    CONSTRAINT check_ticket_priority CHECK (priority IN ('low', 'medium', 'high', 'urgent')),
    CONSTRAINT check_ticket_status CHECK (status IN ('open', 'in_progress', 'resolved', 'closed'))
);

CREATE INDEX idx_tickets_company_id ON cctv.tickets(company_id);
CREATE INDEX idx_tickets_status ON cctv.tickets(status);
CREATE INDEX idx_tickets_assigned_to ON cctv.tickets(assigned_to);
CREATE INDEX idx_tickets_created_at ON cctv.tickets(created_at);

-- ============================================
-- TABLA: invoices (Multi-tenant)
-- ============================================
CREATE TABLE cctv.invoices (
    invoice_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    invoice_number VARCHAR(50) UNIQUE NOT NULL,
    company_id UUID NOT NULL REFERENCES cctv.companies(company_id) ON DELETE CASCADE,
    policy_id UUID REFERENCES cctv.policies(policy_id) ON DELETE SET NULL,
    issue_date DATE NOT NULL,
    due_date DATE NOT NULL,
    subtotal DECIMAL(10,2) NOT NULL,
    tax DECIMAL(10,2) NOT NULL DEFAULT 0,
    total DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'draft',
    payment_date DATE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT check_invoice_status CHECK (status IN ('draft', 'issued', 'paid', 'cancelled')),
    CONSTRAINT check_invoice_total CHECK (total = subtotal + tax)
);

CREATE INDEX idx_invoices_company_id ON cctv.invoices(company_id);
CREATE INDEX idx_invoices_status ON cctv.invoices(status);
CREATE INDEX idx_invoices_due_date ON cctv.invoices(due_date);

-- ============================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================

-- Habilitar RLS
ALTER TABLE cctv.policies ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.equipment ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.invoices ENABLE ROW LEVEL SECURITY;

-- Políticas RLS para policies
CREATE POLICY policies_tenant_isolation ON cctv.policies
    FOR ALL
    USING (company_id = current_setting('app.current_company_id', true)::UUID);

-- Políticas RLS para equipment
CREATE POLICY equipment_tenant_isolation ON cctv.equipment
    FOR ALL
    USING (company_id = current_setting('app.current_company_id', true)::UUID);

-- Políticas RLS para tickets
CREATE POLICY tickets_tenant_isolation ON cctv.tickets
    FOR ALL
    USING (company_id = current_setting('app.current_company_id', true)::UUID);

-- Políticas RLS para invoices
CREATE POLICY invoices_tenant_isolation ON cctv.invoices
    FOR ALL
    USING (company_id = current_setting('app.current_company_id', true)::UUID);
```

---

## 🔄 Actualización de JWT Token

### Incluir company_id en JWT

```go
// internal/models/jwt_claims.go
type JWTClaims struct {
    UserID    string `json:"user_id"`
    Email     string `json:"email"`
    Role      string `json:"role"`
    CompanyID string `json:"company_id"`  // NUEVO: Tenant ID
    jwt.RegisteredClaims
}
```

### Asignar company_id al crear usuario

```go
// Al crear usuario, asignar company_id
user.CompanyID = companyID
```

---

## 📝 Actualización de Handlers

### Patrón para Todos los Handlers

```go
// internal/handlers/policy_handler.go
func (h *PolicyHandler) GetPolicy(c *gin.Context) {
    // Obtener company_id del contexto (inyectado por middleware)
    companyID := c.GetString("company_id")
    if companyID == "" {
        c.JSON(http.StatusUnauthorized, gin.H{"error": "Company ID required"})
        return
    }
    
    policyID := c.Param("id")
    
    // Llamar a repository con company_id
    policy, err := h.repo.GetByID(c.Request.Context(), policyID, companyID)
    if err != nil {
        c.JSON(http.StatusNotFound, gin.H{"error": "Policy not found"})
        return
    }
    
    c.JSON(http.StatusOK, policy)
}
```

---

## ✅ Checklist de Implementación Multi-Tenant

### Base de Datos
- [ ] Crear tabla `companies` (tenants)
- [ ] Agregar `company_id` a todas las tablas del dominio
- [ ] Crear índices en `company_id`
- [ ] Implementar RLS (Row Level Security)
- [ ] Crear constraints y validaciones

### Backend
- [ ] Actualizar JWT para incluir `company_id`
- [ ] Crear middleware de tenant
- [ ] Actualizar todos los repositories para incluir `company_id`
- [ ] Actualizar handlers para validar tenant
- [ ] Actualizar queries SQL (sqlc)

### Queries SQL
- [ ] Actualizar `policies.sql` con `company_id`
- [ ] Actualizar `tickets.sql` con `company_id`
- [ ] Actualizar `equipment.sql` con `company_id`
- [ ] Actualizar `invoices.sql` con `company_id`
- [ ] Regenerar código con `sqlc generate`

### Seguridad
- [ ] Validar tenant en cada request
- [ ] Implementar RLS en PostgreSQL
- [ ] Testing de aislamiento entre tenants
- [ ] Documentar políticas de seguridad

---

## 🧪 Testing Multi-Tenant

### Test de Aislamiento

```go
func TestTenantIsolation(t *testing.T) {
    // Crear dos compañías
    company1 := createTestCompany(t, "Company 1")
    company2 := createTestCompany(t, "Company 2")
    
    // Crear policy para company1
    policy1 := createTestPolicy(t, company1.ID)
    
    // Intentar acceder desde company2
    _, err := repo.GetByID(ctx, policy1.ID, company2.ID)
    assert.Error(t, err)  // Debe fallar
    assert.Equal(t, ErrNotFound, err)
}
```

---

## 📚 Documentación Adicional

### Para Desarrolladores

- Siempre incluir `company_id` en queries
- Validar tenant en cada operación
- No confiar solo en RLS (validar en aplicación también)
- Testing de aislamiento obligatorio

### Para Administradores

- Cada compañía solo ve sus datos
- No hay acceso cruzado entre tenants
- Backup incluye todos los tenants
- Migraciones aplican a todos los tenants

---

*Documento creado: Enero 2026*  
*Versión: 1.0*
