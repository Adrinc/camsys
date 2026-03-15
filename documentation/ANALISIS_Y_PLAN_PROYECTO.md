# Análisis y Plan de Implementación - Sistema de Gestión de Pólizas CCTV

## 1. ANÁLISIS DEL PROYECTO

### 1.1 Descripción General

Sistema integral para la gestión de pólizas de servicios de soporte y mantenimiento para empresas que tienen sistemas de cámaras de seguridad (CCTV) en sus instalaciones.

### 1.2 Módulos Identificados

#### 1.2.1 Módulo de Contratación de Pólizas

**Funcionalidades principales:**

- Registro de nuevas pólizas de mantenimiento
- Gestión de planes y coberturas disponibles
- Asociación de equipos a pólizas
- Configuración de términos y condiciones
- Gestión de renovaciones y vencimientos
- Historial de contrataciones

**Entidades clave:**

- Pólizas
- Planes de cobertura
- Equipos asociados
- Clientes/Empresas
- Términos y condiciones

#### 1.2.2 Módulo de Autenticación y Autorización

**Funcionalidades principales:**

- Sistema de login/logout
- Gestión de usuarios (administradores, técnicos, clientes)
- Control de acceso basado en roles (RBAC)
- Recuperación de contraseñas
- Autenticación de dos factores (2FA) - recomendado
- Gestión de sesiones
- Tokens JWT para API móvil

**Roles identificados:**

- **Super Administrador**: Acceso total al sistema
- **Administrador**: Gestión de usuarios y configuración
- **Técnico**: Gestión de tickets y atención a fallas
- **Cliente**: Consulta de inventario y creación de tickets
- **Facturación**: Gestión de facturas y cobranza

#### 1.2.3 Módulo de Gestión de Tickets

**Funcionalidades principales:**

- Creación de tickets (preventivos y no planeados)
- Asignación de tickets a técnicos
- Seguimiento de estado (Abierto, En Proceso, Resuelto, Cerrado)
- Priorización de tickets
- Comentarios y actualizaciones
- Adjuntar evidencia (fotos, documentos)
- Notificaciones de cambios de estado
- Historial completo de tickets

**Tipos de tickets:**

- **Preventivos**: Mantenimientos programados
- **No Planeados**: Fallas y emergencias

#### 1.2.4 Módulo de Facturación

**Funcionalidades principales:**

- Generación de facturas automáticas y manuales
- Configuración de precios y tarifas
- Facturación por servicios realizados
- Facturación periódica de pólizas
- Gestión de conceptos facturables
- Emisión de CFDI (si aplica en México)
- Historial de facturación
- Reportes de facturación

#### 1.2.5 Módulo de Cobranza

**Funcionalidades principales:**

- Seguimiento de pagos
- Registro de pagos recibidos
- Gestión de adeudos
- Estados de cuenta
- Recordatorios de pago
- Conciliación bancaria
- Reportes de cobranza
- Alertas de vencimiento

#### 1.2.6 Módulo de Atención a Fallas

**Funcionalidades principales:**

- Registro de fallas preventivas y no planeadas
- Asignación de técnicos
- Seguimiento de resolución
- Registro de soluciones aplicadas
- Tiempo de respuesta y resolución
- Calificación de servicio
- Reportes de fallas

#### 1.2.7 Módulo de Inventario (Aplicación Móvil)

**Funcionalidades principales:**

- Consulta de equipos asociados a la empresa
- Detalles de cada equipo (marca, modelo, serie, ubicación)
- Estado de equipos
- Historial de mantenimientos por equipo
- Filtros y búsqueda
- Vista de mapa de ubicaciones (opcional)

### 1.3 Objetivos Tecnológicos

#### 1.3.1 Backend Web (Panel de Administración)

- Configuración de usuarios del sistema
- Configuración general de todos los módulos
- Gestión administrativa completa
- Reportes y dashboards

#### 1.3.2 Aplicación Móvil

- Consulta de inventario de equipos
- Creación de tickets desde la app
- Notificaciones push
- Sincronización offline (opcional)

---

## 2. ARQUITECTURA TECNOLÓGICA

### 2.1 Arquitectura General

**Arquitectura: Monolito Modular con separación clara de módulos**

**Decisión:** Basado en la arquitectura probada de SystemCattle, utilizaremos un monolito modular que permite:

