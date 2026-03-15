-- 000005_cctv_sites.up.sql
-- Sitios (ubicaciones) y áreas con soporte multi-tenant

-- +goose Up

-- ============================================
-- TABLA: sites (Ubicaciones/Sucursales)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.sites (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    client_id UUID NOT NULL REFERENCES cctv.clients(id) ON DELETE CASCADE,
    
    -- Identificación
    code VARCHAR(50) NOT NULL,                  -- Código único del sitio por cliente
    name VARCHAR(255) NOT NULL,                 -- Nombre del sitio
    
    -- Tipo de sitio
    site_type VARCHAR(50) DEFAULT 'branch',     -- headquarters, branch, warehouse, factory, office
    
    -- Dirección
    address_line1 VARCHAR(255) NOT NULL,
    address_line2 VARCHAR(255),
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100) NOT NULL,
    postal_code VARCHAR(20),
    country VARCHAR(100) DEFAULT 'México',
    
    -- Coordenadas (para mapas)
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    
    -- Contacto del sitio
    contact_name VARCHAR(200),
    contact_phone VARCHAR(50),
    contact_email CITEXT,
    
    -- Horario de operación
    operation_hours VARCHAR(100),               -- Ej: "Lun-Vie 8:00-18:00"
    timezone VARCHAR(50) DEFAULT 'America/Mexico_City',
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    
    -- Notas
    notes TEXT,
    access_instructions TEXT,                   -- Instrucciones de acceso para técnicos
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    updated_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT uq_sites_client_code UNIQUE (client_id, code),
    CONSTRAINT chk_site_type CHECK (site_type IN ('headquarters', 'branch', 'warehouse', 'factory', 'office', 'retail', 'other'))
);

CREATE INDEX idx_sites_tenant ON cctv.sites(tenant_id);
CREATE INDEX idx_sites_client ON cctv.sites(client_id);
CREATE INDEX idx_sites_code ON cctv.sites(client_id, code);
CREATE INDEX idx_sites_active ON cctv.sites(tenant_id, is_active);

-- ============================================
-- TABLA: areas (Áreas dentro de sitios)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.areas (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    site_id UUID NOT NULL REFERENCES cctv.sites(id) ON DELETE CASCADE,
    
    -- Identificación
    code VARCHAR(50) NOT NULL,                  -- Código único del área por sitio
    name VARCHAR(255) NOT NULL,                 -- Nombre del área
    
    -- Tipo de área
    area_type VARCHAR(50) DEFAULT 'general',    -- entrance, parking, warehouse, office, production, perimeter
    
    -- Descripción
    description TEXT,
    floor_number VARCHAR(20),                   -- Piso o nivel
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    updated_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT uq_areas_site_code UNIQUE (site_id, code),
    CONSTRAINT chk_area_type CHECK (area_type IN ('entrance', 'parking', 'warehouse', 'office', 'production', 'perimeter', 'general', 'other'))
);

CREATE INDEX idx_areas_tenant ON cctv.areas(tenant_id);
CREATE INDEX idx_areas_site ON cctv.areas(site_id);
CREATE INDEX idx_areas_code ON cctv.areas(site_id, code);

-- ============================================
-- TRIGGERS
-- ============================================

CREATE TRIGGER trg_sites_updated_at
    BEFORE UPDATE ON cctv.sites
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER trg_areas_updated_at
    BEFORE UPDATE ON cctv.areas
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- COMENTARIOS
-- ============================================

COMMENT ON TABLE cctv.sites IS 'Ubicaciones físicas (sucursales) de los clientes';
COMMENT ON TABLE cctv.areas IS 'Áreas dentro de cada sitio donde se ubican los equipos';
COMMENT ON COLUMN cctv.sites.site_type IS 'Tipo: headquarters, branch, warehouse, factory, office, retail, other';
COMMENT ON COLUMN cctv.areas.area_type IS 'Tipo: entrance, parking, warehouse, office, production, perimeter, general, other';

-- +goose Down

DROP TRIGGER IF EXISTS trg_areas_updated_at ON cctv.areas;
DROP TRIGGER IF EXISTS trg_sites_updated_at ON cctv.sites;

DROP TABLE IF EXISTS cctv.areas CASCADE;
DROP TABLE IF EXISTS cctv.sites CASCADE;
