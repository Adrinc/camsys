-- companies.sql
-- Queries SQL para gestión de compañías (multi-tenant)
-- sqlc generará código Go type-safe desde estas queries

-- ============================================
-- QUERIES DE LECTURA (SELECT)
-- ============================================

-- name: GetCompanyByID :one
SELECT 
    id, name, legal_name, rfc, email, phone, address,
    plan_type, subscription_status,
    subscription_start_date, subscription_end_date,
    max_users, max_policies, max_storage_gb,
    settings, metadata,
    created_at, updated_at, deleted_at
FROM companies
WHERE id = $1 AND deleted_at IS NULL;

-- name: GetCompanyByRFC :one
SELECT 
    id, name, legal_name, rfc, email, phone, address,
    plan_type, subscription_status,
    created_at, updated_at
FROM companies
WHERE rfc = $1 AND deleted_at IS NULL;

-- name: ListAllCompanies :many
SELECT 
    id, name, rfc, plan_type, subscription_status,
    max_users, max_policies,
    created_at
FROM companies
WHERE deleted_at IS NULL
ORDER BY created_at DESC
LIMIT $1 OFFSET $2;

-- name: ListCompaniesByPlan :many
SELECT 
    id, name, rfc, plan_type, subscription_status,
    created_at
FROM companies
WHERE plan_type = $1 AND deleted_at IS NULL
ORDER BY created_at DESC;

-- name: ListActiveCompanies :many
SELECT 
    id, name, rfc, plan_type, subscription_status,
    created_at
FROM companies
WHERE subscription_status IN ('trial', 'active') 
    AND deleted_at IS NULL
ORDER BY name ASC;

-- name: CountCompaniesByStatus :one
SELECT COUNT(*)
FROM companies
WHERE subscription_status = $1 AND deleted_at IS NULL;

-- ============================================
-- QUERIES DE ESCRITURA (INSERT)
-- ============================================

-- name: CreateCompany :one
INSERT INTO companies (
    name,
    legal_name,
    rfc,
    email,
    phone,
    address,
    plan_type,
    subscription_status,
    subscription_start_date,
    subscription_end_date,
    max_users,
    max_policies,
    max_storage_gb,
    settings,
    metadata
) VALUES (
    $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15
)
RETURNING id, name, rfc, plan_type, subscription_status, created_at;

-- ============================================
-- QUERIES DE ACTUALIZACIÓN (UPDATE)
-- ============================================

-- name: UpdateCompanyInfo :exec
UPDATE companies
SET 
    name = $2,
    legal_name = $3,
    email = $4,
    phone = $5,
    address = $6,
    updated_at = NOW()
WHERE id = $1 AND deleted_at IS NULL;

-- name: UpdateCompanyPlan :exec
UPDATE companies
SET 
    plan_type = $2,
    max_users = $3,
    max_policies = $4,
    max_storage_gb = $5,
    updated_at = NOW()
WHERE id = $1 AND deleted_at IS NULL;

-- name: UpdateCompanySubscriptionStatus :exec
UPDATE companies
SET 
    subscription_status = $2,
    updated_at = NOW()
WHERE id = $1 AND deleted_at IS NULL;

-- name: UpdateCompanySubscriptionDates :exec
UPDATE companies
SET 
    subscription_start_date = $2,
    subscription_end_date = $3,
    updated_at = NOW()
WHERE id = $1 AND deleted_at IS NULL;

-- name: UpdateCompanySettings :exec
UPDATE companies
SET 
    settings = $2,
    updated_at = NOW()
WHERE id = $1 AND deleted_at IS NULL;

-- ============================================
-- QUERIES DE ELIMINACIÓN (SOFT DELETE)
-- ============================================

-- name: SoftDeleteCompany :exec
UPDATE companies
SET 
    deleted_at = NOW(),
    subscription_status = 'cancelled',
    updated_at = NOW()
WHERE id = $1 AND deleted_at IS NULL;

-- name: RestoreCompany :exec
UPDATE companies
SET 
    deleted_at = NULL,
    subscription_status = 'active',
    updated_at = NOW()
WHERE id = $1;

-- ============================================
-- QUERIES ANALÍTICAS
-- ============================================

-- name: GetCompanyStats :one
SELECT 
    (SELECT COUNT(*) FROM companies WHERE deleted_at IS NULL) as total_companies,
    (SELECT COUNT(*) FROM companies WHERE subscription_status = 'active' AND deleted_at IS NULL) as active_companies,
    (SELECT COUNT(*) FROM companies WHERE subscription_status = 'trial' AND deleted_at IS NULL) as trial_companies,
    (SELECT COUNT(*) FROM companies WHERE subscription_status = 'suspended' AND deleted_at IS NULL) as suspended_companies,
    (SELECT COUNT(*) FROM companies WHERE plan_type = 'enterprise' AND deleted_at IS NULL) as enterprise_companies;

-- name: GetCompanyUsageStats :one
SELECT 
    c.id,
    c.name,
    c.max_users,
    c.max_policies,
    c.max_storage_gb,
    (SELECT COUNT(*) FROM company_users cu WHERE cu.company_id = c.id AND cu.status = 'active') as current_users,
    (SELECT COUNT(*) FROM policies p WHERE p.company_id = c.id) as current_policies,
    (SELECT COUNT(*) FROM tickets t WHERE t.company_id = c.id) as total_tickets
FROM companies c
WHERE c.id = $1 AND c.deleted_at IS NULL;
