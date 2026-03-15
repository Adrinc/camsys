-- 000001_init_tickets.down.sql
-- Rollback de migración de tickets

DROP TRIGGER IF EXISTS trg_update_ticket_timestamp ON tickets;
DROP FUNCTION IF EXISTS update_ticket_updated_at();
DROP TABLE IF EXISTS tickets CASCADE;
