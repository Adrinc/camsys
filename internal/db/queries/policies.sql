-- name: GetPolicyByID :one
SELECT 
    policy_id,
    policy_number,
    company_id,
    plan_id,
    start_date,
    end_date,
    status,
    annual_cost,
    created_at,
    updated_at
FROM cctv.policies
WHERE policy_id = $1 AND company_id = $2;

-- name: GetPolicyByNumber :one
SELECT 
    policy_id,
    policy_number,
    company_id,
    plan_id,
    start_date,
    end_date,
    status,
    annual_cost,
    created_at,
    updated_at
FROM cctv.policies
WHERE policy_number = $1 AND company_id = $2;

-- name: GetPoliciesByCompany :many
SELECT 
    p.policy_id,
    p.policy_number,
    p.company_id,
    p.plan_id,
    p.start_date,
    p.end_date,
    p.status,
    p.annual_cost,
    p.created_at,
    p.updated_at,
    c.name as company_name,
    c.rfc as company_rfc,
    pp.name as plan_name,
    pp.description as plan_description
FROM cctv.policies p
JOIN cctv.companies c ON p.company_id = c.company_id
LEFT JOIN cctv.policy_plans pp ON p.plan_id = pp.plan_id
WHERE p.company_id = $1
ORDER BY p.created_at DESC;

-- name: GetPoliciesWithFilters :many
SELECT 
    p.policy_id,
    p.policy_number,
    p.company_id,
    p.plan_id,
    p.start_date,
    p.end_date,
    p.status,
    p.annual_cost,
    p.created_at,
    p.updated_at,
    c.name as company_name,
    c.rfc as company_rfc
FROM cctv.policies p
JOIN cctv.companies c ON p.company_id = c.company_id
WHERE p.company_id = $1  -- Multi-tenant: siempre filtrar por company_id
    AND ($2::text IS NULL OR p.status = $2)
    AND ($3::date IS NULL OR p.end_date >= $3)
ORDER BY p.created_at DESC
LIMIT $4 OFFSET $5;

-- name: GetExpiringPolicies :many
SELECT 
    p.policy_id,
    p.policy_number,
    p.company_id,
    p.plan_id,
    p.start_date,
    p.end_date,
    p.status,
    p.annual_cost,
    p.created_at,
    p.updated_at,
    c.name as company_name,
    c.email as company_email
FROM cctv.policies p
JOIN cctv.companies c ON p.company_id = c.company_id
WHERE p.company_id = $1  -- Multi-tenant: filtrar por company_id
    AND p.end_date BETWEEN $2 AND $3
    AND p.status = 'active'
ORDER BY p.end_date ASC;

-- name: CreatePolicy :one
INSERT INTO cctv.policies (
    policy_number,
    company_id,
    plan_id,
    start_date,
    end_date,
    status,
    annual_cost
) VALUES (
    $1, $2, $3, $4, $5, $6, $7
)
RETURNING *;

-- name: UpdatePolicy :one
UPDATE cctv.policies
SET 
    plan_id = COALESCE($3, plan_id),
    start_date = COALESCE($4, start_date),
    end_date = COALESCE($5, end_date),
    status = COALESCE($6, status),
    annual_cost = COALESCE($7, annual_cost),
    updated_at = CURRENT_TIMESTAMP
WHERE policy_id = $1 AND company_id = $2  -- Multi-tenant: validar tenant
RETURNING *;

-- name: DeletePolicy :exec
DELETE FROM cctv.policies
WHERE policy_id = $1 AND company_id = $2;  -- Multi-tenant: validar tenant

-- name: CountPoliciesByStatus :one
SELECT COUNT(*) as total
FROM cctv.policies
WHERE company_id = $1 AND status = $2;  -- Multi-tenant: filtrar por company_id

-- name: GetPolicyStats :one
SELECT 
    COUNT(*) as total_policies,
    COUNT(*) FILTER (WHERE status = 'active') as active_policies,
    COUNT(*) FILTER (WHERE status = 'expired') as expired_policies,
    COUNT(*) FILTER (WHERE status = 'cancelled') as cancelled_policies,
    COALESCE(SUM(annual_cost) FILTER (WHERE status = 'active'), 0) as total_annual_revenue,
    COUNT(*) FILTER (WHERE end_date BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '30 days') as expiring_soon
FROM cctv.policies
WHERE company_id = $1;  -- Multi-tenant: filtrar por company_id
