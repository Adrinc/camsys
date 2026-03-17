# Propuesta Fase 2: Gemini Embedding para Catalogo Tecnico de Camaras

## 1. Objetivo

Complementar el catalogo y ficha tecnica de camaras con una capa de busqueda semantica y recuperacion de contexto usando Gemini Embedding en Vertex AI.

La idea no es reemplazar:

- el parseador determinista de Excel
- el importador actual
- la normalizacion de datos

La idea es agregar una segunda capa para resolver mejor:

- busquedas tecnicas complejas
- comparacion por similitud
- sugerencia de reemplazos
- consulta sobre datasheets PDF, imagenes y especificaciones no normalizadas

## 2. Recomendacion General

Si, tiene sentido incorporar Gemini en la Fase 2.

Pero lo recomendaria con este enfoque:

1. `Fase 1`
   parser determinista + catalogo estructurado + ficha tecnica tradicional
2. `Fase 2`
   Gemini Embedding para busqueda semantica y recuperacion avanzada
3. `Fase 3`
   razonamiento asistido sobre resultados recuperados, usando Claude o Gemini segun el caso

En otras palabras:

- importacion y alta de datos: determinista
- consulta avanzada y descubrimiento: embeddings
- explicacion y recomendacion: LLM generativo

## 3. Por que Gemini Embedding encaja bien aqui

Para el dominio CCTV, la informacion relevante vive en varios formatos:

- nombre y metadata del modelo
- especificaciones JSON
- comentarios tecnicos
- PDF de datasheet
- imagenes del equipo
- observaciones de instalacion

Gemini Embedding es especialmente atractivo porque permite trabajar con un espacio semantico multimodal. Eso abre la puerta a que el catalogo no dependa solo de campos exactos, sino tambien de significado tecnico.

Casos de uso concretos:

1. Buscar:
   `camara exterior 4mp con poe y onvif similar a axis m3067`
2. Encontrar reemplazos:
   `que modelo se parece mas al instalado pero con mayor IR`
3. Consultar PDF:
   `esta camara soporta WDR real y tarjeta SD`
4. Encontrar modelos por concepto:
   `camara discreta para interior tipo mini dome`
5. Hacer matching entre inventario importado y catalogo global:
   cuando el nombre del modelo viene sucio o incompleto

## 4. Restricciones reales de la tecnologia

Con base en la documentacion oficial actual de Vertex AI para `Gemini Embedding 2`, hay varias restricciones importantes que debemos respetar:

1. El modelo aparece como `Preview`.
2. El identificador publicado es `gemini-embedding-2-preview`.
3. La salida soporta hasta `3072` dimensiones.
4. El limite de entrada indicado es de hasta `8192` tokens.
5. La pagina indica soporte multimodal:
   texto, imagen, PDF, video y audio.
6. La documentacion marca `Single input`, es decir, no conviene diseñar la ingesta asumiendo batch nativo por request.
7. Se documenta disponibilidad en `us-central1`.

Estas restricciones son importantes porque afectan:

- diseño de costos
- throughput de indexacion
- estrategia de chunks
- rollout por tenant

## 5. Propuesta de Arquitectura

### 5.1 Principio de arquitectura

No recomiendo meter una base vectorial separada en la primera version.

La mejor ruta para `symticketscctv` es:

- seguir usando PostgreSQL
- agregar `pgvector`
- guardar embeddings ahi mismo

Ventajas:

- menos infraestructura
- multi-tenant mas simple
- backups unificados
- deployment local y Docker mas sencillo

### 5.2 Componentes

#### A. Fuente estructurada

- `inventory.models`
- `inventory.cameras`
- `inventory.brands`
- `inventory.model_documents`

#### B. Fuente documental

- datasheets PDF en MinIO
- manuales
- notas tecnicas
- imagenes del modelo

#### C. Capa de extraccion

Pipelines para convertir a texto indexable:

- flatten de `specifications JSONB`
- OCR o extraccion de texto de PDF
- metadata de imagen
- notas de soporte

#### D. Capa vectorial

Embeddings generados con Gemini y almacenados en PostgreSQL.

#### E. Capa de consulta

- busqueda semantica por similitud
- ranking hibrido:
  filtros estructurados + vector similarity
