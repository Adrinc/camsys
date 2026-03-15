-- 000004_cctv_clients.up.sql
-- Clientes y contactos con soporte multi-tenant

-- +goose Up

-- ============================================
-- TABLA: clients (Empresas cliente)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.clients (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    
    -- Identificación
    code VARCHAR(50) NOT NULL,                  -- Código único del cliente por tenant
    company_name VARCHAR(255) NOT NULL,         -- Nombre comercial
    legal_name VARCHAR(255),                    -- Razón social
    
    -- Identificación fiscal
    tax_id VARCHAR(50),                         -- RFC
    tax_regime VARCHAR(100),                    -- Régimen fiscal
    
    -- Contacto principal
    email CITEXT,
    phone VARCHAR(50),
    website VARCHAR(255),
    
    -- Dirección fiscal
    address_line1 VARCHAR(255),
    address_line2 VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(100),
    postal_code VARCHAR(20),
    country VARCHAR(100) DEFAULT 'México',
    
    -- Clasificación
    industry VARCHAR(100),                      -- Industria/sector
    company_size VARCHAR(50),                   -- small, medium, large, enterprise
    
    -- Logo
    logo_url VARCHAR(500),
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    
    -- Fechas importantes
    contract_start_date DATE,
    contract_end_date DATE,
    
    -- Notas
    notes TEXT,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    updated_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT uq_clients_tenant_code UNIQUE (tenant_id, code),
    CONSTRAINT chk_client_size CHECK (company_size IS NULL OR company_size IN ('small', 'medium', 'large', 'enterprise'))
);

CREATE INDEX idx_clients_tenant ON cctv.clients(tenant_id);
CREATE INDEX idx_clients_code ON cctv.clients(tenant_id, code);
CREATE INDEX idx_clients_name ON cctv.clients(tenant_id, company_name);
CREATE INDEX idx_clients_active ON cctv.clients(tenant_id, is_active);

-- ============================================
-- TABLA: client_contacts (Contactos del cliente)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.client_contacts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    client_id UUID NOT NULL REFERENCES cctv.clients(id) ON DELETE CASCADE,
    
    -- Información personal
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email CITEXT,
    phone VARCHAR(50),
    mobile VARCHAR(50),
    
    -- Cargo
    job_title VARCHAR(100),
    department VARCHAR(100),
    
    -- Tipo de contacto
    contact_type VARCHAR(50) NOT NULL DEFAULT 'general',  -- general, technical, billing, executive
    is_primary BOOLEAN DEFAULT false,
    
    -- Notificaciones
    receives_ticket_notifications BOOLEAN DEFAULT true,
    receives_invoice_notifications BOOLEAN DEFAULT false,
    receives_report_notifications BOOLEAN DEFAULT false,
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    
    -- Notas
    notes TEXT,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    updated_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT chk_contact_type CHECK (contact_type IN ('general', 'technical', 'billing', 'executive'))
);

CREATE INDEX idx_client_contacts_tenant ON cctv.client_contacts(tenant_id);
CREATE INDEX idx_client_contacts_client ON cctv.client_contacts(client_id);
CREATE INDEX idx_client_contacts_primary ON cctv.client_contacts(client_id, is_primary) WHERE is_primary = true;

-- ============================================
-- Agregar FK de users.client_id a clients
-- ============================================

ALTER TABLE auth.users 
    ADD CONSTRAINT fk_users_client 
    FOREIGN KEY (client_id) REFERENCES cctv.clients(id) ON DELETE SET NULL;

-- ============================================
-- TRIGGERS
-- ============================================

CREATE TRIGGER trg_clients_updated_at
    BEFORE UPDATE ON cctv.clients
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER trg_client_contacts_updated_at
    BEFORE UPDATE ON cctv.client_contacts
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- COMENTARIOS
-- ============================================

COMMENT ON TABLE cctv.clients IS 'Empresas cliente con pólizas de servicio CCTV';
COMMENT ON TABLE cctv.client_contacts IS 'Contactos asociados a cada cliente';
COMMENT ON COLUMN cctv.clients.code IS 'Código único del cliente dentro del tenant';
COMMENT ON COLUMN cctv.client_contacts.contact_type IS 'Tipo: general, technical, billing, executive';

-- +goose Down

DROP TRIGGER IF EXISTS trg_client_contacts_updated_at ON cctv.client_contacts;
DROP TRIGGER IF EXISTS trg_clients_updated_at ON cctv.clients;

ALTER TABLE auth.users DROP CONSTRAINT IF EXISTS fk_users_client;

DROP TABLE IF EXISTS cctv.client_contacts CASCADE;
DROP TABLE IF EXISTS cctv.clients CASCADE;
