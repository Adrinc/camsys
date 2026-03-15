# 🤖 Análisis y Recomendación: Esquema de IA y Storage

## 📊 Situación Actual

**Esquemas existentes:**
- `public` - Tenants (infraestructura base)
- `auth` - Usuarios, roles, permisos
- `policies` - Clientes, pólizas, sitios
- `inventory` - Equipos, modelos, marcas
- `tickets` - Tickets, evidencias, comentarios
- `billing` - Facturas, pagos
- `collection` - Cobranza, estados de cuenta

---

## 💡 Recomendación de Arquitectura

### Opción Recomendada: Crear 2 Esquemas Nuevos

#### 1️⃣ **Esquema `storage`** 
Para manejo de archivos, documentos y evidencias multimedia.

**Responsabilidad:**
- Almacenamiento de archivos (fotos, videos, PDFs, etc.)
- Metadata de archivos
- Relación con MinIO/S3
- Versionado de archivos

#### 2️⃣ **Esquema `ai`**
Para todo lo relacionado con Inteligencia Artificial.

**Responsabilidad:**
- Configuraciones de modelos de IA
- Prompts y plantillas
- Historial de llamadas a APIs de IA
- Análisis generados por IA
- Costo y uso de tokens

---

## 🏗️ Diseño Propuesto

### Esquema `storage`

```sql
CREATE SCHEMA storage;

-- Tabla principal de archivos
CREATE TABLE storage.files (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    
    -- Metadata del archivo
    filename VARCHAR(255) NOT NULL,
    original_filename VARCHAR(255) NOT NULL,
    mime_type VARCHAR(100) NOT NULL,
    file_size BIGINT NOT NULL, -- bytes
    file_hash VARCHAR(64), -- SHA256 para detectar duplicados
    
    -- Ubicación
    storage_provider VARCHAR(50) DEFAULT 'minio', -- minio, s3, local
    storage_bucket VARCHAR(100),
    storage_path TEXT NOT NULL,
    storage_url TEXT, -- URL pública si aplica
    
    -- Clasificación
    category VARCHAR(50), -- ticket_evidence, equipment_photo, invoice_pdf, etc.
    related_entity_type VARCHAR(50), -- tickets, equipment, invoices, etc.
    related_entity_id UUID,
    
    -- Procesamiento
    is_processed BOOLEAN DEFAULT false,
    processed_at TIMESTAMPTZ,
    
    -- Metadata adicional
    metadata JSONB DEFAULT '{}', -- EXIF, dimensiones, duración, etc.
    
    -- Quien lo subió
    uploaded_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Tabla de procesamiento de archivos
CREATE TABLE storage.file_processing (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    file_id UUID NOT NULL REFERENCES storage.files(id) ON DELETE CASCADE,
    
    processing_type VARCHAR(50) NOT NULL, -- ai_analysis, ocr, thumbnail, compression
    status VARCHAR(20) DEFAULT 'pending', -- pending, processing, completed, failed
    
    -- Resultado
    result JSONB,
    error_message TEXT,
    
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);
```

### Esquema `ai`

