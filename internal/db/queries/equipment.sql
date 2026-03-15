-- name: GetEquipmentByID :one
SELECT 
    e.equipment_id,
    e.company_id,
    e.policy_id,
    e.serial_number,
    e.brand,
    e.model,
    e.type,
    e.location,
    e.installation_date,
    e.status,
    e.created_at,
    e.updated_at,
    c.name as company_name,
    p.policy_number
FROM cctv.equipment e
LEFT JOIN cctv.companies c ON e.company_id = c.company_id
LEFT JOIN cctv.policies p ON e.policy_id = p.policy_id
WHERE e.equipment_id = $1 AND e.company_id = $2;  -- Multi-tenant: validar tenant

-- name: GetEquipmentByCompany :many
SELECT 
    e.equipment_id,
    e.company_id,
    e.policy_id,
    e.serial_number,
    e.brand,
    e.model,
    e.type,
    e.location,
    e.installation_date,
    e.status,
    e.created_at,
    e.updated_at,
    p.policy_number
FROM cctv.equipment e
LEFT JOIN cctv.policies p ON e.policy_id = p.policy_id
WHERE e.company_id = $1
ORDER BY e.created_at DESC;

-- name: GetEquipmentBySerial :one
SELECT 
    equipment_id,
    company_id,
    policy_id,
    serial_number,
    brand,
    model,
    type,
    location,
    installation_date,
    status,
    created_at,
    updated_at
FROM cctv.equipment
WHERE company_id = $1 AND serial_number = $2;  -- Multi-tenant: validar tenant

-- name: GetEquipmentByPolicy :many
SELECT 
    e.equipment_id,
    e.company_id,
    e.policy_id,
    e.serial_number,
    e.brand,
    e.model,
    e.type,
    e.location,
    e.installation_date,
    e.status,
    e.created_at,
    e.updated_at,
    c.name as company_name
FROM cctv.equipment e
JOIN cctv.companies c ON e.company_id = c.company_id
WHERE e.company_id = $1 AND e.policy_id = $2  -- Multi-tenant: validar tenant y policy
ORDER BY e.created_at DESC;

-- name: CreateEquipment :one
INSERT INTO cctv.equipment (
    company_id,
    policy_id,
    serial_number,
    brand,
    model,
    type,
    location,
    installation_date,
    status
) VALUES (
    $1, $2, $3, $4, $5, $6, $7, $8, $9
)
RETURNING *;

-- name: UpdateEquipment :one
UPDATE cctv.equipment
SET 
    policy_id = COALESCE($3, policy_id),
    brand = COALESCE($4, brand),
    model = COALESCE($5, model),
    type = COALESCE($6, type),
    location = COALESCE($7, location),
    status = COALESCE($8, status),
    updated_at = CURRENT_TIMESTAMP
WHERE equipment_id = $1 AND company_id = $2  -- Multi-tenant: validar tenant
RETURNING *;

-- name: DeleteEquipment :exec
DELETE FROM cctv.equipment
WHERE equipment_id = $1 AND company_id = $2;  -- Multi-tenant: validar tenant

-- name: GetEquipmentStats :one
SELECT 
    COUNT(*) as total_equipment,
    COUNT(*) FILTER (WHERE status = 'active') as active_equipment,
    COUNT(*) FILTER (WHERE status = 'inactive') as inactive_equipment,
    COUNT(*) FILTER (WHERE status = 'maintenance') as maintenance_equipment,
    COUNT(DISTINCT type) as equipment_types
FROM cctv.equipment
WHERE company_id = $1;  -- Multi-tenant: filtrar por company_id

-- name: GetEquipmentByType :many
SELECT 
    equipment_id,
    company_id,
    serial_number,
    brand,
    model,
    type,
    location,
    status
FROM cctv.equipment
WHERE company_id = $1 AND type = $2  -- Multi-tenant: filtrar por company_id
ORDER BY created_at DESC;
