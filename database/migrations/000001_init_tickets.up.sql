-- 000001_init_tickets.up.sql
-- Migración inicial para tabla tickets
-- Usar con golang-migrate: migrate -path ./database/migrations -database "postgres://..." up

CREATE TABLE IF NOT EXISTS tickets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    policy_id UUID NOT NULL,
    client_id UUID NOT NULL,
    technician_id UUID,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    status VARCHAR(50) NOT NULL DEFAULT 'pending',
    priority VARCHAR(20) NOT NULL DEFAULT 'medium',
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
    
    -- Foreign Keys
    CONSTRAINT fk_tickets_policy FOREIGN KEY (policy_id) 
        REFERENCES policies(id) ON DELETE CASCADE,
    CONSTRAINT fk_tickets_client FOREIGN KEY (client_id) 
        REFERENCES clients(id) ON DELETE CASCADE,
    CONSTRAINT fk_tickets_technician FOREIGN KEY (technician_id) 
        REFERENCES users(id) ON DELETE SET NULL,
    
    -- Constraints
    CONSTRAINT chk_ticket_status CHECK (status IN ('pending', 'assigned', 'in-progress', 'completed', 'cancelled')),
    CONSTRAINT chk_ticket_priority CHECK (priority IN ('low', 'medium', 'high', 'urgent'))
);

-- Índices para mejorar rendimiento
CREATE INDEX idx_tickets_status ON tickets(status);
CREATE INDEX idx_tickets_priority ON tickets(priority);
CREATE INDEX idx_tickets_policy_id ON tickets(policy_id);
CREATE INDEX idx_tickets_client_id ON tickets(client_id);
CREATE INDEX idx_tickets_technician_id ON tickets(technician_id);
CREATE INDEX idx_tickets_created_at ON tickets(created_at DESC);
CREATE INDEX idx_tickets_status_priority ON tickets(status, priority DESC);

-- Trigger para actualizar updated_at automáticamente
CREATE OR REPLACE FUNCTION update_ticket_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_update_ticket_timestamp
    BEFORE UPDATE ON tickets
    FOR EACH ROW
    EXECUTE FUNCTION update_ticket_updated_at();

-- Comentarios para documentación
COMMENT ON TABLE tickets IS 'Tabla principal de tickets de servicio CCTV';
COMMENT ON COLUMN tickets.status IS 'Estados: pending, assigned, in-progress, completed, cancelled';
COMMENT ON COLUMN tickets.priority IS 'Prioridades: low, medium, high, urgent';
