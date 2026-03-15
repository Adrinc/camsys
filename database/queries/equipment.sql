-- equipment.sql
-- Queries SQL para gestión de inventario CCTV (multi-tenant)
-- sqlc generará código Go type-safe desde estas queries

-- ============================================
-- QUERIES DE LECTURA (SELECT)
-- ============================================

-- name: GetEquipmentByID :one
SELECT 
    id, company_id, policy_id,
    equipment_type, brand, model, serial_number,
    location_name, location_address, location_lat, location_lng,
    status, installation_date, last_maintenance_date, next_maintenance_date,
    specifications, notes,
    created_at, updated_at
FROM equipment
WHERE id = $1 AND company_id = $2;

-- name: ListEquipmentByCompany :many
SELECT 
    id, policy_id, equipment_type, brand, model,
    serial_number, location_name, status,
    installation_date, next_maintenance_date
FROM equipment
WHERE company_id = $1
ORDER BY created_at DESC
LIMIT $2 OFFSET $3;

-- name: ListEquipmentByPolicy :many
SELECT 
    id, equipment_type, brand, model, serial_number,
    location_name, status, installation_date
FROM equipment
WHERE company_id = $1 AND policy_id = $2
ORDER BY location_name ASC;

-- name: ListEquipmentByType :many
SELECT 
    id, policy_id, brand, model, serial_number,
    location_name, status
FROM equipment
WHERE company_id = $1 AND equipment_type = $2
ORDER BY location_name ASC;

-- name: ListEquipmentByStatus :many
SELECT 
    id, policy_id, equipment_type, brand, model,
    serial_number, location_name, status
FROM equipment
WHERE company_id = $1 AND status = $2
ORDER BY created_at DESC;

-- name: GetEquipmentBySerialNumber :one
SELECT 
    id, company_id, policy_id,
    equipment_type, brand, model, serial_number,
    location_name, status
FROM equipment
WHERE serial_number = $1;

-- name: ListEquipmentNeedingMaintenance :many
SELECT 
    id, company_id, policy_id,
    equipment_type, brand, model, serial_number,
    location_name, last_maintenance_date, next_maintenance_date
FROM equipment
WHERE company_id = $1 
    AND status = 'active'
    AND next_maintenance_date <= $2
ORDER BY next_maintenance_date ASC;

-- name: CountEquipmentByCompany :one
SELECT COUNT(*)
FROM equipment
WHERE company_id = $1;

-- name: CountEquipmentByType :one
SELECT COUNT(*)
FROM equipment
WHERE company_id = $1 AND equipment_type = $2;

-- ============================================
-- QUERIES DE ESCRITURA (INSERT)
-- ============================================

-- name: CreateEquipment :one
INSERT INTO equipment (
    company_id,
    policy_id,
    equipment_type,
    brand,
    model,
    serial_number,
    location_name,
    location_address,
    location_lat,
    location_lng,
    status,
    installation_date,
    specifications,
    notes
) VALUES (
    $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14
)
RETURNING id, company_id, policy_id, equipment_type, serial_number, status, created_at;

-- ============================================
-- QUERIES DE ACTUALIZACIÓN (UPDATE)
-- ============================================

-- name: UpdateEquipmentStatus :exec
UPDATE equipment
SET 
    status = $3,
    updated_at = NOW()
WHERE id = $1 AND company_id = $2;

-- name: UpdateEquipmentLocation :exec
UPDATE equipment
SET 
    location_name = $3,
    location_address = $4,
    location_lat = $5,
    location_lng = $6,
    updated_at = NOW()
WHERE id = $1 AND company_id = $2;

-- name: UpdateEquipmentMaintenance :exec
UPDATE equipment
SET 
    last_maintenance_date = $3,
    next_maintenance_date = $4,
    updated_at = NOW()
WHERE id = $1 AND company_id = $2;

-- name: UpdateEquipmentInfo :exec
UPDATE equipment
SET 
    brand = $3,
    model = $4,
    serial_number = $5,
    updated_at = NOW()
WHERE id = $1 AND company_id = $2;

-- name: UpdateEquipmentSpecifications :exec
UPDATE equipment
SET 
    specifications = $3,
    updated_at = NOW()
WHERE id = $1 AND company_id = $2;

-- name: UpdateEquipmentNotes :exec
UPDATE equipment
SET 
    notes = $3,
    updated_at = NOW()
WHERE id = $1 AND company_id = $2;

-- ============================================
-- QUERIES DE ELIMINACIÓN (DELETE)
-- ============================================

-- name: DeleteEquipment :exec
DELETE FROM equipment
WHERE id = $1 AND company_id = $2;

-- name: DeleteEquipmentByPolicy :exec
DELETE FROM equipment
WHERE company_id = $1 AND policy_id = $2;

-- ============================================
-- QUERIES ANALÍTICAS
-- ============================================

-- name: GetEquipmentStats :one
SELECT 
    COUNT(*) as total,
    COUNT(*) FILTER (WHERE status = 'active') as active,
    COUNT(*) FILTER (WHERE status = 'inactive') as inactive,
    COUNT(*) FILTER (WHERE status = 'maintenance') as in_maintenance,
    COUNT(*) FILTER (WHERE status = 'damaged') as damaged,
    COUNT(*) FILTER (WHERE equipment_type = 'camera') as cameras,
    COUNT(*) FILTER (WHERE equipment_type = 'dvr') as dvrs,
    COUNT(*) FILTER (WHERE equipment_type = 'nvr') as nvrs
FROM equipment
WHERE company_id = $1;

-- name: GetEquipmentByBrand :many
SELECT 
    brand,
    COUNT(*) as total,
    COUNT(*) FILTER (WHERE status = 'active') as active
FROM equipment
WHERE company_id = $1
GROUP BY brand
ORDER BY total DESC;

-- name: GetMaintenanceSchedule :many
SELECT 
    e.id,
    e.equipment_type,
    e.brand,
    e.model,
    e.serial_number,
    e.location_name,
    e.next_maintenance_date,
    p.policy_number,
    c.name as client_name
FROM equipment e
INNER JOIN policies p ON e.policy_id = p.id
INNER JOIN clients c ON p.client_id = c.id
WHERE e.company_id = $1 
    AND e.status = 'active'
    AND e.next_maintenance_date IS NOT NULL
ORDER BY e.next_maintenance_date ASC;
