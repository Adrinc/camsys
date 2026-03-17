# Propuesta: Catalogo y Ficha Tecnica de Camaras

## 1. Contexto

En BackIA existe una pantalla publica de modelos en:

- `https://mvp.backia.iamet.mx/modelos`

El patron aparente es el tradicional:

- listado de modelos
- detalle por ruta separada

Ese enfoque funciona para navegar catalogos pequenos, pero para CCTV tiene una limitacion importante: consultar informacion tecnica de camaras suele ser una tarea de comparacion, validacion y decision, no solo de lectura secuencial.

En `symticketscctv` ya tenemos una base de datos y un modulo de inventario que permiten hacer algo mejor:

- catalogo global de modelos en `inventory.models`
- camaras instaladas por tenant en `inventory.cameras`
- relacion con marca, NVR, sitio y area
- especificaciones flexibles en JSONB

Por eso la recomendacion es no copiar la pantalla de BackIA tal cual, sino construir una experiencia de consulta de modelos mas orientada a operacion, comparacion y soporte tecnico.

## 2. Objetivo de Producto

Crear un modulo de consulta de modelos de camaras que permita:

1. Encontrar rapidamente un modelo por marca, nombre o caracteristica tecnica.
2. Entender la ficha tecnica sin tener que abrir multiples pantallas.
3. Comparar modelos candidatos lado a lado.
4. Ver el contexto operativo real del modelo dentro del tenant:
   instalaciones, sitios, tickets, reemplazos y compatibilidad.
5. Reutilizar la misma base para:
   importaciones, inventario, soporte tecnico y asistente IA.

## 3. Propuesta UX

### 3.1 Principio general

La ficha tecnica no debe ser una pagina aislada de solo lectura.

Debe ser un catalogo consultable con tres capacidades principales:

1. Buscar
2. Comparar
3. Contextualizar

### 3.2 Layout recomendado para web

Ruta sugerida:

- `/inventory/models`

Layout:

- Columna izquierda: buscador, filtros y lista de modelos
- Panel central: ficha tecnica del modelo seleccionado
- Panel lateral derecho opcional: comparacion o contexto operativo

```mermaid
flowchart LR
    A["Catalogo de Modelos"] --> B["Busqueda y Filtros"]
    A --> C["Lista de Modelos"]
    A --> D["Ficha Tecnica Activa"]
    D --> E["Resumen Ejecutivo"]
    D --> F["Especificaciones por Bloques"]
    D --> G["Instalaciones y Uso Real"]
    D --> H["Documentos y Evidencia"]
    A --> I["Comparar Modelos"]
```

### 3.3 Flujo de consulta recomendado

1. El usuario busca por texto libre:
   `axis m3067`, `4mp poe exterior`, `ptz autotracking`
2. El sistema muestra resultados con tarjetas resumidas.
3. Al seleccionar un modelo, la ficha se actualiza en el mismo contexto.
4. El usuario puede agregar modelos a una bandeja de comparacion.
5. Desde la ficha puede navegar a:
   inventario instalado, sitios, NVR asociados, tickets y posibles reemplazos.

### 3.4 Estructura de la ficha tecnica

#### A. Resumen ejecutivo

Bloque fijo, visible arriba:

- Marca
- Modelo
- Imagen
- Tipo de camara
- Megapixeles
- Resolucion maxima
- Tipo de lente
- Alcance IR
- PoE
- ONVIF
- Uso exterior/interior
- Estado de soporte
- Botones:
  `Comparar`, `Ver instalaciones`, `Abrir datasheet`, `Sugerir reemplazo`

#### B. Especificaciones por bloques

Separar la ficha en secciones claras:

1. `Video`
   resolucion, fps, codec, WDR, low-light, bitrate
2. `Optica`
   lente fija/varifocal, distancia focal, zoom, FoV
3. `Red y protocolos`
   ONVIF, RTSP, perfiles, IPv4/IPv6, seguridad
4. `Analiticas`
   motion, counting, intrusion, line crossing, LPR, face
5. `Energia`
   PoE, consumo, alimentacion
6. `Fisico y ambiente`
   IP rating, IK rating, temperatura, carcasa
7. `Compatibilidad`
   NVR/VMS compatibles, notas de integracion, limitaciones
8. `Operacion`
   firmware recomendado, observaciones de campo, incidencias comunes

#### C. Contexto operativo

Este bloque es el que BackIA normalmente no resuelve bien y aqui si conviene integrarlo:

- Cuantas camaras instaladas usan este modelo
- En que tenants/sitios/areas estan
- Con que NVRs se usa
- Tickets frecuentes asociados a este modelo
- Ultima revision o mantenimiento
- Modelos sustitutos compatibles

#### D. Comparador

Modo tabla para 2 a 4 modelos:

