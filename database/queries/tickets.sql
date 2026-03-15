-- tickets.sql
-- Queries SQL para gestión de tickets en SyMTickets CCTV
-- sqlc generará código Go type-safe desde estas queries
-- MODELO MULTI-TENANT: Todas las queries incluyen company_id para aislamiento

-- ============================================
-- QUERIES DE LECTURA (SELECT)
-- ============================================

-- name: GetTicketByID :one
SELECT 
    id, company_id, policy_id, client_id, technician_id,
    title, description, status, priority,
    created_at, updated_at
FROM tickets
WHERE id = $1 AND company_id = $2;

-- name: ListAllTickets :many
SELECT 
    id, company_id, policy_id, client_id, title, status, 
    priority, created_at
FROM tickets
WHERE company_id = $1
ORDER BY created_at DESC
LIMIT $2 OFFSET $3;

-- name: ListTicketsByStatus :many
SELECT 
    id, company_id, policy_id, client_id, technician_id,
    title, status, priority, created_at
FROM tickets
WHERE company_id = $1 AND status = $2
ORDER BY priority DESC, created_at ASC;

-- name: ListPendingTickets :many
SELECT 
    id, company_id, policy_id, client_id, title, 
    priority, created_at
FROM tickets
WHERE company_id = $1 AND status = 'pending'
ORDER BY priority DESC, created_at ASC;

-- name: ListTicketsByTechnician :many
SELECT 
    id, company_id, policy_id, client_id, title, status, 
    priority, created_at
FROM tickets
WHERE company_id = $1 AND technician_id = $2
ORDER BY created_at DESC;

-- name: GetTicketWithDetails :one
-- Query compleja con JOINs para obtener todos los detalles
SELECT 
    -- Ticket
    t.id as ticket_id,
    t.company_id,
    t.title,
    t.description,
    t.status,
    t.priority,
    t.created_at,
    t.updated_at,
    
    -- Policy
    p.id as policy_id,
    p.policy_number as policy_number,
    
    -- Client
    c.id as client_id,
    c.name as client_name,
    c.email as client_email,
    c.phone as client_phone,
    
    -- Technician (puede ser NULL)
    u.id as technician_id,
    u.name as technician_name,
    u.email as technician_email
FROM tickets t
INNER JOIN policies p ON t.policy_id = p.id
INNER JOIN clients c ON t.client_id = c.id
LEFT JOIN users u ON t.technician_id = u.id
WHERE t.id = $1 AND t.company_id = $2;

-- name: CountTicketsByStatus :one
SELECT COUNT(*)
FROM tickets
WHERE company_id = $1 AND status = $2;

-- name: CountTicketsByPriority :one
SELECT COUNT(*)
FROM tickets
WHERE company_id = $1 AND priority = $2 AND status != 'completed';

-- ============================================
-- QUERIES DE ESCRITURA (INSERT)
-- ============================================

-- name: CreateTicket :one
INSERT INTO tickets (
    company_id,
    policy_id,
    client_id,
    title,
    description,
    status,
    priority
) VALUES (
    $1, $2, $3, $4, $5, $6, $7
)
RETURNING id, company_id, policy_id, client_id, title, status, priority, created_at;

-- ============================================
-- QUERIES DE ACTUALIZACIÓN (UPDATE)
-- ============================================

-- name: UpdateTicketStatus :exec
UPDATE tickets
SET 
    status = $3,
    updated_at = NOW()
WHERE id = $1 AND company_id = $2;

-- name: AssignTicketToTechnician :exec
UPDATE tickets
SET 
    technician_id = $3,
    status = 'assigned',
    updated_at = NOW()
WHERE id = $1 AND company_id = $2;

-- name: UpdateTicketDescription :exec
UPDATE tickets
SET 
    description = $3,
    updated_at = NOW()
WHERE id = $1 AND company_id = $2;

-- name: UpdateTicketPriority :exec
UPDATE tickets
SET 
    priority = $3,
    updated_at = NOW()
WHERE id = $1 AND company_id = $2;

-- name: CompleteTicket :exec
UPDATE tickets
SET 
    status = 'completed',
    updated_at = NOW()
WHERE id = $1 AND company_id = $2;

-- ============================================
-- QUERIES DE ELIMINACIÓN (DELETE)
-- ============================================

-- name: DeleteTicket :exec
DELETE FROM tickets
WHERE id = $1 AND company_id = $2;

-- name: DeleteTicketsByClient :exec
DELETE FROM tickets
WHERE company_id = $1 AND client_id = $2;

-- ============================================
-- QUERIES ANALÍTICAS
-- ============================================

-- name: GetTicketStats :one
SELECT 
    COUNT(*) as total,
    COUNT(*) FILTER (WHERE status = 'pending') as pending,
    COUNT(*) FILTER (WHERE status = 'assigned') as assigned,
    COUNT(*) FILTER (WHERE status = 'in-progress') as in_progress,
    COUNT(*) FILTER (WHERE status = 'completed') as completed,
    COUNT(*) FILTER (WHERE priority = 'urgent') as urgent
FROM tickets
WHERE company_id = $1;

-- name: GetTechnicianWorkload :many
SELECT 
    u.id as technician_id,
    u.name as technician_name,
    COUNT(*) as active_tickets,
    COUNT(*) FILTER (WHERE t.priority = 'urgent') as urgent_tickets
FROM users u
INNER JOIN company_users cu ON u.id = cu.user_id
LEFT JOIN tickets t ON u.id = t.technician_id 
    AND t.status IN ('assigned', 'in-progress')
    AND t.company_id = $1
WHERE cu.company_id = $1 
    AND cu.role = 'technician'
    AND cu.status = 'active'
GROUP BY u.id, u.name
ORDER BY active_tickets DESC;

-- ============================================
-- NOTAS:
-- ============================================
-- MULTI-TENANT: company_id SIEMPRE debe ser el primer o segundo parámetro
-- en queries WHERE para aprovechar índices compuestos.
--
-- Anotaciones sqlc:
--   :one     - Retorna un solo registro (error si 0 o >1)
--   :many    - Retorna slice de registros
--   :exec    - No retorna datos (solo error)
--   :execrows - Retorna número de filas afectadas
--
-- Parámetros:
--   $1, $2, $3 - Posicionales (recomendado)
--   @param     - Nombrados (opcional)
--
-- sqlc genera automáticamente:
-- - Structs Go para cada query
-- - Funciones type-safe
-- - Manejo de NULLs
-- - Scanning automático
