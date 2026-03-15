-- 000010_rls_policies.up.sql
-- Row Level Security (RLS) para aislamiento multi-tenant

-- +goose Up

-- ============================================
-- HABILITAR RLS EN TODAS LAS TABLAS MULTI-TENANT
-- ============================================

-- Esquema auth
ALTER TABLE auth.roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE auth.role_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE auth.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE auth.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE auth.sessions ENABLE ROW LEVEL SECURITY;

-- Esquema cctv
ALTER TABLE cctv.clients ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.client_contacts ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.sites ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.areas ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.asset_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.assets ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.asset_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.coverages ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.policies ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.sla_definitions ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.ticket_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.worklogs ENABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.preventive_maintenance ENABLE ROW LEVEL SECURITY;

-- Esquema billing
ALTER TABLE billing.payment_methods ENABLE ROW LEVEL SECURITY;
ALTER TABLE billing.invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE billing.invoice_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE billing.payments ENABLE ROW LEVEL SECURITY;

-- ============================================
-- POLÍTICAS RLS - Esquema auth
-- ============================================

CREATE POLICY tenant_isolation ON auth.roles
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON auth.role_permissions
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON auth.users
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON auth.user_roles
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON auth.sessions
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

-- ============================================
-- POLÍTICAS RLS - Esquema cctv
-- ============================================

CREATE POLICY tenant_isolation ON cctv.clients
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.client_contacts
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.sites
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.areas
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.asset_types
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.assets
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.asset_history
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.coverages
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.policies
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.sla_definitions
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.tickets
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.ticket_comments
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.worklogs
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON cctv.preventive_maintenance
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

-- ============================================
-- POLÍTICAS RLS - Esquema billing
-- ============================================

CREATE POLICY tenant_isolation ON billing.payment_methods
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON billing.invoices
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON billing.invoice_items
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

CREATE POLICY tenant_isolation ON billing.payments
    FOR ALL USING (tenant_id = current_setting('app.current_tenant_id', true)::uuid);

-- ============================================
-- FUNCIÓN HELPER: Establecer tenant actual
-- ============================================

CREATE OR REPLACE FUNCTION set_current_tenant(p_tenant_id UUID)
RETURNS VOID AS $$
BEGIN
    PERFORM set_config('app.current_tenant_id', p_tenant_id::text, false);
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION set_current_tenant(UUID) IS 'Establece el tenant actual para RLS. Llamar al inicio de cada request.';

-- ============================================
-- FUNCIÓN HELPER: Obtener tenant actual
-- ============================================

CREATE OR REPLACE FUNCTION get_current_tenant()
RETURNS UUID AS $$
BEGIN
    RETURN current_setting('app.current_tenant_id', true)::uuid;
EXCEPTION
    WHEN OTHERS THEN
        RETURN NULL;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION get_current_tenant() IS 'Obtiene el tenant actual configurado para RLS.';

-- ============================================
-- POLÍTICA BYPASS PARA SUPERUSUARIOS
-- ============================================

-- Crear rol para administradores del sistema que pueden ver todos los tenants
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'symtickets_admin') THEN
        CREATE ROLE symtickets_admin;
    END IF;
END
$$;

-- Los superusuarios y symtickets_admin pueden bypass RLS
ALTER TABLE auth.roles FORCE ROW LEVEL SECURITY;
ALTER TABLE auth.users FORCE ROW LEVEL SECURITY;
ALTER TABLE cctv.clients FORCE ROW LEVEL SECURITY;
ALTER TABLE cctv.tickets FORCE ROW LEVEL SECURITY;
ALTER TABLE billing.invoices FORCE ROW LEVEL SECURITY;

-- Política para admins del sistema (pueden ver todo)
CREATE POLICY admin_bypass ON auth.roles
    FOR ALL TO symtickets_admin USING (true);

CREATE POLICY admin_bypass ON auth.users
    FOR ALL TO symtickets_admin USING (true);

CREATE POLICY admin_bypass ON cctv.clients
    FOR ALL TO symtickets_admin USING (true);

CREATE POLICY admin_bypass ON cctv.tickets
    FOR ALL TO symtickets_admin USING (true);

CREATE POLICY admin_bypass ON billing.invoices
    FOR ALL TO symtickets_admin USING (true);

-- ============================================
-- COMENTARIOS
-- ============================================