- filas por atributo tecnico
- diferencias resaltadas
- chips de ventaja:
  `mas IR`, `mejor resolucion`, `menor consumo`, `si tiene PoE`, `apto exterior`

### 3.5 Filtros recomendados

Filtros de alto valor para soporte e ingenieria:

- Marca
- Tipo de camara
- Megapixeles
- Interior / exterior
- IR
- PoE
- ONVIF
- Analiticas
- Lente fija / varifocal
- Estado activo / descontinuado
- Compatibilidad con VMS

### 3.6 Acciones inteligentes

Acciones que agregan mucho valor sin recargar la UI:

- `Comparar con...`
- `Ver donde esta instalada`
- `Buscar reemplazo equivalente`
- `Mostrar diferencias contra el modelo instalado`
- `Explicar en lenguaje simple`

## 4. Propuesta de Modelo de Datos

## 4.1 Base existente a reutilizar

Ya existe:

- `inventory.models`
- `inventory.brands`
- `inventory.cameras`

Actualmente `inventory.models` ya incluye:

- `brand_id`
- `equipment_type_id`
- `name`
- `part_number`
- `specifications JSONB`
- `datasheet_url`
- `image_url`
- `is_active`

Y `inventory.cameras` ya incluye:

- `model_id`
- `camera_model_name`
- `resolution`
- `megapixels`
- `ips`
- `bitrate_kbps`
- `specifications JSONB`

## 4.2 Recomendacion de normalizacion

No recomiendo guardar toda la ficha solo como JSON.

Recomiendo un modelo hibrido:

- columnas normalizadas para filtros, busqueda y comparacion
- JSONB para atributos variables por marca

### 4.3 Columnas recomendadas para `inventory.models`

Agregar a futuro campos orientados a consulta:

- `form_factor`
- `camera_category`
- `megapixels`
- `max_resolution`
- `max_fps`
- `lens_type`
- `lens_min_mm`
- `lens_max_mm`
- `ir_range_m`
- `is_outdoor`
- `ip_rating`
- `ik_rating`
- `is_poe`
- `supports_onvif`
- `supports_audio`
- `supports_sd_card`
- `compression_formats JSONB`
- `analytics_features JSONB`
- `support_status`
- `end_of_sale_date`
- `end_of_support_date`

`specifications JSONB` se conserva para datos de fabricante que no valga la pena normalizar.

### 4.4 Tablas nuevas recomendadas

#### `inventory.model_documents`

Para adjuntar:

- datasheet PDF
- manual
- guia de instalacion
- firmware notes
- imagenes

Campos sugeridos:

- `id`
- `model_id`
- `document_type`
- `storage_file_id`
- `title`
- `sort_order`
- `created_at`

#### `inventory.model_aliases`

Para busqueda flexible:

- alias comerciales
- nombres OEM
- nombre tecnico alterno
- SKU parcial

Campos sugeridos:

- `id`
- `model_id`
- `alias`
- `alias_type`

#### `inventory.model_replacements`

Para equivalencias y reemplazos:

- `source_model_id`
- `replacement_model_id`
- `compatibility_score`
- `reason`
- `requires_adapter`
- `notes`

## 5. Propuesta de API

### 5.1 Endpoints nuevos

- `GET /api/v1/inventory/models`
- `GET /api/v1/inventory/models/:id`
- `GET /api/v1/inventory/models/:id/installations`
- `GET /api/v1/inventory/models/:id/documents`
- `GET /api/v1/inventory/models/compare?ids=id1,id2,id3`
- `GET /api/v1/inventory/models/facets`
- `POST /api/v1/inventory/models`
- `PUT /api/v1/inventory/models/:id`
- `POST /api/v1/inventory/models/:id/documents`
- `POST /api/v1/inventory/models/:id/replacements`

### 5.2 Capacidades de consulta

El endpoint de listado debe soportar:

- `search`
- `brand_id`
- `camera_type`
- `min_megapixels`
- `max_megapixels`
- `is_poe`
- `supports_onvif`
- `is_outdoor`
- `support_status`
- `sort`

### 5.3 Respuesta de detalle recomendada

La respuesta de un modelo debe incluir:

- datos base del modelo
- marca
- imagen
- resumen tecnico calculado
- bloques de especificaciones
- documentos
- instalaciones agregadas
- tickets relacionados agregados
- reemplazos recomendados

## 6. Propuesta Frontend Web

## 6.1 Pantallas

### A. Catalogo de modelos

Ruta:

- `/inventory/models`

Componentes:

- buscador superior
- filtros laterales
- lista o grid de modelos
- panel de ficha tecnica
- bandeja de comparacion

### B. Modal o drawer de comparacion

No recomiendo abrir otra pagina completa para comparar.

Mejor:

- drawer derecho o modal ancho
- persistente mientras el usuario navega entre modelos