- optional reranking o respuesta generativa final

## 6. Propuesta de Datos

## 6.1 Extension de base

Nueva migracion recomendada:

- `CREATE EXTENSION IF NOT EXISTS vector;`

## 6.2 Tablas sugeridas

### `intelligence.embedding_documents`

Representa cada documento o fragmento indexable.

Campos sugeridos:

- `id`
- `tenant_id`
- `entity_type`
- `entity_id`
- `source_type`
- `source_file_id`
- `title`
- `content_text`
- `content_summary`
- `chunk_index`
- `content_hash`
- `metadata JSONB`
- `created_at`
- `updated_at`

Ejemplos de `entity_type`:

- `inventory_model`
- `inventory_model_datasheet`
- `inventory_camera`
- `inventory_replacement_candidate`

### `intelligence.embedding_vectors`

Representa el embedding generado por proveedor/modelo.

Campos sugeridos:

- `id`
- `tenant_id`
- `document_id`
- `model_config_id`
- `provider`
- `model_name`
- `task_type`
- `embedding vector(3072)`
- `dimensions`
- `modality`
- `created_at`

Indices sugeridos:

- HNSW o IVFFlat sobre `embedding`
- indices por `tenant_id`
- indices por `entity_type`

### `inventory.model_replacements`

Ya propuesto en el documento del catalogo.

Aqui cobra mas valor porque puede llenarse:

- manualmente
- por reglas
- por sugerencia semantica validada por usuario

## 7. Integracion con la capa IA existente

Actualmente `symticketscctv` ya tiene:

- `intelligence.model_configs`
- `intelligence.api_calls`
- `intelligence.analyses`

Eso nos ayuda mucho porque no necesitamos inventar otra capa de configuracion.

### 7.1 Modelo recomendado en `intelligence.model_configs`

Registrar un modelo como:

- `provider = google`
- `model_name = gemini-embedding-2-preview`

Y usar `settings JSONB` para guardar configuracion de Vertex AI, por ejemplo:

```json
{
  "vertex_project_id": "mi-proyecto-gcp",
  "vertex_location": "us-central1",
  "auth_mode": "service_account",
  "embedding_dimensions": 3072,
  "modality_support": ["text", "image", "pdf"],
  "query_task_type": "RETRIEVAL_QUERY",
  "document_task_type": "RETRIEVAL_DOCUMENT"
}
```

### 7.2 Recomendacion de seguridad

No guardar credenciales de Google en texto plano.

Opciones recomendadas:

1. Guardar referencia a secreto externo
2. Guardar `service_account_json` encriptado
3. Mejor aun:
   usar credenciales de infraestructura y no por tenant, si el entorno lo permite

## 8. Flujo recomendado

## 8.1 Indexacion de catalogo

1. Se crea o actualiza un modelo en `inventory.models`
2. El sistema construye un `documento tecnico canonico`:
   marca + nombre + specs normalizadas + specs JSON + aliases
3. Se divide en chunks si hace falta
4. Se manda a Gemini Embedding como `RETRIEVAL_DOCUMENT`
5. Se guarda el embedding en PostgreSQL

## 8.2 Indexacion de PDF

1. Se sube datasheet a MinIO
2. Se extrae texto del PDF
3. Se generan chunks semanticos por seccion
4. Se mandan a Gemini Embedding
5. Se ligan al `model_id`

## 8.3 Consulta

1. Usuario escribe consulta:
   `camara exterior poe 4mp similar a la instalada en recepcion`
2. El backend genera embedding de query con `RETRIEVAL_QUERY`
3. Busca vecinos mas cercanos filtrando por tenant o catalogo global
4. Mezcla eso con filtros estructurados
5. Devuelve:
   modelos candidatos, score, resumen y razones

## 8.4 Respuesta enriquecida

Opcionalmente:

- Claude o Gemini resumen los resultados recuperados
- pero siempre sobre evidencia concreta ya recuperada

Eso reduce alucinacion y mejora trazabilidad.

## 9. Casos de Uso Prioritarios

### 9.1 Busqueda semantica de modelos

Ejemplos:

- `mini dome para interior con audio`
- `camara PTZ para patio con buen zoom`
- `reemplazo para hikvision vieja con poe`

### 9.2 Comparador inteligente