COMMENT ON POLICY tenant_isolation ON auth.users IS 'Aislamiento de datos por tenant usando current_setting';
COMMENT ON POLICY tenant_isolation ON cctv.clients IS 'Aislamiento de datos por tenant usando current_setting';
COMMENT ON POLICY tenant_isolation ON cctv.tickets IS 'Aislamiento de datos por tenant usando current_setting';

-- +goose Down

-- Eliminar políticas de admin
DROP POLICY IF EXISTS admin_bypass ON billing.invoices;
DROP POLICY IF EXISTS admin_bypass ON cctv.tickets;
DROP POLICY IF EXISTS admin_bypass ON cctv.clients;
DROP POLICY IF EXISTS admin_bypass ON auth.users;
DROP POLICY IF EXISTS admin_bypass ON auth.roles;

-- Eliminar funciones helper
DROP FUNCTION IF EXISTS get_current_tenant();
DROP FUNCTION IF EXISTS set_current_tenant(UUID);

-- Eliminar políticas RLS - billing
DROP POLICY IF EXISTS tenant_isolation ON billing.payments;
DROP POLICY IF EXISTS tenant_isolation ON billing.invoice_items;
DROP POLICY IF EXISTS tenant_isolation ON billing.invoices;
DROP POLICY IF EXISTS tenant_isolation ON billing.payment_methods;

-- Eliminar políticas RLS - cctv
DROP POLICY IF EXISTS tenant_isolation ON cctv.preventive_maintenance;
DROP POLICY IF EXISTS tenant_isolation ON cctv.worklogs;
DROP POLICY IF EXISTS tenant_isolation ON cctv.ticket_comments;
DROP POLICY IF EXISTS tenant_isolation ON cctv.tickets;
DROP POLICY IF EXISTS tenant_isolation ON cctv.sla_definitions;
DROP POLICY IF EXISTS tenant_isolation ON cctv.policies;
DROP POLICY IF EXISTS tenant_isolation ON cctv.coverages;
DROP POLICY IF EXISTS tenant_isolation ON cctv.asset_history;
DROP POLICY IF EXISTS tenant_isolation ON cctv.assets;
DROP POLICY IF EXISTS tenant_isolation ON cctv.asset_types;
DROP POLICY IF EXISTS tenant_isolation ON cctv.areas;
DROP POLICY IF EXISTS tenant_isolation ON cctv.sites;
DROP POLICY IF EXISTS tenant_isolation ON cctv.client_contacts;
DROP POLICY IF EXISTS tenant_isolation ON cctv.clients;

-- Eliminar políticas RLS - auth
DROP POLICY IF EXISTS tenant_isolation ON auth.sessions;
DROP POLICY IF EXISTS tenant_isolation ON auth.user_roles;
DROP POLICY IF EXISTS tenant_isolation ON auth.users;
DROP POLICY IF EXISTS tenant_isolation ON auth.role_permissions;
DROP POLICY IF EXISTS tenant_isolation ON auth.roles;

-- Deshabilitar RLS - billing
ALTER TABLE billing.payments DISABLE ROW LEVEL SECURITY;
ALTER TABLE billing.invoice_items DISABLE ROW LEVEL SECURITY;
ALTER TABLE billing.invoices DISABLE ROW LEVEL SECURITY;
ALTER TABLE billing.payment_methods DISABLE ROW LEVEL SECURITY;

-- Deshabilitar RLS - cctv
ALTER TABLE cctv.preventive_maintenance DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.worklogs DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.ticket_comments DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.tickets DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.sla_definitions DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.policies DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.coverages DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.asset_history DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.assets DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.asset_types DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.areas DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.sites DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.client_contacts DISABLE ROW LEVEL SECURITY;
ALTER TABLE cctv.clients DISABLE ROW LEVEL SECURITY;

-- Deshabilitar RLS - auth
ALTER TABLE auth.sessions DISABLE ROW LEVEL SECURITY;
ALTER TABLE auth.user_roles DISABLE ROW LEVEL SECURITY;
ALTER TABLE auth.users DISABLE ROW LEVEL SECURITY;
ALTER TABLE auth.role_permissions DISABLE ROW LEVEL SECURITY;
ALTER TABLE auth.roles DISABLE ROW LEVEL SECURITY;

-- Eliminar rol admin
DROP ROLE IF EXISTS symtickets_admin;