### C. Vinculo desde inventario instalado

Desde la lista de camaras instaladas, si una camara tiene `model_id`, el usuario debe poder abrir la ficha tecnica del modelo sin salir del flujo de inventario.

## 6.2 Patron de interfaz

Para escritorio:

- master-detail persistente

Para tablet:

- lista arriba, ficha abajo

Para movil:

- listado y detalle por navegacion tradicional

## 7. Integracion con IA

Este modulo encaja muy bien con la capa IA que ya existe:

- `intelligence.model_configs`
- `intelligence.analyses`
- Claude para analisis de importacion

Casos utiles:

1. Interpretar fichas tecnicas PDF para poblar `inventory.models`
2. Proponer mapeo de especificaciones a campos normalizados
3. Responder preguntas tipo:
   `que modelo reemplaza esta camara`
4. Generar resumen tecnico en lenguaje simple para soporte o ventas

Extension recomendada para Fase 2:

- `documentation/PROPUESTA_FASE2_GEMINI_EMBEDDINGS_CAMARAS.md`

## 8. Plan de Implementacion

### Iteracion 1: backend base y modelo de datos

1. Exponer CRUD read-first para `inventory.models`
2. Agregar endpoints de listado, detalle y comparacion
3. Definir DTO de ficha tecnica agregada
4. Mantener `specifications JSONB` como fallback

Entregable:

- API navegable para catalogo de modelos

### Iteracion 2: pantalla web de catalogo

1. Crear ruta `/inventory/models`
2. Construir layout master-detail
3. Implementar filtros y busqueda
4. Implementar resumen ejecutivo y bloques de ficha

Entregable:

- consulta rapida de modelos sin cambiar de pantalla

### Iteracion 3: comparador y contexto operativo

1. Comparar 2-4 modelos
2. Mostrar instalaciones reales por tenant/sitio
3. Mostrar tickets/incidencias agregadas
4. Mostrar reemplazos sugeridos

Entregable:

- herramienta util para soporte y decision tecnica

### Iteracion 4: documentos y enriquecimiento IA

1. Adjuntar datasheets y manuales desde MinIO
2. Extraer specs desde PDF o Excel usando asistente IA
3. Sugerir normalizacion de atributos
4. Generar reemplazos o equivalencias

Entregable:

- ficha tecnica viva y mantenible

## 9. Criterios de Aceptacion

- Un usuario puede encontrar un modelo en menos de 3 interacciones.
- Un usuario puede comparar al menos 2 modelos sin navegar fuera del catalogo.
- Una ficha tecnica muestra resumen tecnico y detalle por bloques.
- El sistema muestra contexto operativo real del modelo cuando existan instalaciones.
- El catalogo soporta filtros tecnicos reales, no solo nombre y marca.
- El modelo de datos permite crecer sin depender de un JSON opaco para todo.

## 10. Recomendacion Final

La mejor decision para `symticketscctv` no es clonar la pantalla de BackIA.

La mejor decision es construir un modulo de `catalogo tecnico de modelos` con:

- consulta rapida
- comparacion
- contexto operativo
- documentos
- apoyo de IA

BackIA puede servir como referencia minima de negocio, pero `symticketscctv` ya tiene mejor base tecnica para resolverlo de una forma mucho mas util para operaciones, soporte y crecimiento del inventario.

## 11. Impacto en el Repo Actual

### Backend

Archivos que probablemente se extenderan:

- `cctv_server/internal/database/queries/inventory.sql`
- `cctv_server/internal/database/queries/inventory_cameras.sql`
- `cctv_server/internal/handlers/inventory_handler.go`
- `cctv_server/internal/handlers/dtos.go`
- migraciones nuevas sobre `inventory.models`

### Frontend web

Archivos y carpetas sugeridos:

- `webcctv_frontend/lib/features/inventory/presentation/pages/inventory_models_page.dart`
- `webcctv_frontend/lib/features/inventory/presentation/widgets/model_catalog_panel.dart`
- `webcctv_frontend/lib/features/inventory/presentation/widgets/model_technical_sheet.dart`
- `webcctv_frontend/lib/features/inventory/presentation/widgets/model_compare_drawer.dart`
- `webcctv_frontend/lib/features/inventory/data/datasources/inventory_remote_datasource.dart`
- `webcctv_frontend/lib/features/inventory/presentation/providers/inventory_provider.dart`
- `webcctv_frontend/lib/core/router/app_router.dart`

## 12. Siguiente Paso Recomendado

Implementar primero la Iteracion 1 y 2:

1. API de `inventory.models`
2. Ruta web `/inventory/models`
3. Layout master-detail
4. Ficha tecnica resumida + detalle

Ese primer corte ya nos daria una solucion claramente mejor que la vista actual de BackIA, incluso antes de agregar comparacion avanzada o IA.