- Reutilización de módulos existentes
- Separación clara de responsabilidades
- Fácil mantenimiento
- Posibilidad de migración a microservicios posteriormente si es necesario

### 2.2 Stack Tecnológico (Basado en SystemCattle)

#### 2.2.1 Backend API (Middleware)

**Stack Definido:**

- **Lenguaje**: Go (Golang)
- **Framework HTTP**: Gin
- **Base de Datos**: PostgreSQL
- **Acceso a Datos**: SQL directo con `database/sql` y `sqlx`
- **Autenticación**: JWT (JSON Web Tokens)
- **Documentación API**: Swagger/OpenAPI
- **Storage Multimedia**: PocketBase (o MinIO/S3)

**Ventajas:**

- Alto rendimiento y eficiencia
- Compilación a binario único
- Excelente para APIs REST
- Type safety fuerte
- Reutilización de código probado de SystemCattle

**Estructura Backend:**

```
cattle_servermicro/
├── cmd/
│   └── main.go              # Punto de entrada
├── internal/
│   ├── config/             # Configuración
│   ├── database/           # Conexión a BD
│   ├── handlers/           # Controladores HTTP
│   ├── services/           # Lógica de negocio
│   ├── repositories/       # Acceso a datos
│   ├── models/             # Modelos de datos
│   ├── middleware/         # Middleware (auth, CORS, logging)
│   └── router/             # Configuración de rutas
├── migrations/             # Migraciones SQL
└── docs/                   # Documentación Swagger
```

#### 2.2.2 Frontend Web (Panel de Administración)

**Stack Definido:**

- **Framework**: Flutter Web
- **Lenguaje**: Dart
- **State Management**: Flutter Bloc + Provider
- **Routing**: Go Router
- **HTTP Client**: Dio
- **Local Storage**: SharedPreferences + Flutter Secure Storage
- **Charts**: FL Chart
- **UI Components**: Material Design (Flutter)

**Ventajas:**

- Un solo código para web y móvil
- Excelente rendimiento
- UI consistente
- Reutilización de componentes con app móvil
- Código probado de SystemCattle

**Estructura Frontend:**

```
webcattle_backend/
├── lib/
│   ├── core/               # Componentes base
│   │   ├── auth/           # Autenticación
│   │   ├── theme/          # Temas
│   │   ├── network/        # Cliente HTTP
│   │   └── guards/         # Guards de rutas
│   ├── features/           # Módulos de funcionalidad
│   │   ├── auth/
│   │   ├── configuration/
│   │   ├── policies/       # Nuevo módulo
│   │   ├── tickets/        # Nuevo módulo
│   │   └── ...
│   └── routes/             # Configuración de rutas
└── pubspec.yaml
```

#### 2.2.3 Aplicación Móvil

**Stack Definido:**

- **Framework**: Flutter Mobile
- **Lenguaje**: Dart
- **State Management**: Flutter Bloc
- **HTTP Client**: Dio
- **Local Storage**: SharedPreferences + Flutter Secure Storage
- **Image Picker**: image_picker
- **Charts**: FL Chart

**Ventajas:**

- Comparte código con Flutter Web
- Un solo código para iOS y Android
- Excelente rendimiento nativo
- UI consistente
- Reutilización de servicios y modelos

**Estructura Mobile:**

```
appcattlemobile/
├── lib/
│   ├── core/               # Componentes base (compartidos)
│   ├── features/           # Módulos de funcionalidad
│   │   ├── auth/
│   │   ├── inventory/      # Nuevo módulo
│   │   ├── tickets/       # Nuevo módulo
│   │   └── profile/
│   └── routes/
├── android/
├── ios/
└── pubspec.yaml
```

### 2.3 Base de Datos

**Base de Datos: PostgreSQL**

**Justificación:**

- Ya está en uso en SystemCattle
- Robusto y confiable
- Excelente para datos relacionales complejos
- Soporte para JSON (para datos flexibles)
- ACID compliance
- Escalable
- Open source
- Migraciones y estructura ya probadas

**Estructura de Schemas (Reutilizada de SystemCattle):**

- **`auth`**: Usuarios, sesiones, menú, configuraciones
- **`permissions`**: Roles, permisos, asignaciones
- **`storage`**: Proveedores y configuraciones de storage
- **`cctv`**: Esquema nuevo para dominio específico (pólizas, tickets, etc.)

### 2.4 Infraestructura y DevOps

**Recomendación:**

