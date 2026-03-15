-- 000009_billing.up.sql
-- Facturación y pagos con soporte multi-tenant

-- +goose Up

-- ============================================
-- TABLA: payment_methods (Métodos de pago)
-- ============================================

CREATE TABLE IF NOT EXISTS billing.payment_methods (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    
    -- Identificación
    name VARCHAR(100) NOT NULL,                 -- Nombre: 'Transferencia', 'Tarjeta', etc.
    code VARCHAR(50) NOT NULL,                  -- Código: 'transfer', 'card', 'cash'
    description TEXT,
    
    -- Configuración
    requires_reference BOOLEAN DEFAULT false,   -- Requiere número de referencia
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    
    -- Orden
    sort_order INT DEFAULT 0,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT uq_payment_methods_tenant_code UNIQUE (tenant_id, code)
);

CREATE INDEX idx_payment_methods_tenant ON billing.payment_methods(tenant_id);

-- ============================================
-- TABLA: invoices (Facturas)
-- ============================================

CREATE TABLE IF NOT EXISTS billing.invoices (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    client_id UUID NOT NULL REFERENCES cctv.clients(id) ON DELETE CASCADE,
    policy_id UUID REFERENCES cctv.policies(id),
    
    -- Identificación
    invoice_number VARCHAR(50) NOT NULL,        -- Número de factura único
    
    -- Tipo
    invoice_type VARCHAR(50) DEFAULT 'service', -- service, parts, installation, other
    
    -- Período facturado
    period_start DATE,
    period_end DATE,
    
    -- Fechas
    issue_date DATE NOT NULL,
    due_date DATE NOT NULL,
    
    -- Montos
    subtotal DECIMAL(12, 2) NOT NULL,
    tax_rate DECIMAL(5, 2) DEFAULT 16.00,       -- IVA 16%
    tax_amount DECIMAL(12, 2) NOT NULL,
    discount_amount DECIMAL(12, 2) DEFAULT 0,
    total DECIMAL(12, 2) NOT NULL,
    currency VARCHAR(3) DEFAULT 'USD',
    
    -- Estado
    status VARCHAR(50) NOT NULL DEFAULT 'draft',
    -- draft, sent, viewed, paid, partial, overdue, cancelled, refunded
    
    -- Pagos
    amount_paid DECIMAL(12, 2) DEFAULT 0,
    balance_due DECIMAL(12, 2) GENERATED ALWAYS AS (total - amount_paid) STORED,
    
    -- CFDI (México)
    cfdi_uuid VARCHAR(100),                     -- UUID del CFDI
    cfdi_xml_url VARCHAR(500),                  -- URL del XML
    cfdi_pdf_url VARCHAR(500),                  -- URL del PDF
    
    -- Notas
    notes TEXT,
    internal_notes TEXT,
    
    -- Fechas de estado
    sent_at TIMESTAMPTZ,
    viewed_at TIMESTAMPTZ,
    paid_at TIMESTAMPTZ,
    cancelled_at TIMESTAMPTZ,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    updated_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT uq_invoices_tenant_number UNIQUE (tenant_id, invoice_number),
    CONSTRAINT chk_invoice_type CHECK (invoice_type IN ('service', 'parts', 'installation', 'other')),
    CONSTRAINT chk_invoice_status CHECK (status IN ('draft', 'sent', 'viewed', 'paid', 'partial', 'overdue', 'cancelled', 'refunded'))
);

CREATE INDEX idx_invoices_tenant ON billing.invoices(tenant_id);
CREATE INDEX idx_invoices_client ON billing.invoices(client_id);
CREATE INDEX idx_invoices_policy ON billing.invoices(policy_id);
CREATE INDEX idx_invoices_number ON billing.invoices(tenant_id, invoice_number);
CREATE INDEX idx_invoices_status ON billing.invoices(tenant_id, status);
CREATE INDEX idx_invoices_due_date ON billing.invoices(due_date) WHERE status NOT IN ('paid', 'cancelled', 'refunded');
CREATE INDEX idx_invoices_overdue ON billing.invoices(tenant_id, due_date) WHERE status = 'overdue';

