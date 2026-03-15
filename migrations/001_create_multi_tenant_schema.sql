-- =============================================================================
-- MIGRACIÓN: ESQUEMA MULTI-TENANT CCTV
-- Sistema de Gestión de Pólizas CCTV - SymTickets
-- =============================================================================
-- Este script crea el esquema multi-tenant para el sistema de gestión de
-- pólizas de mantenimiento CCTV, incluyendo Row Level Security (RLS)
-- =============================================================================

-- =============================================================================
-- 1. EXTENSIONES NECESARIAS
-- =============================================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- =============================================================================
-- 2. CREACIÓN DE SCHEMA
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS cctv;

-- =============================================================================
-- 3. TABLA: companies (Tenants)
-- =============================================================================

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
CREATE INDEX idx_companies_name ON cctv.companies(name);

COMMENT ON TABLE cctv.companies IS 'Compañías (tenants) que contratan servicios de mantenimiento CCTV';

-- =============================================================================
-- 4. TABLA: policy_plans (Planes de Cobertura)
-- =============================================================================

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

CREATE INDEX idx_policy_plans_is_active ON cctv.policy_plans(is_active);

COMMENT ON TABLE cctv.policy_plans IS 'Planes de cobertura disponibles para pólizas';

-- =============================================================================
-- 5. TABLA: policies (Pólizas - Multi-tenant)
-- =============================================================================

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
CREATE INDEX idx_policies_policy_number ON cctv.policies(policy_number);

COMMENT ON TABLE cctv.policies IS 'Pólizas de mantenimiento CCTV (multi-tenant)';
COMMENT ON COLUMN cctv.policies.company_id IS 'ID de la compañía (tenant) - REQUERIDO para multi-tenancy';

-- =============================================================================
-- 6. TABLA: equipment (Equipos - Multi-tenant)
-- =============================================================================

CREATE TABLE cctv.equipment (
    equipment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES cctv.companies(company_id) ON DELETE CASCADE,
    policy_id UUID REFERENCES cctv.policies(policy_id) ON DELETE SET NULL,
    serial_number VARCHAR(100) NOT NULL,
    brand VARCHAR(100),
    model VARCHAR(100),
    type VARCHAR(50),  -- camera, dvr, nvr, switch, etc.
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
CREATE INDEX idx_equipment_status ON cctv.equipment(status);

COMMENT ON TABLE cctv.equipment IS 'Inventario de equipos CCTV (multi-tenant)';
COMMENT ON COLUMN cctv.equipment.company_id IS 'ID de la compañía (tenant) - REQUERIDO para multi-tenancy';

-- =============================================================================
-- 7. TABLA: tickets (Tickets - Multi-tenant)
-- =============================================================================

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
CREATE INDEX idx_tickets_equipment_id ON cctv.tickets(equipment_id);
CREATE INDEX idx_tickets_ticket_number ON cctv.tickets(ticket_number);

COMMENT ON TABLE cctv.tickets IS 'Tickets de atención (multi-tenant)';
COMMENT ON COLUMN cctv.tickets.company_id IS 'ID de la compañía (tenant) - REQUERIDO para multi-tenancy';

-- =============================================================================
-- 8. TABLA: invoices (Facturas - Multi-tenant)
-- =============================================================================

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
    CONSTRAINT check_invoice_total CHECK (total = subtotal + tax),
    CONSTRAINT check_due_date CHECK (due_date >= issue_date)
);

CREATE INDEX idx_invoices_company_id ON cctv.invoices(company_id);
CREATE INDEX idx_invoices_status ON cctv.invoices(status);
CREATE INDEX idx_invoices_due_date ON cctv.invoices(due_date);
CREATE INDEX idx_invoices_invoice_number ON cctv.invoices(invoice_number);

COMMENT ON TABLE cctv.invoices IS 'Facturas (multi-tenant)';
COMMENT ON COLUMN cctv.invoices.company_id IS 'ID de la compañía (tenant) - REQUERIDO para multi-tenancy';

-- =============================================================================
-- 9. ROW LEVEL SECURITY (RLS) - Aislamiento Multi-Tenant
-- =============================================================================

-- Habilitar RLS en todas las tablas multi-tenant
ALTER TABLE cctv.policies ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.equipment ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.invoices ENABLE ROW LEVEL SECURITY;

-- Política RLS para policies
CREATE POLICY policies_tenant_isolation ON cctv.policies
    FOR ALL
    USING (company_id = current_setting('app.current_company_id', true)::UUID);

-- Política RLS para equipment
CREATE POLICY equipment_tenant_isolation ON cctv.equipment
    FOR ALL
    USING (company_id = current_setting('app.current_company_id', true)::UUID);

-- Política RLS para tickets
CREATE POLICY tickets_tenant_isolation ON cctv.tickets
    FOR ALL
    USING (company_id = current_setting('app.current_company_id', true)::UUID);

-- Política RLS para invoices
CREATE POLICY invoices_tenant_isolation ON cctv.invoices
    FOR ALL
    USING (company_id = current_setting('app.current_company_id', true)::UUID);

COMMENT ON POLICY policies_tenant_isolation ON cctv.policies IS 'Aislamiento multi-tenant: solo permite acceso a pólizas de la compañía actual';
COMMENT ON POLICY equipment_tenant_isolation ON cctv.equipment IS 'Aislamiento multi-tenant: solo permite acceso a equipos de la compañía actual';
COMMENT ON POLICY tickets_tenant_isolation ON cctv.tickets IS 'Aislamiento multi-tenant: solo permite acceso a tickets de la compañía actual';
COMMENT ON POLICY invoices_tenant_isolation ON cctv.invoices IS 'Aislamiento multi-tenant: solo permite acceso a facturas de la compañía actual';

-- =============================================================================
-- 10. TRIGGERS PARA UPDATED_AT
-- =============================================================================

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_companies_updated_at BEFORE UPDATE ON cctv.companies
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_policies_updated_at BEFORE UPDATE ON cctv.policies
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_equipment_updated_at BEFORE UPDATE ON cctv.equipment
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_tickets_updated_at BEFORE UPDATE ON cctv.tickets
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_invoices_updated_at BEFORE UPDATE ON cctv.invoices
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =============================================================================
-- 11. DATOS INICIALES (Opcional)
-- =============================================================================

-- Insertar planes de cobertura por defecto
INSERT INTO cctv.policy_plans (name, description, price, coverage_details) VALUES
    ('Básico', 'Cobertura básica de mantenimiento preventivo', 5000.00, '{"visits_per_year": 4, "response_time_hours": 48}'),
    ('Estándar', 'Cobertura estándar con mantenimiento preventivo y correctivo', 10000.00, '{"visits_per_year": 6, "response_time_hours": 24}'),
    ('Premium', 'Cobertura premium con mantenimiento completo y soporte 24/7', 20000.00, '{"visits_per_year": 12, "response_time_hours": 4}')
ON CONFLICT DO NOTHING;

-- =============================================================================
-- FIN DE MIGRACIÓN
-- =============================================================================
