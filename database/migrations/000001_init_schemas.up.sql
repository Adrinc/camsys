-- 000001_init_schemas.up.sql
-- Crear esquemas para organización multi-tenant
-- Ejecutar con goose: goose -dir ./database/migrations postgres "$DATABASE_URL" up

-- +goose Up

-- ============================================
-- ESQUEMAS DE BASE DE DATOS
-- ============================================

-- Esquema público (tablas del sistema)
-- Ya existe por defecto en PostgreSQL

-- Esquema de autenticación
CREATE SCHEMA IF NOT EXISTS auth;
COMMENT ON SCHEMA auth IS 'Esquema para autenticación, usuarios, roles y permisos';

-- Esquema de negocio CCTV
CREATE SCHEMA IF NOT EXISTS cctv;
COMMENT ON SCHEMA cctv IS 'Esquema principal para gestión de clientes, inventario y tickets CCTV';

-- Esquema de facturación
CREATE SCHEMA IF NOT EXISTS billing;
COMMENT ON SCHEMA billing IS 'Esquema para facturación, pagos y cobranza';

-- ============================================
-- EXTENSIONES REQUERIDAS
-- ============================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";      -- Para gen_random_uuid()
CREATE EXTENSION IF NOT EXISTS "pgcrypto";       -- Para crypt() y gen_salt()
CREATE EXTENSION IF NOT EXISTS "citext";         -- Para texto case-insensitive (emails)

-- ============================================
-- FUNCIÓN COMÚN: Actualizar timestamp
-- ============================================

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION update_updated_at_column() IS 'Trigger function para actualizar automáticamente updated_at';

-- +goose Down

DROP FUNCTION IF EXISTS update_updated_at_column() CASCADE;
DROP EXTENSION IF EXISTS "citext";
DROP EXTENSION IF EXISTS "pgcrypto";
DROP EXTENSION IF EXISTS "uuid-ossp";
DROP SCHEMA IF EXISTS billing CASCADE;
DROP SCHEMA IF EXISTS cctv CASCADE;
DROP SCHEMA IF EXISTS auth CASCADE;
