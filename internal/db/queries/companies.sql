-- name: GetCompanyByID :one
SELECT 
    company_id,
    name,
    rfc,
    email,
    phone,
    address,
    city,
    state,
    zip_code,
    country,
    is_active,
    created_at,
    updated_at
FROM cctv.companies
WHERE company_id = $1;

-- name: GetCompanyByRFC :one
SELECT 
    company_id,
    name,
    rfc,
    email,
    phone,
    address,
    city,
    state,
    zip_code,
    country,
    is_active,
    created_at,
    updated_at
FROM cctv.companies
WHERE rfc = $1;

-- name: GetAllCompanies :many
SELECT 
    company_id,
    name,
    rfc,
    email,
    phone,
    address,
    city,
    state,
    zip_code,
    country,
    is_active,
    created_at,
    updated_at
FROM cctv.companies
WHERE is_active = $1
ORDER BY name ASC
LIMIT $2 OFFSET $3;

-- name: CreateCompany :one
INSERT INTO cctv.companies (
    name,
    rfc,
    email,
    phone,
    address,
    city,
    state,
    zip_code,
    country
) VALUES (
    $1, $2, $3, $4, $5, $6, $7, $8, $9
)
RETURNING *;

-- name: UpdateCompany :one
UPDATE cctv.companies
SET 
    name = COALESCE($2, name),
    rfc = COALESCE($3, rfc),
    email = COALESCE($4, email),
    phone = COALESCE($5, phone),
    address = COALESCE($6, address),
    city = COALESCE($7, city),
    state = COALESCE($8, state),
    zip_code = COALESCE($9, zip_code),
    country = COALESCE($10, country),
    is_active = COALESCE($11, is_active),
    updated_at = CURRENT_TIMESTAMP
WHERE company_id = $1
RETURNING *;

-- name: DeleteCompany :exec
DELETE FROM cctv.companies
WHERE company_id = $1;

-- name: CountCompanies :one
SELECT COUNT(*) as total
FROM cctv.companies
WHERE is_active = $1;
