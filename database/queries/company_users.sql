-- company_users.sql
-- Queries SQL para gestión de relación compañía-usuario (multi-tenant)
-- sqlc generará código Go type-safe desde estas queries

-- ============================================
-- QUERIES DE LECTURA (SELECT)
-- ============================================

-- name: GetCompanyUser :one
SELECT 
    company_id, user_id, role, status,
    permissions, joined_at, updated_at, left_at
FROM company_users
WHERE company_id = $1 AND user_id = $2;

-- name: ListUsersByCompany :many
SELECT 
    cu.company_id,
    cu.user_id,
    cu.role,
    cu.status,
    cu.joined_at,
    u.name as user_name,
    u.email as user_email,
    u.phone as user_phone
FROM company_users cu
INNER JOIN users u ON cu.user_id = u.id
WHERE cu.company_id = $1 AND cu.status = 'active'
ORDER BY cu.joined_at DESC;

-- name: ListCompaniesByUser :many
SELECT 
    cu.company_id,
    cu.user_id,
    cu.role,
    cu.status,
    c.name as company_name,
    c.plan_type,
    c.subscription_status
FROM company_users cu
INNER JOIN companies c ON cu.company_id = c.id
WHERE cu.user_id = $1 
    AND cu.status = 'active' 
    AND c.deleted_at IS NULL
ORDER BY cu.joined_at DESC;

-- name: GetUserRoleInCompany :one
SELECT role, status, permissions
FROM company_users
WHERE company_id = $1 AND user_id = $2;

-- name: CheckUserCompanyAccess :one
SELECT EXISTS(
    SELECT 1 
    FROM company_users 
    WHERE company_id = $1 
        AND user_id = $2 
        AND status = 'active'
) as has_access;

-- name: CountUsersByCompany :one
SELECT COUNT(*)
FROM company_users
WHERE company_id = $1 AND status = 'active';

-- name: CountCompaniesByUser :one
SELECT COUNT(*)
FROM company_users cu
INNER JOIN companies c ON cu.company_id = c.id
WHERE cu.user_id = $1 
    AND cu.status = 'active' 
    AND c.deleted_at IS NULL;

-- name: ListUsersByRole :many
SELECT 
    cu.user_id,
    u.name as user_name,
    u.email as user_email,
    cu.role,
    cu.status,
    cu.joined_at
FROM company_users cu
INNER JOIN users u ON cu.user_id = u.id
WHERE cu.company_id = $1 
    AND cu.role = $2 
    AND cu.status = 'active'
ORDER BY u.name ASC;

-- ============================================
-- QUERIES DE ESCRITURA (INSERT)
-- ============================================

-- name: AddUserToCompany :one
INSERT INTO company_users (
    company_id,
    user_id,
    role,
    status,
    permissions
) VALUES (
    $1, $2, $3, $4, $5
)
ON CONFLICT (company_id, user_id) 
DO UPDATE SET
    role = EXCLUDED.role,
    status = EXCLUDED.status,
    permissions = EXCLUDED.permissions,
    updated_at = NOW()
RETURNING company_id, user_id, role, status, joined_at;

-- ============================================
-- QUERIES DE ACTUALIZACIÓN (UPDATE)
-- ============================================

-- name: UpdateUserRole :exec
UPDATE company_users
SET 
    role = $3,
    updated_at = NOW()
WHERE company_id = $1 AND user_id = $2;

-- name: UpdateUserStatus :exec
UPDATE company_users
SET 
    status = $3,
    updated_at = NOW()
WHERE company_id = $1 AND user_id = $2;

-- name: UpdateUserPermissions :exec
UPDATE company_users
SET 
    permissions = $3,
    updated_at = NOW()
WHERE company_id = $1 AND user_id = $2;

-- name: ActivateUser :exec
UPDATE company_users
SET 
    status = 'active',
    updated_at = NOW()
WHERE company_id = $1 AND user_id = $2;

-- name: DeactivateUser :exec
UPDATE company_users
SET 
    status = 'inactive',
    left_at = NOW(),
    updated_at = NOW()
WHERE company_id = $1 AND user_id = $2;

-- ============================================
-- QUERIES DE ELIMINACIÓN (DELETE)
-- ============================================

-- name: RemoveUserFromCompany :exec
DELETE FROM company_users
WHERE company_id = $1 AND user_id = $2;

-- name: RemoveAllUsersFromCompany :exec
DELETE FROM company_users
WHERE company_id = $1;

-- ============================================
-- QUERIES ANALÍTICAS
-- ============================================

-- name: GetCompanyUserStats :one
SELECT 
    COUNT(*) as total_users,
    COUNT(*) FILTER (WHERE status = 'active') as active_users,
    COUNT(*) FILTER (WHERE status = 'inactive') as inactive_users,
    COUNT(*) FILTER (WHERE status = 'pending') as pending_users,
    COUNT(*) FILTER (WHERE role = 'owner') as owners,
    COUNT(*) FILTER (WHERE role = 'admin') as admins,
    COUNT(*) FILTER (WHERE role = 'technician') as technicians
FROM company_users
WHERE company_id = $1;