- **Hosting Backend**: AWS, Google Cloud, o Azure
- **Base de Datos**: PostgreSQL en RDS/Cloud SQL
- **Storage**: S3/Cloud Storage para archivos
- **CI/CD**: GitHub Actions, GitLab CI, o Jenkins
- **Containerización**: Docker
- **Orquestación**: Docker Compose (desarrollo) o Kubernetes (producción)
- **Monitoreo**: Sentry, LogRocket, o Datadog
- **Backups**: Automáticos diarios

---

## 3. ARQUITECTURA DE BASE DE DATOS

### 3.1 Modelo de Datos Principal

```sql
-- Usuarios y Autenticación
users
  - id (PK)
  - email (unique)
  - password_hash
  - role (enum: super_admin, admin, tecnico, cliente, facturacion)
  - company_id (FK, nullable)
  - is_active
  - created_at
  - updated_at

companies
  - id (PK)
  - name
  - rfc
  - address
  - phone
  - email
  - created_at
  - updated_at

-- Pólizas
policies
  - id (PK)
  - company_id (FK)
  - policy_number (unique)
  - plan_id (FK)
  - start_date
  - end_date
  - status (enum: active, expired, cancelled)
  - annual_cost
  - created_at
  - updated_at

policy_plans
  - id (PK)
  - name
  - description
  - coverage_details (JSON)
  - price
  - is_active
  - created_at
  - updated_at

-- Inventario
equipment
  - id (PK)
  - company_id (FK)
  - policy_id (FK, nullable)
  - serial_number
  - brand
  - model
  - type (enum: camera, dvr, nvr, etc)
  - location
  - installation_date
  - status (enum: active, inactive, maintenance)
  - created_at
  - updated_at

-- Tickets
tickets
  - id (PK)
  - ticket_number (unique)
  - company_id (FK)
  - equipment_id (FK, nullable)
  - created_by (FK - user_id)
  - assigned_to (FK - user_id, nullable)
  - type (enum: preventive, unplanned)
  - priority (enum: low, medium, high, urgent)
  - status (enum: open, in_progress, resolved, closed)
  - title
  - description
  - resolution_notes (nullable)
  - created_at
  - updated_at
  - resolved_at (nullable)

ticket_comments
  - id (PK)
  - ticket_id (FK)
  - user_id (FK)
  - comment
  - attachments (JSON)
  - created_at

ticket_attachments
  - id (PK)
  - ticket_id (FK)
  - file_url
  - file_name
  - file_type
  - created_at

-- Facturación
invoices
  - id (PK)
  - invoice_number (unique)
  - company_id (FK)
  - policy_id (FK, nullable)
  - issue_date
  - due_date
  - subtotal
  - tax
  - total
  - status (enum: draft, issued, paid, cancelled)
  - payment_date (nullable)
  - created_at
  - updated_at

invoice_items
  - id (PK)
  - invoice_id (FK)
  - description
  - quantity
  - unit_price
  - total
  - created_at

-- Cobranza
payments
  - id (PK)
  - invoice_id (FK)
  - payment_method (enum: cash, transfer, card, check)
  - amount
  - payment_date
  - reference_number
  - notes
  - created_at

-- Fallas y Mantenimientos
maintenance_records
  - id (PK)
  - ticket_id (FK)
  - equipment_id (FK)
  - technician_id (FK)
  - maintenance_type (enum: preventive, corrective)
  - performed_at
  - duration_minutes
  - description
  - solution_applied
  - parts_used (JSON)
  - created_at

-- Configuración
system_settings
  - id (PK)
  - key (unique)
  - value (JSON)
  - description
  - updated_at
```

### 3.2 Índices Recomendados

- `users.email` (unique index)
- `companies.rfc` (unique index)
- `policies.policy_number` (unique index)
- `tickets.ticket_number` (unique index)
- `tickets.company_id` + `tickets.status`
- `equipment.company_id` + `equipment.status`
- `invoices.invoice_number` (unique index)
- `invoices.company_id` + `invoices.status`

---

## 4. ARQUITECTURA DE APIs

### 4.1 Estructura de Endpoints

#### 4.1.1 Autenticación

```
POST   /api/auth/login
POST   /api/auth/logout
POST   /api/auth/refresh-token
POST   /api/auth/forgot-password
POST   /api/auth/reset-password
```

#### 4.1.2 Usuarios

