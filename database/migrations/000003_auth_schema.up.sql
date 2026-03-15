-- 000003_auth_schema.up.sql
-- Esquema de autenticación con soporte multi-tenant
-- Usuarios, roles, permisos y sesiones

-- +goose Up

-- ============================================
-- TABLA: permissions (Permisos del sistema - Global)
-- ============================================

CREATE TABLE IF NOT EXISTS auth.permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Identificación
    name VARCHAR(100) NOT NULL UNIQUE,          -- Nombre técnico: 'tickets.create'
    display_name VARCHAR(255) NOT NULL,         -- Nombre visible: 'Crear Tickets'
    description TEXT,
    
    -- Categorización
    module VARCHAR(100) NOT NULL,               -- Módulo: 'tickets', 'clients', 'assets'
    action VARCHAR(50) NOT NULL,                -- Acción: 'create', 'read', 'update', 'delete'
    resource VARCHAR(100),                      -- Recurso específico (opcional)
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    is_system BOOLEAN DEFAULT false,            -- Permiso del sistema (no editable)
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT chk_permission_action CHECK (action IN ('create', 'read', 'update', 'delete', 'manage', 'export'))
);

CREATE INDEX idx_permissions_module ON auth.permissions(module);
CREATE INDEX idx_permissions_name ON auth.permissions(name);

-- ============================================
-- TABLA: roles (Roles - Multi-tenant)
-- ============================================

CREATE TABLE IF NOT EXISTS auth.roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    
    -- Identificación
    name VARCHAR(100) NOT NULL,                 -- Nombre técnico: 'admin_cliente'
    display_name VARCHAR(255) NOT NULL,         -- Nombre visible: 'Administrador Cliente'
    description TEXT,
    
    -- Tipo de rol
    role_type VARCHAR(50) NOT NULL DEFAULT 'custom',  -- system, client, internal, custom
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    is_system BOOLEAN DEFAULT false,            -- Rol del sistema (no eliminable)
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID,
    updated_by UUID,
    
    -- Constraints
    CONSTRAINT uq_roles_tenant_name UNIQUE (tenant_id, name),
    CONSTRAINT chk_role_type CHECK (role_type IN ('system', 'client', 'internal', 'custom'))
);

CREATE INDEX idx_roles_tenant ON auth.roles(tenant_id);
CREATE INDEX idx_roles_name ON auth.roles(tenant_id, name);

-- ============================================
-- TABLA: role_permissions (Asignación rol-permiso)
-- ============================================

CREATE TABLE IF NOT EXISTS auth.role_permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    role_id UUID NOT NULL REFERENCES auth.roles(id) ON DELETE CASCADE,
    permission_id UUID NOT NULL REFERENCES auth.permissions(id) ON DELETE CASCADE,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID,
    
    -- Constraints
    CONSTRAINT uq_role_permission UNIQUE (role_id, permission_id)
);

CREATE INDEX idx_role_permissions_tenant ON auth.role_permissions(tenant_id);
CREATE INDEX idx_role_permissions_role ON auth.role_permissions(role_id);

-- ============================================
-- TABLA: users (Usuarios - Multi-tenant)
-- ============================================

CREATE TABLE IF NOT EXISTS auth.users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    
    -- Credenciales
    email CITEXT NOT NULL,                      -- Email único por tenant
    password_hash VARCHAR(255) NOT NULL,        -- Hash bcrypt
    
    -- Información personal
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    phone VARCHAR(50),
    avatar_url VARCHAR(500),
    
    -- Tipo de usuario
    user_type VARCHAR(50) NOT NULL DEFAULT 'internal',  -- internal, client
    
    -- Asociación con cliente (si es usuario de cliente)
    client_id UUID,                             -- FK a cctv.clients (se agrega después)
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    is_verified BOOLEAN DEFAULT false,
    email_verified_at TIMESTAMPTZ,
    
    -- Seguridad
    failed_login_attempts INT DEFAULT 0,
    locked_until TIMESTAMPTZ,
    password_changed_at TIMESTAMPTZ,
    must_change_password BOOLEAN DEFAULT false,
    
    -- Preferencias
    locale VARCHAR(10) DEFAULT 'es-MX',
    timezone VARCHAR(50) DEFAULT 'America/Mexico_City',
    
    -- Último acceso
    last_login_at TIMESTAMPTZ,
    last_login_ip VARCHAR(45),
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID,
    updated_by UUID,
    
    -- Constraints
    CONSTRAINT uq_users_tenant_email UNIQUE (tenant_id, email),
    CONSTRAINT chk_user_type CHECK (user_type IN ('internal', 'client'))
);