```sql
CREATE SCHEMA ai;

-- Configuración de modelos de IA por tenant
CREATE TABLE ai.model_configs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    
    -- Identificación
    name VARCHAR(100) NOT NULL,
    provider VARCHAR(50) NOT NULL, -- openai, anthropic, google, azure, etc.
    model_name VARCHAR(100) NOT NULL, -- gpt-4, claude-3-opus, gemini-pro, etc.
    
    -- API Configuration
    api_key_encrypted TEXT, -- Encriptado
    api_endpoint TEXT,
    
    -- Parámetros por defecto
    default_temperature DECIMAL(3,2) DEFAULT 0.7,
    default_max_tokens INT DEFAULT 1000,
    default_top_p DECIMAL(3,2) DEFAULT 1.0,
    
    -- Límites y control
    max_tokens_per_request INT DEFAULT 4000,
    max_requests_per_day INT,
    monthly_budget_usd DECIMAL(10,2),
    
    -- Estado
    is_active BOOLEAN DEFAULT true,
    is_default BOOLEAN DEFAULT false,
    
    -- Metadata
    description TEXT,
    capabilities JSONB, -- {"vision": true, "function_calling": true, etc.}
    settings JSONB DEFAULT '{}',
    
    created_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT uq_model_configs_tenant_name UNIQUE(tenant_id, name)
);

-- Plantillas de prompts
CREATE TABLE ai.prompt_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID REFERENCES public.tenants(id) ON DELETE CASCADE, -- NULL = template global
    
    -- Identificación
    name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL, -- ticket_analysis, image_recognition, text_summary, etc.
    
    -- Prompt
    system_prompt TEXT,
    user_prompt_template TEXT NOT NULL, -- Con placeholders: {{ticket_description}}, {{image_url}}
    
    -- Configuración
    model_config_id UUID REFERENCES ai.model_configs(id),
    temperature DECIMAL(3,2),
    max_tokens INT,
    
    -- Metadata
    description TEXT,
    variables JSONB, -- ["ticket_description", "image_url", "client_name"]
    example_output TEXT,
    
    is_active BOOLEAN DEFAULT true,
    version INT DEFAULT 1,
    
    created_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Historial de llamadas a IA
CREATE TABLE ai.api_calls (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    
    -- Contexto
    model_config_id UUID REFERENCES ai.model_configs(id),
    prompt_template_id UUID REFERENCES ai.prompt_templates(id),
    
    -- Request
    provider VARCHAR(50) NOT NULL,
    model VARCHAR(100) NOT NULL,
    prompt_text TEXT NOT NULL,
    system_prompt TEXT,
    temperature DECIMAL(3,2),
    max_tokens INT,
    parameters JSONB,
    
    -- Response
    response_text TEXT,
    finish_reason VARCHAR(50), -- stop, length, content_filter, etc.
    
    -- Uso y costos
    prompt_tokens INT,
    completion_tokens INT,
    total_tokens INT,
    estimated_cost_usd DECIMAL(10,4),
    
    -- Performance
    latency_ms INT, -- Tiempo de respuesta en milisegundos
    
    -- Estado
    status VARCHAR(20) NOT NULL, -- success, error, timeout
    error_message TEXT,
    
    -- Trazabilidad
    related_entity_type VARCHAR(50), -- tickets, storage.files, etc.
    related_entity_id UUID,
    triggered_by UUID REFERENCES auth.users(id),
    
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Análisis generados por IA
CREATE TABLE ai.analyses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    
    -- Tipo de análisis
    analysis_type VARCHAR(50) NOT NULL, -- ticket_classification, image_damage_detection, text_sentiment, etc.
    
    -- Input
    input_type VARCHAR(50) NOT NULL, -- text, image, document, video
    input_reference UUID, -- ID del archivo, ticket, etc.
    
    -- Output
    result JSONB NOT NULL,
    confidence_score DECIMAL(5,4), -- 0.0 to 1.0
    
    -- Metadata
    api_call_id UUID REFERENCES ai.api_calls(id),
    model_used VARCHAR(100),
    processing_time_ms INT,
    
    -- Validación humana
    is_verified BOOLEAN DEFAULT false,
    verified_by UUID REFERENCES auth.users(id),
    verified_at TIMESTAMPTZ,
    verification_notes TEXT,
    
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Uso y costos por tenant (resumen)
CREATE TABLE ai.usage_summary (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
    
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    
    -- Estadísticas de uso
    total_api_calls INT DEFAULT 0,
    total_tokens INT DEFAULT 0,
    total_prompt_tokens INT DEFAULT 0,
    total_completion_tokens INT DEFAULT 0,
    
    -- Costos
    total_cost_usd DECIMAL(10,2) DEFAULT 0.00,
    
    -- Por proveedor
    usage_by_provider JSONB, -- {"openai": {"calls": 100, "cost": 2.50}, ...}
    
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT uq_usage_summary_tenant_period UNIQUE(tenant_id, period_start, period_end)
);

-- Índices
CREATE INDEX idx_files_tenant ON storage.files(tenant_id);
CREATE INDEX idx_files_category ON storage.files(category);
CREATE INDEX idx_files_entity ON storage.files(related_entity_type, related_entity_id);
CREATE INDEX idx_file_processing_status ON storage.file_processing(status);

CREATE INDEX idx_model_configs_tenant ON ai.model_configs(tenant_id);
CREATE INDEX idx_model_configs_active ON ai.model_configs(is_active);
CREATE INDEX idx_prompt_templates_category ON ai.prompt_templates(category);
CREATE INDEX idx_api_calls_tenant ON ai.api_calls(tenant_id);
CREATE INDEX idx_api_calls_created ON ai.api_calls(created_at);
CREATE INDEX idx_analyses_tenant ON ai.analyses(tenant_id);
CREATE INDEX idx_analyses_type ON ai.analyses(analysis_type);
CREATE INDEX idx_usage_summary_tenant ON ai.usage_summary(tenant_id);
```

