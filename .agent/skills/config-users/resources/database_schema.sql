-- ============================================================
-- Schema de Base de Datos para Módulo de Usuarios
-- Skill: config-users
-- Variante: full (incluye multi-tenant y roles)
-- ============================================================
-- Crear schema de autenticación
CREATE SCHEMA IF NOT EXISTS auth;
-- ============================================================
-- TABLA: tenants (para multi-tenant)
-- Nota: Omitir si multi-tenant NO está habilitado
-- ============================================================
CREATE TABLE IF NOT EXISTS public.tenants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(100) NOT NULL UNIQUE,
    logo_url TEXT,
    primary_color VARCHAR(20) DEFAULT '#1976D2',
    secondary_color VARCHAR(20) DEFAULT '#FF9800',
    is_active BOOLEAN DEFAULT true,
    settings JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);
-- ============================================================
-- TABLA: users
-- ============================================================
CREATE TABLE auth.users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    -- Campo opcional para multi-tenant (comentar si no se usa)
    tenant_id UUID REFERENCES public.tenants(id),
    -- Datos de autenticación
    email VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    -- Datos personales
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    avatar_url TEXT,
    -- Estado
    is_active BOOLEAN DEFAULT true,
    email_verified BOOLEAN DEFAULT false,
    -- Timestamps
    last_login_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    -- Constraint de email único (global o por tenant)
    -- Opción A: Email único global
    CONSTRAINT users_email_unique UNIQUE (email) -- Opción B: Email único por tenant (descomentar si multi-tenant)
    -- CONSTRAINT users_tenant_email_unique UNIQUE (tenant_id, email)
);
-- Índices para búsquedas eficientes
CREATE INDEX idx_users_email ON auth.users(email);
CREATE INDEX idx_users_is_active ON auth.users(is_active);
CREATE INDEX idx_users_tenant ON auth.users(tenant_id)
WHERE tenant_id IS NOT NULL;
CREATE INDEX idx_users_created_at ON auth.users(created_at DESC);
-- ============================================================
-- TABLA: roles
-- ============================================================
CREATE TABLE auth.roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    is_system BOOLEAN DEFAULT false,
    -- Roles del sistema no se pueden eliminar
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);
-- ============================================================
-- TABLA: permissions
-- ============================================================
CREATE TABLE auth.permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(100) NOT NULL UNIQUE,
    -- Ej: "users:read:all"
    description TEXT,
    module VARCHAR(50) NOT NULL,
    -- Ej: "users", "roles", "settings"
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);
-- ============================================================
-- TABLA: role_permissions (N:N)
-- ============================================================
CREATE TABLE auth.role_permissions (
    role_id UUID REFERENCES auth.roles(id) ON DELETE CASCADE,
    permission_id UUID REFERENCES auth.permissions(id) ON DELETE CASCADE,
    assigned_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (role_id, permission_id)
);
-- ============================================================
-- TABLA: user_roles (N:N)
-- ============================================================
CREATE TABLE auth.user_roles (
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    role_id UUID REFERENCES auth.roles(id) ON DELETE CASCADE,
    assigned_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, role_id)
);
-- ============================================================
-- TABLA: sessions (para manejo de tokens)
-- ============================================================
CREATE TABLE auth.sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    tenant_id UUID REFERENCES public.tenants(id),
    token_hash VARCHAR(255) NOT NULL,
    device_info TEXT,
    ip_address INET,
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_sessions_user ON auth.sessions(user_id);
CREATE INDEX idx_sessions_token ON auth.sessions(token_hash);
CREATE INDEX idx_sessions_expires ON auth.sessions(expires_at);
-- ============================================================
-- DATOS INICIALES: Roles del sistema
-- ============================================================
INSERT INTO auth.roles (name, description, is_system)
VALUES (
        'super_admin',
        'Administrador del sistema con acceso total',
        true
    ),
    ('admin', 'Administrador de tenant', true),
    ('user', 'Usuario estándar', true) ON CONFLICT (name) DO NOTHING;
-- ============================================================
-- DATOS INICIALES: Permisos básicos
-- ============================================================
INSERT INTO auth.permissions (code, description, module)
VALUES -- Módulo de usuarios
    (
        'users:read:all',
        'Ver todos los usuarios',
        'users'
    ),
    (
        'users:read:own',
        'Ver solo su propio perfil',
        'users'
    ),
    ('users:create:all', 'Crear usuarios', 'users'),
    (
        'users:update:all',
        'Actualizar cualquier usuario',
        'users'
    ),
    (
        'users:update:own',
        'Actualizar solo su propio perfil',
        'users'
    ),
    (
        'users:delete:all',
        'Eliminar/desactivar usuarios',
        'users'
    ),
    -- Módulo de roles
    ('roles:read:all', 'Ver todos los roles', 'roles'),
    ('roles:create:all', 'Crear roles', 'roles'),
    ('roles:update:all', 'Actualizar roles', 'roles'),
    ('roles:delete:all', 'Eliminar roles', 'roles'),
    -- Módulo de configuración
    (
        'settings:read:all',
        'Ver configuración',
        'settings'
    ),
    (
        'settings:update:all',
        'Actualizar configuración',
        'settings'
    ) ON CONFLICT (code) DO NOTHING;
-- ============================================================
-- Asignar todos los permisos al super_admin
-- ============================================================
INSERT INTO auth.role_permissions (role_id, permission_id)
SELECT (
        SELECT id
        FROM auth.roles
        WHERE name = 'super_admin'
    ),
    id
FROM auth.permissions ON CONFLICT DO NOTHING;
-- ============================================================
-- FUNCIÓN: Actualizar updated_at automáticamente
-- ============================================================
CREATE OR REPLACE FUNCTION update_updated_at_column() RETURNS TRIGGER AS $$ BEGIN NEW.updated_at = CURRENT_TIMESTAMP;
RETURN NEW;
END;
$$ language 'plpgsql';
-- Trigger para users
DROP TRIGGER IF EXISTS update_users_updated_at ON auth.users;
CREATE TRIGGER update_users_updated_at BEFORE
UPDATE ON auth.users FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
-- Trigger para tenants
DROP TRIGGER IF EXISTS update_tenants_updated_at ON public.tenants;
CREATE TRIGGER update_tenants_updated_at BEFORE
UPDATE ON public.tenants FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();