-- ============================================
-- TABLA: invoice_items (Líneas de factura)
-- ============================================

CREATE TABLE IF NOT EXISTS billing.invoice_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    invoice_id UUID NOT NULL REFERENCES billing.invoices(id) ON DELETE CASCADE,
    
    -- Descripción
    description VARCHAR(500) NOT NULL,
    
    -- Cantidades
    quantity DECIMAL(10, 2) NOT NULL DEFAULT 1,
    unit_price DECIMAL(12, 2) NOT NULL,
    
    -- Descuento por línea
    discount_percent DECIMAL(5, 2) DEFAULT 0,
    discount_amount DECIMAL(12, 2) DEFAULT 0,
    
    -- Total de línea
    line_total DECIMAL(12, 2) NOT NULL,
    
    -- Referencia (opcional)
    reference_type VARCHAR(50),                 -- policy, ticket, asset
    reference_id UUID,
    
    -- Orden
    sort_order INT DEFAULT 0,
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_invoice_items_tenant ON billing.invoice_items(tenant_id);
CREATE INDEX idx_invoice_items_invoice ON billing.invoice_items(invoice_id);

-- ============================================
-- TABLA: payments (Pagos recibidos)
-- ============================================

CREATE TABLE IF NOT EXISTS billing.payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    invoice_id UUID NOT NULL REFERENCES billing.invoices(id) ON DELETE CASCADE,
    payment_method_id UUID REFERENCES billing.payment_methods(id),
    
    -- Monto
    amount DECIMAL(12, 2) NOT NULL,
    currency VARCHAR(3) DEFAULT 'USD',
    
    -- Fecha
    payment_date DATE NOT NULL,
    
    -- Referencia
    reference_number VARCHAR(100),              -- Número de referencia/transacción
    
    -- Estado
    status VARCHAR(50) DEFAULT 'completed',     -- pending, completed, failed, refunded
    
    -- Notas
    notes TEXT,
    
    -- Comprobante
    receipt_url VARCHAR(500),                   -- URL del comprobante
    
    -- Auditoría
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    
    -- Constraints
    CONSTRAINT chk_payment_status CHECK (status IN ('pending', 'completed', 'failed', 'refunded'))
);

CREATE INDEX idx_payments_tenant ON billing.payments(tenant_id);
CREATE INDEX idx_payments_invoice ON billing.payments(invoice_id);
CREATE INDEX idx_payments_date ON billing.payments(payment_date DESC);
CREATE INDEX idx_payments_status ON billing.payments(tenant_id, status);

-- ============================================
-- TRIGGERS
-- ============================================

CREATE TRIGGER trg_payment_methods_updated_at
    BEFORE UPDATE ON billing.payment_methods
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER trg_invoices_updated_at
    BEFORE UPDATE ON billing.invoices
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER trg_payments_updated_at
    BEFORE UPDATE ON billing.payments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- COMENTARIOS
-- ============================================

COMMENT ON TABLE billing.payment_methods IS 'Catálogo de métodos de pago';
COMMENT ON TABLE billing.invoices IS 'Facturas emitidas a clientes';
COMMENT ON TABLE billing.invoice_items IS 'Líneas/conceptos de cada factura';
COMMENT ON TABLE billing.payments IS 'Pagos recibidos contra facturas';
COMMENT ON COLUMN billing.invoices.balance_due IS 'Saldo pendiente (calculado automáticamente)';
COMMENT ON COLUMN billing.invoices.cfdi_uuid IS 'UUID del CFDI para facturación electrónica México';

-- +goose Down

DROP TRIGGER IF EXISTS trg_payments_updated_at ON billing.payments;
DROP TRIGGER IF EXISTS trg_invoices_updated_at ON billing.invoices;
DROP TRIGGER IF EXISTS trg_payment_methods_updated_at ON billing.payment_methods;

DROP TABLE IF EXISTS billing.payments CASCADE;
DROP TABLE IF EXISTS billing.invoice_items CASCADE;
DROP TABLE IF EXISTS billing.invoices CASCADE;
DROP TABLE IF EXISTS billing.payment_methods CASCADE;
