-- =============================================================================
-- ROLLBACK: ESQUEMA MULTI-TENANT CCTV
-- =============================================================================

-- Eliminar triggers
DROP TRIGGER IF EXISTS update_invoices_updated_at ON cctv.invoices;
DROP TRIGGER IF EXISTS update_tickets_updated_at ON cctv.tickets;
DROP TRIGGER IF EXISTS update_equipment_updated_at ON cctv.equipment;
DROP TRIGGER IF EXISTS update_policies_updated_at ON cctv.policies;
DROP TRIGGER IF EXISTS update_companies_updated_at ON cctv.companies;

DROP FUNCTION IF EXISTS update_updated_at_column();

-- Eliminar políticas RLS
DROP POLICY IF EXISTS invoices_tenant_isolation ON cctv.invoices;
DROP POLICY IF EXISTS tickets_tenant_isolation ON cctv.tickets;
DROP POLICY IF EXISTS equipment_tenant_isolation ON cctv.equipment;
DROP POLICY IF EXISTS policies_tenant_isolation ON cctv.policies;

-- Eliminar tablas (en orden inverso de dependencias)
DROP TABLE IF EXISTS cctv.invoices CASCADE;
DROP TABLE IF EXISTS cctv.tickets CASCADE;
DROP TABLE IF EXISTS cctv.equipment CASCADE;
DROP TABLE IF EXISTS cctv.policies CASCADE;
DROP TABLE IF EXISTS cctv.policy_plans CASCADE;
DROP TABLE IF EXISTS cctv.companies CASCADE;

-- Eliminar schema
DROP SCHEMA IF EXISTS cctv CASCADE;