CREATE INDEX idx_users_tenant ON auth.users(tenant_id);
CREATE INDEX idx_users_email ON auth.users(tenant_id, email);
CREATE INDEX idx_users_client ON auth.users(client_id) WHERE client_id IS NOT NULL;
CREATE INDEX idx_users_active ON auth.users(tenant_id, is_active);

-- ============================================
-- TABLA: user_roles (Asignación usuario-rol)
-- ============================================

CREATE TABLE IF NOT EXISTS auth.user_roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    role_id UUID NOT NULL REFERENCES auth.roles(id) ON DELETE CASCADE,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID,
    
    -- Constraints
    CONSTRAINT uq_user_role UNIQUE (user_id, role_id)
);

CREATE INDEX idx_user_roles_tenant ON auth.user_roles(tenant_id);
CREATE INDEX idx_user_roles_user ON auth.user_roles(user_id);

-- ============================================
-- TABLA: sessions (Sesiones activas)
-- ============================================

CREATE TABLE IF NOT EXISTS auth.sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    
    -- Token
    refresh_token VARCHAR(500) NOT NULL UNIQUE,
    
    -- Información del dispositivo
    user_agent TEXT,
    ip_address VARCHAR(45),
    device_type VARCHAR(50),                    -- web, mobile, tablet
    
    -- Validez
    expires_at TIMESTAMPTZ NOT NULL,
    revoked_at TIMESTAMPTZ,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_sessions_tenant ON auth.sessions(tenant_id);
CREATE INDEX idx_sessions_user ON auth.sessions(user_id);
CREATE INDEX idx_sessions_token ON auth.sessions(refresh_token);
CREATE INDEX idx_sessions_expires ON auth.sessions(expires_at) WHERE revoked_at IS NULL;

-- ============================================
-- TRIGGERS
-- ============================================

CREATE TRIGGER trg_permissions_updated_at
    BEFORE UPDATE ON auth.permissions
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER trg_roles_updated_at
    BEFORE UPDATE ON auth.roles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER trg_users_updated_at
    BEFORE UPDATE ON auth.users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- COMENTARIOS
-- ============================================

COMMENT ON TABLE auth.permissions IS 'Permisos del sistema (globales, no multi-tenant)';
COMMENT ON TABLE auth.roles IS 'Roles de usuario por tenant';
COMMENT ON TABLE auth.users IS 'Usuarios del sistema con soporte multi-tenant';
COMMENT ON TABLE auth.sessions IS 'Sesiones activas para refresh tokens';

-- +goose Down

DROP TRIGGER IF EXISTS trg_users_updated_at ON auth.users;
DROP TRIGGER IF EXISTS trg_roles_updated_at ON auth.roles;
DROP TRIGGER IF EXISTS trg_permissions_updated_at ON auth.permissions;

DROP TABLE IF EXISTS auth.sessions CASCADE;
DROP TABLE IF EXISTS auth.user_roles CASCADE;
DROP TABLE IF EXISTS auth.users CASCADE;
DROP TABLE IF EXISTS auth.role_permissions CASCADE;
DROP TABLE IF EXISTS auth.roles CASCADE;
DROP TABLE IF EXISTS auth.permissions CASCADE;
