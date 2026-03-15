-- 000008_cctv_tickets.up.sql
-- Tickets de servicio y bitácoras con soporte multi-tenant

-- +goose Up

-- ============================================
-- TABLA: tickets (Tickets de servicio)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.tickets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    client_id UUID NOT NULL REFERENCES cctv.clients(id) ON DELETE CASCADE,
    site_id UUID NOT NULL REFERENCES cctv.sites(id),
    policy_id UUID REFERENCES cctv.policies(id),
    
    -- Identificación
    ticket_number VARCHAR(50) NOT NULL,         -- Número de ticket único: TKT-2026-00001
    
    -- Clasificación
    ticket_type VARCHAR(50) NOT NULL DEFAULT 'corrective',  -- corrective, preventive, installation, other
    priority VARCHAR(20) NOT NULL DEFAULT 'medium',         -- low, medium, high, urgent
    
    -- Descripción
    title VARCHAR(255) NOT NULL,
    description TEXT,
    
    -- Equipos afectados
    affected_assets UUID[],                     -- Array de asset_ids afectados
    
    -- Estado
    status VARCHAR(50) NOT NULL DEFAULT 'open',
    -- open, assigned, in_progress, pending_parts, pending_client, resolved, closed, cancelled
    
    -- Canal de entrada
    source VARCHAR(50) DEFAULT 'web',           -- web, mobile, email, phone, whatsapp
    
    -- Asignación
    assigned_to UUID REFERENCES auth.users(id), -- Técnico asignado
    assigned_at TIMESTAMPTZ,
    
    -- Reportado por
    reported_by UUID REFERENCES auth.users(id),
    reporter_name VARCHAR(200),                 -- Si no es usuario del sistema
    reporter_email VARCHAR(255),
    reporter_phone VARCHAR(50),
    
    -- SLA
    sla_response_due_at TIMESTAMPTZ,            -- Fecha límite primera respuesta
    sla_resolution_due_at TIMESTAMPTZ,          -- Fecha límite resolución
    first_response_at TIMESTAMPTZ,              -- Fecha de primera respuesta
    resolved_at TIMESTAMPTZ,                    -- Fecha de resolución
    sla_response_met BOOLEAN,                   -- ¿Se cumplió SLA de respuesta?
    sla_resolution_met BOOLEAN,                 -- ¿Se cumplió SLA de resolución?
    
    -- Cierre
    closed_at TIMESTAMPTZ,
    closed_by UUID REFERENCES auth.users(id),
    resolution_summary TEXT,
    
    -- Satisfacción del cliente
    satisfaction_rating INT,                    -- 1-5
    satisfaction_comment TEXT,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    updated_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT uq_tickets_tenant_number UNIQUE (tenant_id, ticket_number),
    CONSTRAINT chk_ticket_type CHECK (ticket_type IN ('corrective', 'preventive', 'installation', 'consultation', 'other')),
    CONSTRAINT chk_ticket_priority CHECK (priority IN ('low', 'medium', 'high', 'urgent')),
    CONSTRAINT chk_ticket_status CHECK (status IN ('open', 'assigned', 'in_progress', 'pending_parts', 'pending_client', 'resolved', 'closed', 'cancelled')),
    CONSTRAINT chk_ticket_source CHECK (source IN ('web', 'mobile', 'email', 'phone', 'whatsapp', 'other')),
    CONSTRAINT chk_satisfaction_rating CHECK (satisfaction_rating IS NULL OR (satisfaction_rating >= 1 AND satisfaction_rating <= 5))
);

