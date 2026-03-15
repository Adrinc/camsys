-- 000006_cctv_assets.up.sql
-- Inventario de equipos CCTV con soporte multi-tenant

-- +goose Up

-- ============================================
-- TABLA: asset_types (Catálogo de tipos de equipo)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.asset_types (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    
    -- Identificación
    code VARCHAR(50) NOT NULL,                  -- Código: 'CAM', 'NVR', 'DVR', 'SWITCH'
    name VARCHAR(100) NOT NULL,                 -- Nombre: 'Cámara IP', 'NVR', etc.
    description TEXT,
    
    -- Categoría
    category VARCHAR(50) NOT NULL,              -- camera, recorder, network, storage, accessory
    
    -- Icono
    icon_name VARCHAR(50),                      -- Nombre del icono para UI
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT uq_asset_types_tenant_code UNIQUE (tenant_id, code),
    CONSTRAINT chk_asset_category CHECK (category IN ('camera', 'recorder', 'network', 'storage', 'accessory', 'other'))
);

CREATE INDEX idx_asset_types_tenant ON cctv.asset_types(tenant_id);
CREATE INDEX idx_asset_types_category ON cctv.asset_types(tenant_id, category);

-- ============================================
-- TABLA: assets (Equipos CCTV)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    client_id UUID NOT NULL REFERENCES cctv.clients(id) ON DELETE CASCADE,
    site_id UUID NOT NULL REFERENCES cctv.sites(id) ON DELETE CASCADE,
    area_id UUID REFERENCES cctv.areas(id) ON DELETE SET NULL,
    asset_type_id UUID NOT NULL REFERENCES cctv.asset_types(id),
    
    -- Identificación
    asset_tag VARCHAR(100) NOT NULL,            -- Etiqueta/código único del equipo
    serial_number VARCHAR(100),                 -- Número de serie
    
    -- Información del equipo
    brand VARCHAR(100),                         -- Marca: Hikvision, Dahua, Axis
    model VARCHAR(100),                         -- Modelo
    
    -- Especificaciones técnicas (JSON flexible)
    specifications JSONB DEFAULT '{}',          -- {"resolution": "4MP", "poe": true, "ir": "30m"}
    
    -- Ubicación específica
    location_description VARCHAR(255),          -- Descripción de ubicación: "Entrada principal"
    
    -- Red
    ip_address VARCHAR(45),                     -- Dirección IP
    mac_address VARCHAR(17),                    -- MAC address
    
    -- Estado del equipo
    status VARCHAR(50) NOT NULL DEFAULT 'active',  -- active, inactive, maintenance, decommissioned
    condition VARCHAR(50) DEFAULT 'good',          -- excellent, good, fair, poor
    
    -- Fechas importantes
    purchase_date DATE,
    installation_date DATE,
    warranty_expiry_date DATE,
    last_maintenance_date DATE,
    
    -- Costo
    purchase_cost DECIMAL(12, 2),
    
    -- Notas
    notes TEXT,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    updated_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT uq_assets_tenant_tag UNIQUE (tenant_id, asset_tag),
    CONSTRAINT chk_asset_status CHECK (status IN ('active', 'inactive', 'maintenance', 'decommissioned')),
    CONSTRAINT chk_asset_condition CHECK (condition IN ('excellent', 'good', 'fair', 'poor'))
);

CREATE INDEX idx_assets_tenant ON cctv.assets(tenant_id);
CREATE INDEX idx_assets_client ON cctv.assets(client_id);
CREATE INDEX idx_assets_site ON cctv.assets(site_id);
CREATE INDEX idx_assets_area ON cctv.assets(area_id);
CREATE INDEX idx_assets_type ON cctv.assets(asset_type_id);
CREATE INDEX idx_assets_tag ON cctv.assets(tenant_id, asset_tag);
CREATE INDEX idx_assets_status ON cctv.assets(tenant_id, status);
CREATE INDEX idx_assets_client_status ON cctv.assets(client_id, status);

-- ============================================
-- TABLA: asset_history (Historial de cambios)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.asset_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    asset_id UUID NOT NULL REFERENCES cctv.assets(id) ON DELETE CASCADE,
    
    -- Tipo de evento
    event_type VARCHAR(50) NOT NULL,            -- created, updated, moved, maintenance, decommissioned
    
    -- Descripción del cambio
    description TEXT NOT NULL,
    
    -- Datos del cambio (JSON)
    old_values JSONB,
    new_values JSONB,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT chk_asset_event_type CHECK (event_type IN ('created', 'updated', 'moved', 'maintenance', 'decommissioned', 'status_change'))
);

CREATE INDEX idx_asset_history_tenant ON cctv.asset_history(tenant_id);
CREATE INDEX idx_asset_history_asset ON cctv.asset_history(asset_id);
CREATE INDEX idx_asset_history_date ON cctv.asset_history(created_at DESC);

-- ============================================
-- TRIGGERS
-- ============================================

CREATE TRIGGER trg_asset_types_updated_at
    BEFORE UPDATE ON cctv.asset_types
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER trg_assets_updated_at
    BEFORE UPDATE ON cctv.assets
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- COMENTARIOS
-- ============================================

COMMENT ON TABLE cctv.asset_types IS 'Catálogo de tipos de equipo CCTV';
COMMENT ON TABLE cctv.assets IS 'Inventario de equipos CCTV por cliente/sitio';
COMMENT ON TABLE cctv.asset_history IS 'Historial de cambios en equipos para auditoría';
COMMENT ON COLUMN cctv.assets.specifications IS 'Especificaciones técnicas en formato JSON';
COMMENT ON COLUMN cctv.assets.status IS 'Estado: active, inactive, maintenance, decommissioned';

-- +goose Down

DROP TRIGGER IF EXISTS trg_assets_updated_at ON cctv.assets;
DROP TRIGGER IF EXISTS trg_asset_types_updated_at ON cctv.asset_types;

DROP TABLE IF EXISTS cctv.asset_history CASCADE;
DROP TABLE IF EXISTS cctv.assets CASCADE;
DROP TABLE IF EXISTS cctv.asset_types CASCADE;