```
GET    /api/users
GET    /api/users/:id
POST   /api/users
PUT    /api/users/:id
DELETE /api/users/:id
GET    /api/users/me
PUT    /api/users/me
```

#### 4.1.3 Empresas

```
GET    /api/companies
GET    /api/companies/:id
POST   /api/companies
PUT    /api/companies/:id
DELETE /api/companies/:id
```

#### 4.1.4 Pólizas

```
GET    /api/policies
GET    /api/policies/:id
POST   /api/policies
PUT    /api/policies/:id
DELETE /api/policies/:id
GET    /api/policies/company/:companyId
GET    /api/policies/expiring
```

#### 4.1.5 Inventario (Equipos)

```
GET    /api/equipment
GET    /api/equipment/:id
POST   /api/equipment
PUT    /api/equipment/:id
DELETE /api/equipment/:id
GET    /api/equipment/company/:companyId
GET    /api/equipment/policy/:policyId
```

#### 4.1.6 Tickets

```
GET    /api/tickets
GET    /api/tickets/:id
POST   /api/tickets
PUT    /api/tickets/:id
PATCH  /api/tickets/:id/status
PATCH  /api/tickets/:id/assign
GET    /api/tickets/company/:companyId
GET    /api/tickets/assigned/:userId
POST   /api/tickets/:id/comments
GET    /api/tickets/:id/comments
POST   /api/tickets/:id/attachments
```

#### 4.1.7 Facturación

```
GET    /api/invoices
GET    /api/invoices/:id
POST   /api/invoices
PUT    /api/invoices/:id
POST   /api/invoices/:id/generate-pdf
GET    /api/invoices/company/:companyId
GET    /api/invoices/pending
```

#### 4.1.8 Cobranza

```
GET    /api/payments
GET    /api/payments/:id
POST   /api/payments
GET    /api/payments/invoice/:invoiceId
GET    /api/payments/company/:companyId
GET    /api/payments/outstanding
```

#### 4.1.9 Mantenimientos

```
GET    /api/maintenance
GET    /api/maintenance/:id
POST   /api/maintenance
PUT    /api/maintenance/:id
GET    /api/maintenance/equipment/:equipmentId
GET    /api/maintenance/technician/:technicianId
```

### 4.2 Autenticación API Móvil

- **JWT Tokens**: Access token (15 min) + Refresh token (7 días)
- **Headers**: `Authorization: Bearer <token>`
- **Refresh**: Endpoint dedicado para renovar tokens

---

## 5. PLAN DE IMPLEMENTACIÓN POR FASES

### Fase 1: Fundación (4-6 semanas)

**Objetivo**: Establecer la base del sistema

**Tareas:**

1. Configurar proyecto backend
2. Configurar base de datos PostgreSQL
3. Implementar módulo de autenticación básico
4. Crear modelos de base de datos principales
5. Implementar CRUD básico de usuarios y empresas
6. Configurar CI/CD básico
7. Deploy inicial en ambiente de desarrollo

**Entregables:**

- Backend funcionando con autenticación
- Base de datos con esquema inicial
- API documentada (Swagger)
- Ambiente de desarrollo configurado

### Fase 2: Módulos Core (6-8 semanas)

**Objetivo**: Implementar funcionalidades principales

**Tareas:**

1. Módulo de Pólizas (CRUD completo)
2. Módulo de Inventario/Equipos
3. Módulo de Tickets (creación, asignación, seguimiento)
4. Panel de administración básico (React)
5. Sistema de notificaciones básico
6. Reportes básicos

**Entregables:**

- Sistema funcional para gestión de pólizas
- Sistema de tickets operativo
- Panel admin básico

### Fase 3: Facturación y Cobranza (4-6 semanas)

**Objetivo**: Implementar módulos financieros

**Tareas:**

1. Módulo de Facturación
2. Generación de PDFs de facturas
3. Módulo de Cobranza
4. Integración con sistema de pagos (opcional)
5. Reportes financieros
6. Estados de cuenta

**Entregables:**

- Sistema de facturación completo
- Sistema de cobranza operativo
- Reportes financieros

### Fase 4: Aplicación Móvil (6-8 semanas)

**Objetivo**: Desarrollar app móvil para clientes

**Tareas:**

1. Configurar proyecto React Native
2. Implementar autenticación en app
3. Pantalla de inventario de equipos
4. Pantalla de creación de tickets
5. Pantalla de seguimiento de tickets
6. Notificaciones push
7. Testing en dispositivos reales
8. Publicación en stores (opcional para MVP)

