-- 000002_tenants.up.sql
-- Tabla maestra de tenants (proveedores/marcas)
-- Esta tabla NO tiene tenant_id ya que es la tabla raíz del multi-tenancy

-- +goose Up

-- ============================================
-- TABLA: tenants (Proveedores/Marcas)
-- ============================================

CREATE TABLE IF NOT EXISTS public.tenants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Información básica
    code VARCHAR(50) NOT NULL UNIQUE,           -- Código único del tenant (ej: 'SYMTICKETS', 'ACME')
    name VARCHAR(255) NOT NULL,                 -- Nombre comercial
    legal_name VARCHAR(255),                    -- Razón social
    
    -- Identificación fiscal
    tax_id VARCHAR(50),                         -- RFC o identificación fiscal
    tax_regime VARCHAR(100),                    -- Régimen fiscal
    
    -- Contacto
    email CITEXT NOT NULL,                      -- Email principal
    phone VARCHAR(50),                          -- Teléfono principal
    website VARCHAR(255),                       -- Sitio web
    
    -- Dirección
    address_line1 VARCHAR(255),
    address_line2 VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(100),
    postal_code VARCHAR(20),
    country VARCHAR(100) DEFAULT 'México',
    
    -- Configuración de marca blanca
    logo_url VARCHAR(500),                      -- URL del logo
    primary_color VARCHAR(7) DEFAULT '#1976D2', -- Color primario (hex)
    secondary_color VARCHAR(7) DEFAULT '#424242',-- Color secundario (hex)
    
    -- Configuración del sistema
    timezone VARCHAR(50) DEFAULT 'America/Mexico_City',
    locale VARCHAR(10) DEFAULT 'es-MX',
    currency VARCHAR(3) DEFAULT 'MXN',
    
    -- Límites y plan
    max_users INT DEFAULT 50,                   -- Máximo de usuarios permitidos
    max_clients INT DEFAULT 100,                -- Máximo de clientes
    max_assets INT DEFAULT 1000,                -- Máximo de equipos
    plan_type VARCHAR(50) DEFAULT 'standard',   -- Tipo de plan: basic, standard, enterprise
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    is_verified BOOLEAN DEFAULT false,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID,
    updated_by UUID,
    
    -- Constraints
    CONSTRAINT chk_tenant_plan CHECK (plan_type IN ('basic', 'standard', 'enterprise'))
);

-- Índices
CREATE INDEX idx_tenants_code ON public.tenants(code);
CREATE INDEX idx_tenants_email ON public.tenants(email);
CREATE INDEX idx_tenants_is_active ON public.tenants(is_active);

-- Trigger para updated_at
CREATE TRIGGER trg_tenants_updated_at
    BEFORE UPDATE ON public.tenants
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Comentarios
COMMENT ON TABLE public.tenants IS 'Tabla maestra de tenants (proveedores/marcas) para multi-tenancy';
COMMENT ON COLUMN public.tenants.code IS 'Código único del tenant, usado en URLs y configuración';
COMMENT ON COLUMN public.tenants.plan_type IS 'Tipo de plan: basic, standard, enterprise';

-- +goose Down

DROP TRIGGER IF EXISTS trg_tenants_updated_at ON public.tenants;
DROP TABLE IF EXISTS public.tenants CASCADE;