CREATE INDEX idx_tickets_tenant ON cctv.tickets(tenant_id);
CREATE INDEX idx_tickets_client ON cctv.tickets(client_id);
CREATE INDEX idx_tickets_site ON cctv.tickets(site_id);
CREATE INDEX idx_tickets_policy ON cctv.tickets(policy_id);
CREATE INDEX idx_tickets_number ON cctv.tickets(tenant_id, ticket_number);
CREATE INDEX idx_tickets_status ON cctv.tickets(tenant_id, status);
CREATE INDEX idx_tickets_priority ON cctv.tickets(tenant_id, priority);
CREATE INDEX idx_tickets_assigned ON cctv.tickets(assigned_to) WHERE assigned_to IS NOT NULL;
CREATE INDEX idx_tickets_sla_response ON cctv.tickets(sla_response_due_at) WHERE status IN ('open', 'assigned');
CREATE INDEX idx_tickets_sla_resolution ON cctv.tickets(sla_resolution_due_at) WHERE status NOT IN ('resolved', 'closed', 'cancelled');
CREATE INDEX idx_tickets_created ON cctv.tickets(tenant_id, created_at DESC);

-- ============================================
-- TABLA: ticket_comments (Comentarios en tickets)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.ticket_comments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    ticket_id UUID NOT NULL REFERENCES cctv.tickets(id) ON DELETE CASCADE,
    
    -- Contenido
    content TEXT NOT NULL,
    
    -- Tipo de comentario
    comment_type VARCHAR(50) DEFAULT 'comment', -- comment, note, status_change, assignment
    is_internal BOOLEAN DEFAULT false,          -- Solo visible para internos
    
    -- Autor
    author_id UUID REFERENCES auth.users(id),
    author_name VARCHAR(200),                   -- Si no es usuario del sistema
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT chk_comment_type CHECK (comment_type IN ('comment', 'note', 'status_change', 'assignment', 'system'))
);

CREATE INDEX idx_ticket_comments_tenant ON cctv.ticket_comments(tenant_id);
CREATE INDEX idx_ticket_comments_ticket ON cctv.ticket_comments(ticket_id);
CREATE INDEX idx_ticket_comments_created ON cctv.ticket_comments(ticket_id, created_at);

-- ============================================
-- TABLA: worklogs (Bitácoras de trabajo)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.worklogs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    ticket_id UUID NOT NULL REFERENCES cctv.tickets(id) ON DELETE CASCADE,
    
    -- Técnico
    technician_id UUID NOT NULL REFERENCES auth.users(id),
    
    -- Tipo de trabajo
    worklog_type VARCHAR(50) NOT NULL DEFAULT 'corrective',  -- corrective, preventive, diagnostic, installation
    
    -- Tiempos
    work_date DATE NOT NULL,
    start_time TIME,
    end_time TIME,
    duration_minutes INT,                       -- Duración en minutos
    
    -- Descripción del trabajo
    description TEXT NOT NULL,
    activities_performed TEXT,                  -- Actividades realizadas
    findings TEXT,                              -- Hallazgos
    recommendations TEXT,                       -- Recomendaciones
    
    -- Equipos atendidos
    assets_serviced UUID[],                     -- Array de asset_ids
    
    -- Partes/Refacciones utilizadas
    parts_used JSONB DEFAULT '[]',              -- [{"part": "Fuente 12V", "qty": 1, "cost": 150}]
    
    -- Estado del equipo después del servicio
    equipment_status VARCHAR(50),               -- operational, partial, non_operational
    
    -- Firma del cliente
    client_signature_url VARCHAR(500),          -- URL de imagen de firma
    client_name_signed VARCHAR(200),            -- Nombre de quien firmó
    signed_at TIMESTAMPTZ,
    
    -- Evidencias
    photos JSONB DEFAULT '[]',                  -- [{"url": "...", "description": "..."}]
    
    -- Estado
    status VARCHAR(50) DEFAULT 'draft',         -- draft, submitted, approved, rejected
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    updated_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT chk_worklog_type CHECK (worklog_type IN ('corrective', 'preventive', 'diagnostic', 'installation', 'other')),
    CONSTRAINT chk_worklog_status CHECK (status IN ('draft', 'submitted', 'approved', 'rejected')),
    CONSTRAINT chk_equipment_status CHECK (equipment_status IS NULL OR equipment_status IN ('operational', 'partial', 'non_operational'))
);