**Entregables:**

- App móvil funcional (iOS y Android)
- Publicación en stores (si aplica)

### Fase 5: Mejoras y Optimización (4-6 semanas)

**Objetivo**: Pulir el sistema y agregar funcionalidades avanzadas

**Tareas:**

1. Dashboard con métricas
2. Reportes avanzados
3. Optimización de performance
4. Mejoras de UX/UI
5. Testing completo
6. Documentación de usuario
7. Capacitación

**Entregables:**

- Sistema completo y optimizado
- Documentación
- Usuarios capacitados

---

## 6. STACK TECNOLÓGICO DEFINIDO

### Stack Final (Basado en SystemCattle)

**Backend API:**

- **Go (Golang) + Gin Framework**
- **PostgreSQL**
- **SQL directo (database/sql + sqlx)**
- **JWT para autenticación**
- **Swagger/OpenAPI para documentación**
- **PocketBase para multimedia (opcional: MinIO/S3)**

**Frontend Web (Panel Admin):**

- **Flutter Web**
- **Flutter Bloc + Provider para estado**
- **Go Router para navegación**
- **Dio para HTTP**
- **SharedPreferences + Flutter Secure Storage**
- **FL Chart para gráficos**

**App Móvil:**

- **Flutter Mobile**
- **Flutter Bloc para estado**
- **Dio para HTTP**
- **SharedPreferences + Flutter Secure Storage**
- **Image Picker para fotos**

**DevOps:**

- **Docker + Docker Compose** (recomendado)
- **GitHub Actions para CI/CD** (recomendado)
- **AWS, Google Cloud o Azure** para hosting
- **Sentry para error tracking** (opcional)

### Módulos Reutilizables de SystemCattle

**100% Reutilizables:**

- ✅ Módulo de Autenticación (Backend + Frontend)
- ✅ Módulo de Roles y Permisos (RBAC completo)
- ✅ Módulo de Configuración del Sistema
- ✅ Módulo de Menú Dinámico
- ✅ Sistema de Temas (Frontend)
- ✅ Módulo de Multimedia/Storage
- ✅ Core Components (Frontend)

**Ver documento:** `ANALISIS_SYSTEMCATTLE_REUTILIZACION.md` para detalles completos

---

## 7. CONSIDERACIONES IMPORTANTES

### 7.1 Seguridad

- Encriptación de contraseñas (bcrypt)
- HTTPS obligatorio
- Validación de inputs
- Rate limiting
- CORS configurado correctamente
- Sanitización de datos
- Auditoría de acciones críticas

### 7.2 Escalabilidad

- Diseño de base de datos optimizado
- Caché (Redis) para consultas frecuentes
- Paginación en todas las listas
- Índices en base de datos
- CDN para archivos estáticos

### 7.3 Mantenibilidad

- Código bien documentado
- Tests unitarios y de integración
- Code reviews
- Estándares de código (ESLint, Prettier)
- Arquitectura modular

### 7.4 Experiencia de Usuario

- Diseño responsive
- Carga rápida
- Feedback visual claro
- Manejo de errores amigable
- Accesibilidad (WCAG)

---

## 8. PRÓXIMOS PASOS INMEDIATOS

1. **Revisar y aprobar stack tecnológico**
2. **Configurar repositorio Git**
3. **Crear estructura inicial del proyecto**
4. **Configurar base de datos de desarrollo**
5. **Iniciar Fase 1 del plan de implementación**

---

## 9. MÉTRICAS DE ÉXITO

- Tiempo de respuesta de API < 200ms (p95)
- Disponibilidad del sistema > 99.5%
- Tiempo de carga de app móvil < 3 segundos
- Satisfacción de usuarios > 4/5
- Reducción de tiempo de gestión de tickets en 50%

---

## 10. RIESGOS Y MITIGACIONES

| Riesgo | Probabilidad | Impacto | Mitigación |
|--------|--------------|---------|------------|
| Cambios de requisitos | Alta | Medio | Desarrollo iterativo, comunicación constante |
| Problemas de integración | Media | Alto | Testing continuo, ambientes de staging |
| Escalabilidad | Baja | Alto | Diseño escalable desde inicio, monitoreo |
| Seguridad | Media | Alto | Auditorías de seguridad, best practices |

---

*Documento creado: Enero 2026*
*Versión: 1.0*
