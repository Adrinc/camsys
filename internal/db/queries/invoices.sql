-- name: GetInvoiceByID :one
SELECT 
    i.invoice_id,
    i.invoice_number,
    i.company_id,
    i.policy_id,
    i.issue_date,
    i.due_date,
    i.subtotal,
    i.tax,
    i.total,
    i.status,
    i.payment_date,
    i.created_at,
    i.updated_at,
    c.name as company_name,
    c.rfc as company_rfc,
    p.policy_number
FROM cctv.invoices i
LEFT JOIN cctv.companies c ON i.company_id = c.company_id
LEFT JOIN cctv.policies p ON i.policy_id = p.policy_id
WHERE i.invoice_id = $1 AND i.company_id = $2;  -- Multi-tenant: validar tenant

-- name: GetInvoiceByNumber :one
SELECT 
    invoice_id,
    invoice_number,
    company_id,
    policy_id,
    issue_date,
    due_date,
    subtotal,
    tax,
    total,
    status,
    payment_date,
    created_at,
    updated_at
FROM cctv.invoices
WHERE company_id = $1 AND invoice_number = $2;  -- Multi-tenant: validar tenant

-- name: GetInvoicesByCompany :many
SELECT 
    i.invoice_id,
    i.invoice_number,
    i.policy_id,
    i.issue_date,
    i.due_date,
    i.subtotal,
    i.tax,
    i.total,
    i.status,
    i.payment_date,
    i.created_at,
    p.policy_number
FROM cctv.invoices i
LEFT JOIN cctv.policies p ON i.policy_id = p.policy_id
WHERE i.company_id = $1
ORDER BY i.issue_date DESC
LIMIT $2 OFFSET $3;

-- name: GetPendingInvoices :many
SELECT 
    i.invoice_id,
    i.invoice_number,
    i.company_id,
    i.issue_date,
    i.due_date,
    i.subtotal,
    i.tax,
    i.total,
    i.status,
    c.name as company_name,
    c.email as company_email
FROM cctv.invoices i
JOIN cctv.companies c ON i.company_id = c.company_id
WHERE i.company_id = $1  -- Multi-tenant: filtrar por company_id
    AND i.status = 'issued'
    AND i.due_date < CURRENT_DATE
ORDER BY i.due_date ASC;

-- name: CreateInvoice :one
INSERT INTO cctv.invoices (
    invoice_number,
    company_id,
    policy_id,
    issue_date,
    due_date,
    subtotal,
    tax,
    total,
    status
) VALUES (
    $1, $2, $3, $4, $5, $6, $7, $8, $9
)
RETURNING *;

-- name: UpdateInvoiceStatus :one
UPDATE cctv.invoices
SET 
    status = $3,
    payment_date = CASE 
        WHEN $3 = 'paid' THEN CURRENT_TIMESTAMP
        ELSE payment_date
    END,
    updated_at = CURRENT_TIMESTAMP
WHERE invoice_id = $1 AND company_id = $2  -- Multi-tenant: validar tenant
RETURNING *;

-- name: GetInvoiceStats :one
SELECT 
    COUNT(*) as total_invoices,
    COUNT(*) FILTER (WHERE status = 'issued') as issued_invoices,
    COUNT(*) FILTER (WHERE status = 'paid') as paid_invoices,
    COUNT(*) FILTER (WHERE status = 'cancelled') as cancelled_invoices,
    COALESCE(SUM(total) FILTER (WHERE status = 'paid'), 0) as total_paid,
    COALESCE(SUM(total) FILTER (WHERE status = 'issued'), 0) as total_pending,
    COUNT(*) FILTER (WHERE due_date < CURRENT_DATE AND status = 'issued') as overdue_invoices
FROM cctv.invoices
WHERE company_id = $1 AND issue_date >= $2;  -- Multi-tenant: filtrar por company_id