CREATE INDEX idx_worklogs_tenant ON cctv.worklogs(tenant_id);
CREATE INDEX idx_worklogs_ticket ON cctv.worklogs(ticket_id);
CREATE INDEX idx_worklogs_technician ON cctv.worklogs(technician_id);
CREATE INDEX idx_worklogs_date ON cctv.worklogs(work_date DESC);
CREATE INDEX idx_worklogs_status ON cctv.worklogs(tenant_id, status);

-- ============================================
-- TABLA: preventive_maintenance (Mantenimientos programados)
-- ============================================

CREATE TABLE IF NOT EXISTS cctv.preventive_maintenance (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    client_id UUID NOT NULL REFERENCES cctv.clients(id) ON DELETE CASCADE,
    site_id UUID NOT NULL REFERENCES cctv.sites(id),
    policy_id UUID REFERENCES cctv.policies(id),
    
    -- Programación
    scheduled_date DATE NOT NULL,
    scheduled_time TIME,
    
    -- Asignación
    assigned_to UUID REFERENCES auth.users(id),
    
    -- Estado
    status VARCHAR(50) DEFAULT 'scheduled',     -- scheduled, confirmed, in_progress, completed, cancelled, rescheduled
    
    -- Ticket generado (cuando se ejecuta)
    ticket_id UUID REFERENCES cctv.tickets(id),
    
    -- Notas
    notes TEXT,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    updated_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT chk_preventive_status CHECK (status IN ('scheduled', 'confirmed', 'in_progress', 'completed', 'cancelled', 'rescheduled'))
);

CREATE INDEX idx_preventive_tenant ON cctv.preventive_maintenance(tenant_id);
CREATE INDEX idx_preventive_client ON cctv.preventive_maintenance(client_id);
CREATE INDEX idx_preventive_date ON cctv.preventive_maintenance(scheduled_date);
CREATE INDEX idx_preventive_status ON cctv.preventive_maintenance(tenant_id, status);

-- ============================================
-- TRIGGERS
-- ============================================

CREATE TRIGGER trg_tickets_updated_at
    BEFORE UPDATE ON cctv.tickets
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER trg_ticket_comments_updated_at
    BEFORE UPDATE ON cctv.ticket_comments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER trg_worklogs_updated_at
    BEFORE UPDATE ON cctv.worklogs
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER trg_preventive_updated_at
    BEFORE UPDATE ON cctv.preventive_maintenance
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- COMENTARIOS
-- ============================================

COMMENT ON TABLE cctv.tickets IS 'Tickets de servicio (correctivos y preventivos)';
COMMENT ON TABLE cctv.ticket_comments IS 'Comentarios y notas en tickets';
COMMENT ON TABLE cctv.worklogs IS 'Bitácoras de trabajo de técnicos';
COMMENT ON TABLE cctv.preventive_maintenance IS 'Mantenimientos preventivos programados';
COMMENT ON COLUMN cctv.tickets.affected_assets IS 'Array de UUIDs de equipos afectados';
COMMENT ON COLUMN cctv.worklogs.parts_used IS 'JSON array de partes utilizadas';
COMMENT ON COLUMN cctv.worklogs.photos IS 'JSON array de URLs de fotos de evidencia';

-- +goose Down

DROP TRIGGER IF EXISTS trg_preventive_updated_at ON cctv.preventive_maintenance;
DROP TRIGGER IF EXISTS trg_worklogs_updated_at ON cctv.worklogs;
DROP TRIGGER IF EXISTS trg_ticket_comments_updated_at ON cctv.ticket_comments;
DROP TRIGGER IF EXISTS trg_tickets_updated_at ON cctv.tickets;

DROP TABLE IF EXISTS cctv.preventive_maintenance CASCADE;
DROP TABLE IF EXISTS cctv.worklogs CASCADE;
DROP TABLE IF EXISTS cctv.ticket_comments CASCADE;
DROP TABLE IF EXISTS cctv.tickets CASCADE;
