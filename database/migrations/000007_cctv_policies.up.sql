-- 000007_cctv_policies.up.sql
-- Pólizas, coberturas y SLA con soporte multi-tenant

-- +goose Up

-- ============================================
-- TABLA: coverages (Catálogo de coberturas)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.coverages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    
    -- Identificación
    code VARCHAR(50) NOT NULL,                  -- Código: 'COB-001', 'COB-002'
    name VARCHAR(100) NOT NULL,                 -- Nombre: 'Cobertura Básica 1-20 cámaras'
    description TEXT,
    
    -- Límites
    min_cameras INT NOT NULL DEFAULT 1,
    max_cameras INT NOT NULL,
    
    -- Precios
    monthly_price DECIMAL(12, 2) NOT NULL,      -- Precio mensual USD
    annual_price DECIMAL(12, 2),                -- Precio anual (con descuento)
    currency VARCHAR(3) DEFAULT 'USD',
    
    -- SLA incluido
    sla_response_hours INT DEFAULT 4,           -- Horas para primera respuesta
    sla_resolution_hours INT DEFAULT 24,        -- Horas para resolución
    
    -- Servicios incluidos
    includes_preventive BOOLEAN DEFAULT true,   -- Incluye mantenimiento preventivo
    preventive_visits_per_year INT DEFAULT 2,   -- Visitas preventivas al año
    includes_corrective BOOLEAN DEFAULT true,   -- Incluye mantenimiento correctivo
    includes_remote_support BOOLEAN DEFAULT true,
    includes_parts BOOLEAN DEFAULT false,       -- Incluye refacciones
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    
    -- Orden de visualización
    sort_order INT DEFAULT 0,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    updated_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT uq_coverages_tenant_code UNIQUE (tenant_id, code),
    CONSTRAINT chk_coverage_cameras CHECK (min_cameras > 0 AND max_cameras >= min_cameras)
);

CREATE INDEX idx_coverages_tenant ON cctv.coverages(tenant_id);
CREATE INDEX idx_coverages_active ON cctv.coverages(tenant_id, is_active);

-- ============================================
-- TABLA: policies (Pólizas/Contratos)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.policies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    client_id UUID NOT NULL REFERENCES cctv.clients(id) ON DELETE CASCADE,
    coverage_id UUID NOT NULL REFERENCES cctv.coverages(id),
    
    -- Identificación
    policy_number VARCHAR(50) NOT NULL,         -- Número de póliza único
    
    -- Vigencia
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    
    -- Estado
    status VARCHAR(50) NOT NULL DEFAULT 'draft', -- draft, active, suspended, expired, cancelled
    
    -- Detalles de la póliza
    cameras_covered INT NOT NULL,               -- Número de cámaras cubiertas
    monthly_amount DECIMAL(12, 2) NOT NULL,     -- Monto mensual
    currency VARCHAR(3) DEFAULT 'USD',
    
    -- Facturación
    billing_cycle VARCHAR(20) DEFAULT 'monthly', -- monthly, quarterly, annual
    billing_day INT DEFAULT 1,                   -- Día del mes para facturar
    
    -- SLA personalizado (override de cobertura)
    custom_sla_response_hours INT,
    custom_sla_resolution_hours INT,
    
    -- Sitios cubiertos (si es null, cubre todos los sitios del cliente)
    covered_sites UUID[],                       -- Array de site_ids
    
    -- Documentos
    contract_url VARCHAR(500),                  -- URL del contrato firmado
    
    -- Notas
    notes TEXT,
    cancellation_reason TEXT,
    
    -- Fechas importantes
    signed_at TIMESTAMPTZ,
    activated_at TIMESTAMPTZ,
    cancelled_at TIMESTAMPTZ,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    updated_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT uq_policies_tenant_number UNIQUE (tenant_id, policy_number),
    CONSTRAINT chk_policy_status CHECK (status IN ('draft', 'active', 'suspended', 'expired', 'cancelled')),
    CONSTRAINT chk_policy_dates CHECK (end_date > start_date),
    CONSTRAINT chk_billing_cycle CHECK (billing_cycle IN ('monthly', 'quarterly', 'annual'))
);

CREATE INDEX idx_policies_tenant ON cctv.policies(tenant_id);
CREATE INDEX idx_policies_client ON cctv.policies(client_id);
CREATE INDEX idx_policies_status ON cctv.policies(tenant_id, status);
CREATE INDEX idx_policies_dates ON cctv.policies(start_date, end_date);
CREATE INDEX idx_policies_number ON cctv.policies(tenant_id, policy_number);

-- ============================================
-- TABLA: sla_definitions (Definiciones de SLA)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.sla_definitions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    
    -- Identificación
    name VARCHAR(100) NOT NULL,
    description TEXT,
    
    -- Prioridad asociada
    priority VARCHAR(20) NOT NULL,              -- low, medium, high, urgent
    
    -- Tiempos de SLA (en horas)
    response_time_hours INT NOT NULL,           -- Tiempo para primera respuesta
    resolution_time_hours INT NOT NULL,         -- Tiempo para resolución
    
    -- Horario de aplicación
    business_hours_only BOOLEAN DEFAULT true,   -- Solo cuenta horas hábiles
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT uq_sla_tenant_priority UNIQUE (tenant_id, priority),
    CONSTRAINT chk_sla_priority CHECK (priority IN ('low', 'medium', 'high', 'urgent'))
);

CREATE INDEX idx_sla_definitions_tenant ON cctv.sla_definitions(tenant_id);

-- ============================================
-- TRIGGERS
-- ============================================

CREATE TRIGGER trg_coverages_updated_at
    BEFORE UPDATE ON cctv.coverages
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER trg_policies_updated_at
    BEFORE UPDATE ON cctv.policies
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER trg_sla_definitions_updated_at
    BEFORE UPDATE ON cctv.sla_definitions
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- COMENTARIOS
-- ============================================

COMMENT ON TABLE cctv.coverages IS 'Catálogo de coberturas/planes de servicio';
COMMENT ON TABLE cctv.policies IS 'Pólizas/contratos de servicio por cliente';
COMMENT ON TABLE cctv.sla_definitions IS 'Definiciones de SLA por prioridad';
COMMENT ON COLUMN cctv.policies.covered_sites IS 'Array de UUIDs de sitios cubiertos (null = todos)';
COMMENT ON COLUMN cctv.policies.status IS 'Estado: draft, active, suspended, expired, cancelled';

-- +goose Down

DROP TRIGGER IF EXISTS trg_sla_definitions_updated_at ON cctv.sla_definitions;
DROP TRIGGER IF EXISTS trg_policies_updated_at ON cctv.policies;
DROP TRIGGER IF EXISTS trg_coverages_updated_at ON cctv.coverages;

DROP TABLE IF EXISTS cctv.sla_definitions CASCADE;
DROP TABLE IF EXISTS cctv.policies CASCADE;
DROP TABLE IF EXISTS cctv.coverages CASCADE;
