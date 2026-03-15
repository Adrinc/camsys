-- name: GetTicketByID :one
SELECT 
    t.ticket_id,
    t.ticket_number,
    t.company_id,
    t.equipment_id,
    t.created_by,
    t.assigned_to,
    t.type,
    t.priority,
    t.status,
    t.title,
    t.description,
    t.resolution_notes,
    t.created_at,
    t.updated_at,
    t.resolved_at,
    c.name as company_name,
    e.serial_number as equipment_serial,
    e.brand as equipment_brand,
    e.model as equipment_model,
    u1.first_name || ' ' || u1.last_name as created_by_name,
    u2.first_name || ' ' || u2.last_name as assigned_to_name
FROM cctv.tickets t
LEFT JOIN cctv.companies c ON t.company_id = c.company_id
LEFT JOIN cctv.equipment e ON t.equipment_id = e.equipment_id
LEFT JOIN auth.users u1 ON t.created_by = u1.user_id
LEFT JOIN auth.users u2 ON t.assigned_to = u2.user_id
WHERE t.ticket_id = $1 AND t.company_id = $2;  -- Multi-tenant: validar tenant

-- name: GetTicketsByCompany :many
SELECT 
    t.ticket_id,
    t.ticket_number,
    t.company_id,
    t.equipment_id,
    t.created_by,
    t.assigned_to,
    t.type,
    t.priority,
    t.status,
    t.title,
    t.description,
    t.resolution_notes,
    t.created_at,
    t.updated_at,
    t.resolved_at,
    e.serial_number as equipment_serial,
    e.brand as equipment_brand,
    e.model as equipment_model
FROM cctv.tickets t
LEFT JOIN cctv.equipment e ON t.equipment_id = e.equipment_id
WHERE t.company_id = $1
ORDER BY t.created_at DESC
LIMIT $2 OFFSET $3;

-- name: GetTicketsByStatus :many
SELECT 
    t.ticket_id,
    t.ticket_number,
    t.company_id,
    t.equipment_id,
    t.created_by,
    t.assigned_to,
    t.type,
    t.priority,
    t.status,
    t.title,
    t.description,
    t.created_at,
    t.updated_at,
    c.name as company_name,
    e.serial_number as equipment_serial
FROM cctv.tickets t
LEFT JOIN cctv.companies c ON t.company_id = c.company_id
LEFT JOIN cctv.equipment e ON t.equipment_id = e.equipment_id
WHERE t.company_id = $1 AND t.status = $2  -- Multi-tenant: filtrar por company_id
ORDER BY 
    CASE t.priority
        WHEN 'urgent' THEN 1
        WHEN 'high' THEN 2
        WHEN 'medium' THEN 3
        WHEN 'low' THEN 4
    END,
    t.created_at DESC
LIMIT $3 OFFSET $4;

-- name: GetTicketsByAssignedUser :many
SELECT 
    t.ticket_id,
    t.ticket_number,
    t.company_id,
    t.equipment_id,
    t.type,
    t.priority,
    t.status,
    t.title,
    t.description,
    t.created_at,
    t.updated_at,
    c.name as company_name,
    e.serial_number as equipment_serial
FROM cctv.tickets t
LEFT JOIN cctv.companies c ON t.company_id = c.company_id
LEFT JOIN cctv.equipment e ON t.equipment_id = e.equipment_id
WHERE t.company_id = $1 AND t.assigned_to = $2  -- Multi-tenant: filtrar por company_id
    AND t.status IN ('open', 'in_progress')
ORDER BY 
    CASE t.priority
        WHEN 'urgent' THEN 1
        WHEN 'high' THEN 2
        WHEN 'medium' THEN 3
        WHEN 'low' THEN 4
    END,
    t.created_at DESC;

-- name: CreateTicket :one
INSERT INTO cctv.tickets (
    ticket_number,
    company_id,
    equipment_id,
    created_by,
    type,
    priority,
    status,
    title,
    description
) VALUES (
    $1, $2, $3, $4, $5, $6, $7, $8, $9
)
RETURNING *;

-- name: UpdateTicketStatus :one
UPDATE cctv.tickets
SET 
    status = $3,
    updated_at = CURRENT_TIMESTAMP,
    resolved_at = CASE 
        WHEN $3 = 'resolved' OR $3 = 'closed' THEN CURRENT_TIMESTAMP
        ELSE resolved_at
    END
WHERE ticket_id = $1 AND company_id = $2  -- Multi-tenant: validar tenant
RETURNING *;

-- name: AssignTicket :one
UPDATE cctv.tickets
SET 
    assigned_to = $3,
    status = CASE 
        WHEN status = 'open' THEN 'in_progress'
        ELSE status
    END,
    updated_at = CURRENT_TIMESTAMP
WHERE ticket_id = $1 AND company_id = $2  -- Multi-tenant: validar tenant
RETURNING *;

-- name: AddResolutionNotes :one
UPDATE cctv.tickets
SET 
    resolution_notes = $3,
    updated_at = CURRENT_TIMESTAMP
WHERE ticket_id = $1 AND company_id = $2  -- Multi-tenant: validar tenant
RETURNING *;

-- name: GetTicketStats :one
SELECT 
    COUNT(*) as total_tickets,
    COUNT(*) FILTER (WHERE status = 'open') as open_tickets,
    COUNT(*) FILTER (WHERE status = 'in_progress') as in_progress_tickets,
    COUNT(*) FILTER (WHERE status = 'resolved') as resolved_tickets,
    COUNT(*) FILTER (WHERE status = 'closed') as closed_tickets,
    COUNT(*) FILTER (WHERE type = 'preventive') as preventive_tickets,
    COUNT(*) FILTER (WHERE type = 'unplanned') as unplanned_tickets,
    COUNT(*) FILTER (WHERE priority = 'urgent') as urgent_tickets,
    AVG(EXTRACT(EPOCH FROM (resolved_at - created_at))/3600) FILTER (WHERE resolved_at IS NOT NULL) as avg_resolution_hours
FROM cctv.tickets
WHERE company_id = $1 AND created_at >= $2;  -- Multi-tenant: filtrar por company_id

-- name: GetTicketsByEquipment :many
SELECT 
    t.ticket_id,
    t.ticket_number,
    t.type,
    t.priority,
    t.status,
    t.title,
    t.description,
    t.created_at,
    t.resolved_at
FROM cctv.tickets t
WHERE t.company_id = $1 AND t.equipment_id = $2  -- Multi-tenant: validar tenant y equipment
ORDER BY t.created_at DESC;