---

## 🎯 Casos de Uso

### Caso 1: Análisis de Foto de Daño en Equipo

```sql
-- 1. Usuario sube foto
INSERT INTO storage.files (tenant_id, filename, ...)
VALUES (...);

-- 2. Se crea tarea de procesamiento
INSERT INTO storage.file_processing (file_id, processing_type)
VALUES (file_id, 'ai_analysis');

-- 3. Sistema hace llamada a IA (GPT-4 Vision)
INSERT INTO ai.api_calls (tenant_id, prompt_text, ...)
VALUES (...);

-- 4. Se guarda el análisis
INSERT INTO ai.analyses (analysis_type, result, ...)
VALUES ('image_damage_detection', '{"damage_type": "crack", "severity": "high"}', ...);
```

### Caso 2: Clasificación Automática de Ticket

```sql
-- 1. Se crea ticket
INSERT INTO tickets.tickets (...);

-- 2. Se usa template de prompt
SELECT user_prompt_template FROM ai.prompt_templates
WHERE category = 'ticket_classification';

-- 3. Se ejecuta llamada a IA
INSERT INTO ai.api_calls (...);

-- 4. Se guarda análisis
INSERT INTO ai.analyses (analysis_type, result, ...)
VALUES ('ticket_classification', '{"category": "preventive", "priority": "high"}', ...);

-- 5. Se actualiza ticket automáticamente
UPDATE tickets.tickets 
SET type = 'preventive', priority = 'high'
WHERE id = ticket_id;
```

---

## 📈 Ventajas de Esta Arquitectura

### ✅ Separación de Responsabilidades
- `storage`: Gestión de archivos
- `ai`: Inteligencia y análisis

### ✅ Multi-Tenant por Defecto
- Configuraciones de IA por tenant
- Presupuestos independientes
- Modelos diferentes por empresa

### ✅ Auditoría y Control
- Todas las llamadas registradas
- Costos rastreados
- Uso medible

### ✅ Flexibilidad
- Soporta múltiples proveedores
- Templates reutilizables
- Configuración granular

### ✅ Escalabilidad
- Resúmenes de uso por período
- Índices optimizados
- Validación humana de resultados

---

## 🚀 Propuesta de Implementación

### Fase 1: Esquema `storage`
1. Crear migración `000009_create_storage_schema.up.sql`
2. Crear queries en `storage.sql`
3. Crear handlers para upload/download
4. Integrar con MinIO

### Fase 2: Esquema `ai`
1. Crear migración `000010_create_ai_schema.up.sql`
2. Crear queries en `ai.sql`
3. Crear handlers para configuración
4. Implementar service de llamadas a IA

### Fase 3: Integración
1. Conectar `storage` con `ai` para análisis de archivos
2. Agregar análisis automático a tickets
3. Dashboard de uso de IA
4. Alertas de presupuesto

---

## 🎨 Features Habilitadas

Con esta arquitectura puedes implementar:

1. **Análisis de Imágenes**
   - Detección de daños en equipos
   - OCR de documentos
   - Clasificación de evidencias

2. **Procesamiento de Texto**
   - Resumen automático de tickets
   - Clasificación de prioridad
   - Sugerencias de solución

3. **Automatización**
   - Asignación inteligente de técnicos
   - Predicción de tiempos de resolución
   - Detección de patrones

4. **Control y Gestión**
   - Presupuesto por tenant
   - Límites de uso
   - Reportes de ROI de IA

---

¿Procedo a crear las migraciones SQL para estos esquemas?