Ademas de comparar atributos exactos, mostrar:

- similitud general
- diferencias relevantes
- fortalezas y limitaciones

### 9.3 Reemplazos sugeridos

Cuando una camara ya no tiene soporte o esta descontinuada:

- sugerir 3 reemplazos cercanos
- explicar tradeoffs

### 9.4 Matching de inventario importado

Si en el Excel viene:

- nombre truncado
- alias OEM
- codigo parcial

La capa semantica puede ayudar a sugerir el `model_id` correcto.

## 10. Plan de Implementacion

### Iteracion A: Fundacion tecnica

1. Agregar `pgvector`
2. Crear tablas de documentos y embeddings
3. Definir pipeline de chunking
4. Registrar provider `google` en `intelligence.model_configs`

Entregable:

- infraestructura lista para embeddings

### Iteracion B: Indexacion de modelos

1. Construir documento canonico por modelo
2. Generar embeddings de modelos
3. Crear endpoint de reindexacion
4. Crear endpoint de busqueda semantica

Entregable:

- catalogo con semantic search basico

### Iteracion C: Indexacion de datasheets PDF

1. Adjuntar datasheets en MinIO
2. Extraer texto de PDF
3. Indexar por chunks
4. Vincular resultados a la ficha tecnica

Entregable:

- ficha enriquecida con consulta sobre PDF

### Iteracion D: Reemplazos y comparacion inteligente

1. Generar candidatos por similitud
2. Guardar sugerencias validadas
3. Incorporar recomendaciones en UI

Entregable:

- soporte real a reemplazos

## 11. Cambios Backend recomendados

### Nuevos servicios

- `internal/intelligence/embeddings_service.go`
- `internal/intelligence/vertex_embedding_service.go`
- `internal/intelligence/document_chunker.go`
- `internal/intelligence/vector_search_service.go`

### Nuevos handlers

- `POST /api/v1/intelligence/embeddings/reindex/models`
- `POST /api/v1/intelligence/embeddings/reindex/model/:id`
- `GET /api/v1/inventory/models/search/semantic`
- `GET /api/v1/inventory/models/:id/similar`

### Tablas a tocar

- `intelligence.model_configs`
- nuevas tablas de embeddings
- `inventory.models`
- `inventory.model_documents`

## 12. Cambios Frontend recomendados

### Catalogo de modelos

Agregar:

- buscador semantico
- chips de similitud
- boton `buscar similares`
- comparador inteligente

### Ficha tecnica

Agregar:

- `Preguntale a la ficha`
- `Modelos parecidos`
- `Reemplazos sugeridos`
- `Evidencia encontrada en datasheet`

## 13. Riesgos y mitigaciones

### Riesgo 1: costo y latencia

Mitigacion:

- indexacion asincrona
- cache de embeddings
- reindexacion incremental

### Riesgo 2: Preview

Mitigacion:

- encapsular proveedor
- no acoplar logica a un solo modelo
- fallback a filtros clasicos si falla

### Riesgo 3: ruido semantico

Mitigacion:

- mezclar vector search con filtros estructurados
- usar umbrales minimos de similitud
- validacion humana para reemplazos persistidos

### Riesgo 4: complejidad prematura

Mitigacion:

- no usar embeddings para el importador base
- primero catalogo estructurado
- luego semantic layer

## 14. Decision recomendada

Si recomiendo incluir Gemini Embedding en la Fase 2, pero con esta prioridad:

1. Primero:
   catalogo de modelos + ficha tecnica + comparador tradicional
2. Despues:
   semantic search con Gemini Embedding
3. Luego:
   recomendaciones y explicaciones generativas

Asi la IA potencia el producto sin convertirse en un bloqueo para el modulo de inventario.

## 15. Siguiente paso recomendado

Si aprobamos esta linea, el siguiente paso tecnico deberia ser:

1. agregar una migracion para `pgvector`
2. definir tablas de `embedding_documents` y `embedding_vectors`
3. crear soporte de provider `google` en `intelligence.model_configs`
4. implementar un primer endpoint:
   `GET /api/v1/inventory/models/search/semantic`

Ese primer corte ya permitiria probar valor real de Gemini Embedding sin meternos todavia en toda la automatizacion de datasheets y reemplazos.
