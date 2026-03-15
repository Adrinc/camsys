# Análisis: Implementación de Configuración de Modelos IA

## 📊 Estado Actual

### Implementación del Llamado a n8n

**Ubicación**: `webcattle_backend/lib/features/cattle/data/services/ai_weight_estimation_service.dart`

**Características actuales**:
- ✅ El llamado se realiza **desde Flutter Web directamente** (no desde Go)
- ❌ La URL del webhook está **hardcodeada** como constante
- ❌ El prompt está **hardcodeado** en el código
- ❌ No hay forma de configurar parámetros sin recompilar

**Código actual**:
```dart
static const String _n8nWebhookUrl = 
    'https://u-n8n.virtalus.cbluna-dev.com/webhook/analyze_cattle_weight';
```

### Estructura de Base de Datos

**Tabla existente**: `public.ai_models`

**Campos actuales**:
- `id` (SERIAL PRIMARY KEY)
- `name` (VARCHAR(100))
- `version` (VARCHAR(50))
- `model_type` (VARCHAR(30)) - CHECK constraint con valores permitidos
- `description` (TEXT)
- `accuracy_score` (NUMERIC(5,4))
- `training_date` (DATE)
- `is_active` (BOOLEAN)
- `model_path` (VARCHAR(500))
- `parameters` (JSON) - **Ya existe, puede usarse para configuración**
- `weight_range_min` (NUMERIC(8,2))
- `weight_range_max` (NUMERIC(8,2))
- `breed_compatibility` (JSON)
- `created_at` (TIMESTAMP)

## 🎯 Recomendación

### Arquitectura Propuesta

1. **Mantener el llamado desde Flutter** ✅
   - **Ventajas**:
     - Más directo y eficiente (no requiere pasar por Go)
     - Menor latencia
     - Menos carga en el servidor Go
   - **Desventajas**:
     - Requiere que Flutter tenga acceso directo a internet
     - No hay proxy/seguridad adicional del servidor

2. **Almacenar configuración en Base de Datos** ✅
   - Usar la tabla `public.ai_models` existente
   - Agregar campos específicos para webhook:
     - `webhook_url` (VARCHAR(500))
     - `prompt_template` (TEXT)
   - O usar el campo `parameters` (JSON) existente para almacenar:
     ```json
     {
       "webhook_url": "https://...",
       "prompt_template": "...",
       "request_format": {
         "Image": "base64",
         "prompt": "..."
       }
     }
     ```

3. **Crear pantalla de mantenimiento "IA-Modelos"** ✅
   - Similar a otras pantallas de configuración
   - CRUD completo de modelos IA
   - Configuración de webhook y prompt por modelo
   - Activar/desactivar modelos

## 📋 Plan de Implementación

### Fase 1: Base de Datos
1. Crear migración SQL para agregar campos a `ai_models`:
   - `webhook_url` VARCHAR(500)
   - `prompt_template` TEXT
   - `request_parameters` JSON (opcional, para parámetros adicionales)

### Fase 2: Backend Go
1. Crear modelo Go para `AIModel`
2. Crear repositorio para `ai_models`
3. Crear servicio para gestión de modelos IA
4. Crear handler con endpoints CRUD:
   - `GET /api/v1/ai-models` - Listar modelos
   - `GET /api/v1/ai-models/:id` - Obtener modelo
   - `GET /api/v1/ai-models/active/:type` - Obtener modelo activo por tipo
   - `POST /api/v1/ai-models` - Crear modelo
   - `PUT /api/v1/ai-models/:id` - Actualizar modelo
   - `DELETE /api/v1/ai-models/:id` - Eliminar modelo

### Fase 3: Frontend Flutter
1. Crear modelo Flutter para `AIModel`
2. Crear servicio Flutter para gestión de modelos IA
3. Crear pantalla de mantenimiento "IA-Modelos"
4. Agregar tab "IA-Modelos" a la página de configuración
5. Crear formulario para crear/editar modelos
6. Modificar `AIWeightEstimationService` para:
   - Obtener configuración desde la BD
   - Usar webhook_url y prompt_template configurados
   - Cachear configuración para mejor rendimiento

### Fase 4: Menú
1. Crear módulo de menú "IA-Modelos" en `auth.menu_modules`
2. Agregar a la pantalla de configuración

## 🔧 Estructura de Archivos

### Backend Go
```
cattle_servermicro/
├── internal/
│   ├── models/
│   │   └── ai_model.go (nuevo)
│   ├── repositories/
│   │   └── ai_model_repository.go (nuevo)
│   ├── services/
│   │   └── ai_model_service.go (nuevo)
│   └── handlers/
│       └── ai_model_handler.go (nuevo)
```

### Frontend Flutter
```
webcattle_backend/lib/features/
├── configuration/
│   ├── data/
│   │   ├── models/
│   │   │   └── ai_model_model.dart (nuevo)
│   │   └── services/
│   │       └── ai_model_service.dart (nuevo)
│   └── presentation/
│       └── widgets/
│           └── ai_models_tab.dart (nuevo)
└── cattle/
    └── data/
        └── services/
            └── ai_weight_estimation_service.dart (modificar)
```

## 📝 Consideraciones

1. **Cache**: Implementar cache en Flutter para evitar consultas repetidas a la BD
2. **Validación**: Validar URL del webhook y formato del prompt
3. **Seguridad**: Considerar autenticación en el webhook si es necesario
4. **Múltiples Modelos**: Permitir tener varios modelos activos por tipo
5. **Historial**: Mantener historial de cambios en configuración (opcional)

## ✅ Ventajas de esta Solución

1. **Flexibilidad**: Cambiar URL y prompt sin recompilar
2. **Mantenibilidad**: Configuración centralizada en BD
3. **Escalabilidad**: Fácil agregar nuevos modelos IA
4. **Rendimiento**: Llamado directo desde Flutter (sin proxy)
5. **Consistencia**: Sigue el patrón de otras pantallas de configuración

