# ANÁLISIS Y PROPUESTA TÉCNICA - SYMTICKETS CCTV 2026

## 1. RESUMEN EJECUTIVO

### 1.1 Descripción del Proyecto
Sistema integral de gestión de pólizas de soporte y mantenimiento para sistemas CCTV, orientado a empresas con infraestructura de videovigilancia. El sistema permitirá:

- **Contratación de pólizas** de servicios de mantenimiento
- **Gestión de tickets** para atención de fallas preventivas y correctivas
- **Control de inventario** de equipos por cliente/sitio
- **Facturación y cobranza** automatizada
- **Cumplimiento OEA** (Operador Económico Autorizado) para auditorías

### 1.2 Alcance Inicial
- ~40 clientes con póliza activa
- 7 niveles de cobertura (1-350 cámaras)
- Precios desde $750 USD hasta $3,000 USD mensuales

### 1.3 Stack Tecnológico (Basado en SystemCattle)
Este proyecto reutilizará la arquitectura probada del proyecto **SystemCattle**, que incluye:
- **Backend:** Go (Gin Framework) + PostgreSQL
- **Frontend Web:** Flutter Web
- **App Móvil:** Flutter (iOS/Android)
- **Arquitectura:** Clean Architecture + BLoC Pattern

---

## 2. ANÁLISIS DE MÓDULOS REQUERIDOS

### 2.1 MÓDULO DE AUTENTICACIÓN Y USUARIOS

#### Roles del Cliente
| Rol | Permisos |
|-----|----------|
| **Solicitante** | Crear tickets, ver sus tickets |
| **Supervisor** | Ver todos los tickets del sitio, reportes |
| **Administrador Cliente** | Gestión de usuarios + inventario (lectura/escritura limitada) |

#### Roles Internos (Proveedor)
| Rol | Permisos |
|-----|----------|
| **Mesa de Ayuda** | Clasificar, priorizar, asignar tickets |
| **Ingeniero/Técnico** | Atender tickets, llenar bitácoras |
| **Gerente Operaciones** | Ver SLA, KPIs, auditoría |
| **Administrador Sistema** | Catálogos, clientes, coberturas |

#### Funcionalidades
- Autenticación JWT con refresh tokens
- Multi-tenancy (marca blanca por cliente)
- Gestión de permisos granulares
- Auditoría de accesos

---

### 2.2 MÓDULO DE CONTRATACIÓN DE PÓLIZAS

#### Coberturas Estandarizadas
| Cobertura | Alcance | Precio Mensual (USD) |
|-----------|---------|---------------------|
| Cobertura 1 | 1-49 cámaras | $750 |
| Cobertura 2 | 50-100 cámaras | $1,000 |
| Cobertura 3 | 101-150 cámaras | $1,250 |
| Cobertura 4 | 151-200 cámaras | $1,500 |
| Cobertura 5 | 201-250 cámaras | $2,000 |
| Cobertura 6 | 251-300 cámaras | $2,500 |
| Cobertura 7 | 301-350 cámaras | $3,000 |

#### Funcionalidades
- Catálogo de coberturas configurables
- Generación de contratos digitales
- Firma electrónica de contratos
- Vigencia mínima 12 meses con renovación automática
- Historial de contratos por cliente

---

### 2.3 MÓDULO DE MESA DE AYUDA (TICKETS)

#### Canales de Entrada
- **Portal web** (cliente)
- **App móvil** (cliente)
- **Correo electrónico** (email → ticket automático)
- **WhatsApp** (mensaje → ticket automático)

#### Datos Obligatorios del Ticket
- Cliente / Sitio
- Tipo de servicio (CCTV, Acceso, Red, Energía)
- Prioridad (automática según impacto)
- Descripción
- Evidencia adjunta (fotos/videos)
- Activo vinculado (opcional)

#### Flujo de Estados
```
Abierto → Asignado → En proceso → En espera → Resuelto → Cerrado
```

#### Niveles de Servicio (SLA)
| Prioridad | Descripción | Tiempo de Respuesta |
|-----------|-------------|---------------------|
| **Crítica** | Sistema fuera de operación | ≤ 4 horas |
| **Alta** | Degradación severa del sistema | ≤ 8 horas |
| **Media** | Falla parcial | ≤ 24 horas |
| **Baja** | Requerimiento menor | ≤ 48 horas |

#### Reglas de Negocio
- Sin ticket no hay atención
- Todo ticket debe tener bitácora
- SLA se mide desde creación
- Cumplimiento mínimo garantizado: 95% mensual

---

### 2.4 MÓDULO DE BITÁCORAS

#### Bitácora Correctiva (por ticket)
- Fecha / hora de atención
- Técnico asignado
- Diagnóstico
- Acción correctiva realizada
- Evidencia fotográfica
- Validación/firma del cliente

#### Bitácora Preventiva
- Checklist por tipo de cobertura
- Hallazgos encontrados
- Riesgos detectados
- Recomendaciones técnicas
- Evidencia de mantenimiento

---

### 2.5 MÓDULO DE INVENTARIO

#### Estructura Jerárquica
```
Cliente → Sitio → Área → Activo
```

#### Datos por Activo
- Tipo (cámara, NVR, switch, UPS, servidor)
- Marca / Modelo
- Número de serie
- Dirección IP
- NVR asociado
- Ubicación física
- Estado (activo, falla, obsoleto)
- Fecha de instalación

#### Reglas
- Captura inicial manual
- Cambios generan historial automático
- Ticket puede vincularse a activo específico
- Exportable para auditorías OEA

---

### 2.6 MÓDULO DE FACTURACIÓN

#### Funcionalidades
- Generación automática de facturas mensuales
- Facturación en USD + impuestos aplicables
- Integración con sistema de facturación electrónica (CFDI México)
- Historial de facturas por cliente
- Estados: Pendiente, Emitida, Pagada, Vencida, Cancelada

---

### 2.7 MÓDULO DE COBRANZA

#### Funcionalidades
- Seguimiento de pagos pendientes
- Alertas de vencimiento
- Registro de pagos recibidos
- Suspensión automática por falta de pago
- Reportes de cartera vencida
- Conciliación bancaria

---

### 2.8 MÓDULO DE REPORTES Y DASHBOARD

#### Reportes para Cliente (Mensual - PDF)
- Estado general del sistema (% operativo)
- Tickets por prioridad
- Cumplimiento SLA
- Incidencias recurrentes
- Cámaras fuera de servicio
- Recomendaciones técnicas

#### Dashboard Interno (Operaciones)
- SLA por cliente en tiempo real
- Tickets abiertos / cerrados
- Carga por ingeniero
- Clientes en riesgo (SLA / churn)
- KPIs operativos

---

## 3. ARQUITECTURA TECNOLÓGICA (BASADA EN SYSTEMCATTLE)

> **NOTA:** Esta arquitectura reutiliza los módulos probados del proyecto SystemCattle ubicado en:
> `/Users/joslop/Documents/CBLUNA/proyectos/systemcattle`

### 3.1 Visión General

```
┌─────────────────────────────────────────────────────────────────┐
│                        CLIENTES                                  │
├─────────────────┬─────────────────┬─────────────────────────────┤
│   App Móvil     │   Portal Web    │   WhatsApp / Email          │
│   (Flutter)     │   (Flutter Web) │   (Webhooks)                │
└────────┬────────┴────────┬────────┴──────────────┬──────────────┘
         │                 │                       │
         └─────────────────┼───────────────────────┘
                           │
                    ┌──────▼──────┐
                    │   API Gateway│
                    │    (Nginx)   │
                    └──────┬──────┘
                           │
         ┌─────────────────┼─────────────────┐
         │                 │                 │
    ┌────▼────┐      ┌─────▼─────┐    ┌─────▼─────┐
    │ Auth    │      │  Core API │    │ Webhooks  │
    │ Handler │      │   (Go)    │    │  Service  │
    └────┬────┘      └─────┬─────┘    └─────┬─────┘
         │                 │                 │
         └─────────────────┼─────────────────┘
                           │
              ┌────────────┼────────────┐
              │            │            │
        ┌─────▼─────┐ ┌────▼────┐ ┌─────▼─────┐
        │PostgreSQL │ │  MinIO  │ │PocketBase │
        │           │ │(Storage)│ │ (Media)   │
        └───────────┘ └─────────┘ └───────────┘
```

### 3.2 Stack Tecnológico (Reutilizado de SystemCattle)

#### Backend (Go - Gin Framework + sqlc + pgx)
| Componente | Tecnología | Justificación |
|------------|------------|---------------|
| **Framework HTTP** | Go 1.23+ con Gin | Reutilizado de SystemCattle, maduro y rápido |
| **PostgreSQL Driver** | **pgx/v5** | Driver moderno, alta performance, pool nativo |
| **Database Access** | **sqlc** | Type-safe, SQL nativo, mejor rendimiento que ORM |
| **Migraciones** | **goose v3** | Versionado de esquema DB, embebible en Go |
| **Base de Datos** | PostgreSQL 16+ | Esquemas: `auth`, `permissions`, `config`, `cctv` |
| **Autenticación** | JWT (golang-jwt/jwt/v5) | Estándar, stateless |
| **Validación** | go-playground/validator | Validación robusta de structs |
| **Logging** | uber-go/zap | Logs estructurados, alto rendimiento |
| **Cache** | Valkey (Redis-compatible) | SLA en tiempo real, sesiones, open-source |
| **Documentación API** | Swagger (swaggo) | Auto-generada con anotaciones |
| **Almacenamiento** | MinIO | Evidencias y documentos (S3-compatible) |
| **PDF Generation** | gofpdf | Reportes y contratos |
| **Email** | gopkg.in/mail.v2 | Notificaciones |
| **Tareas Programadas** | robfig/cron | Reportes automáticos, alertas |

#### ¿Por qué sqlc en lugar de GORM?
| Aspecto | sqlc | GORM |
|---------|------|------|
| **Rendimiento** | ✅ SQL nativo, sin reflexión | ❌ Overhead de reflexión |
| **Type Safety** | ✅ Validación en compile-time | ❌ Errores en runtime |
| **Queries complejas** | ✅ SQL puro, natural | ❌ Requiere raw SQL frecuente |
| **Auditoría OEA** | ✅ SQL versionado en repo | ❌ Queries ocultas |
| **Debugging** | ✅ Ves exactamente qué ejecuta | ❌ Difícil ver queries |

> **Decisión:** sqlc es ideal para este proyecto porque los cálculos de SLA, reportes mensuales y dashboards requieren queries complejas que son naturales en SQL puro.

#### Frontend Web (Flutter Web)
| Componente | Tecnología | Referencia SystemCattle |
|------------|------------|-------------------------|
| **Framework** | Flutter 3.x Web | `webcattle_backend/` |
| **Estado** | flutter_bloc + Provider | Clean Architecture |
| **HTTP Client** | Dio | `lib/core/network/` |
| **Routing** | go_router | Navegación declarativa |
| **UI Components** | Material + data_table_2 | Tablas avanzadas |
| **Gráficas** | fl_chart | Dashboards |
| **Temas** | ThemeProvider | `lib/core/theme/` |
| **Almacenamiento Local** | shared_preferences + flutter_secure_storage | Tokens y preferencias |

#### App Móvil (Flutter)
| Componente | Tecnología | Referencia SystemCattle |
|------------|------------|-------------------------|
| **Framework** | Flutter 3.8+ | `appcattlemobile/` |
| **Arquitectura** | Clean Architecture + BLoC | Capas: data/domain/presentation |
| **DI** | get_it + injectable | `injection_container.dart` |
| **Imágenes** | image_picker + cached_network_image | Para evidencias |
| **Estado** | flutter_bloc | Gestión reactiva |

#### Infraestructura
| Componente | Tecnología | Justificación |
|------------|------------|---------------|
| **Hosting** | AWS / DigitalOcean / VPS | Escalable, confiable |
| **Contenedores** | Docker + Docker Compose | Desarrollo y despliegue consistente |
| **CI/CD** | GitHub Actions / Gitea | Automatización de despliegues |
| **Proxy Reverso** | Nginx | SSL, load balancing |
| **Almacenamiento** | MinIO (S3 compatible) | Evidencias y documentos |

### 3.3 Módulos Reutilizables de SystemCattle

Los siguientes módulos serán **copiados y adaptados** del proyecto SystemCattle:

#### Backend (Go)
```
cattle_servermicro/internal/
├── handlers/
│   ├── auth_handler.go          ✅ Login, registro, JWT, perfiles
│   ├── permission_handler.go    ✅ Gestión de permisos
│   ├── role_handler.go          ✅ Gestión de roles
│   ├── menu_handler.go          ✅ Menú dinámico por permisos
│   ├── module_handler.go        ✅ Módulos del sistema
│   └── system_config_handler.go ✅ Configuración del sistema
├── models/
│   ├── permission.go            ✅ Modelo de permisos
│   ├── role.go                  ✅ Modelo de roles
│   ├── menu.go                  ✅ Modelo de menú dinámico
│   ├── module.go                ✅ Modelo de módulos
│   └── system_config.go         ✅ Configuración del sistema
├── middleware/
│   ├── auth.go                  ✅ Middleware JWT
│   ├── cors.go                  ✅ CORS configuration
│   └── logging.go               ✅ Request logging
└── services/
    └── auth_service.go          ✅ Lógica de autenticación
```

#### Frontend Flutter Web
```
webcattle_backend/lib/
├── core/
│   ├── theme/
│   │   ├── app_theme.dart       ✅ Temas light/dark
│   │   └── theme_provider.dart  ✅ Gestión de temas
│   ├── auth/                    ✅ Autenticación
│   ├── network/                 ✅ HTTP client (Dio)
│   └── guards/                  ✅ Route guards
├── features/
│   ├── auth/                    ✅ Login, registro
│   ├── users/                   ✅ Gestión de usuarios
│   ├── roles/                   ✅ Gestión de roles
│   ├── configuration/           ✅ Configuración del sistema
│   └── menu/                    ✅ Menú dinámico
└── layout/                      ✅ Layout principal con sidebar
```

#### App Móvil Flutter
```
appcattlemobile/lib/
├── core/
│   ├── constants/               ✅ Colores, strings
│   ├── theme/                   ✅ Temas
│   └── error/                   ✅ Manejo de errores
├── features/
│   ├── auth/                    ✅ Autenticación
│   ├── profile/                 ✅ Perfil de usuario
│   └── dashboard/               ✅ Dashboard base
└── injection_container.dart     ✅ Inyección de dependencias
```

---

## 4. MODELO DE DATOS MULTI-TENANT

### 4.1 Estrategia Multi-Tenant

El sistema utiliza la **estrategia de columna tenant_id** (Opción 2) por simplicidad y menor costo operativo:

| Estrategia | Descripción | Justificación |
|------------|-------------|---------------|
| **Columna tenant_id** | Todas las tablas comparten esquema con filtro por `tenant_id` | ✅ Simple, escalable, bajo costo |
| **Esquemas por dominio** | `public`, `auth`, `cctv`, `billing` | Organización lógica (NO por tenant) |
| **Row Level Security (RLS)** | PostgreSQL nativo | Aislamiento automático en queries |

> **IMPORTANTE:** Los esquemas (`auth`, `cctv`, `billing`) son para **organización lógica por funcionalidad**, 
> NO para separar tenants. Todos los tenants comparten las mismas tablas, filtradas por `tenant_id`.

### 4.2 Arquitectura de Esquemas

```
┌─────────────────────────────────────────────────────────────────┐
│                    ESQUEMAS DE BASE DE DATOS                     │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────────┐   ┌─────────────┐   ┌─────────────┐            │
│  │   public    │   │    auth     │   │    cctv     │            │
│  │  (sistema)  │   │ (usuarios)  │   │ (negocio)   │            │
│  ├─────────────┤   ├─────────────┤   ├─────────────┤            │
│  │ tenants     │   │ users       │   │ clients     │            │
│  │ system_     │   │ roles       │   │ sites       │            │
│  │   config    │   │ permissions │   │ areas       │            │
│  │ modules     │   │ user_roles  │   │ assets      │            │
│  │ menus       │   │ sessions    │   │ policies    │            │
│  └─────────────┘   └─────────────┘   │ coverages   │            │
│                                       │ tickets     │            │
│  ┌─────────────┐                     │ worklogs    │            │
│  │   billing   │                     │ maintenance │            │
│  │(facturación)│                     └─────────────┘            │
│  ├─────────────┤                                                 │
│  │ invoices    │   ⚠️ Todas las tablas de negocio tienen:       │
│  │ payments    │   - tenant_id (FK a public.tenants)            │
│  │ payment_    │   - Row Level Security (RLS) habilitado        │
│  │   methods   │                                                 │
│  └─────────────┘                                                 │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 4.3 Jerarquía de Entidades

```
┌─────────────────────────────────────────────────────────────────┐
│                         TENANT                                   │
│                    (Proveedor/Marca)                            │
│                          │                                       │
│    ┌─────────────────────┼─────────────────────┐                │
│    │                     │                     │                │
│    ▼                     ▼                     ▼                │
│ ┌──────┐           ┌──────────┐          ┌─────────┐           │
│ │Users │           │ Clients  │          │Coverages│           │
│ │      │           │(Empresas)│          │(Catálogo│           │
│ └──────┘           └────┬─────┘          └─────────┘           │
│                         │                                       │
│         ┌───────────────┼───────────────┐                       │
│         │               │               │                       │
│         ▼               ▼               ▼                       │
│    ┌─────────┐    ┌──────────┐    ┌──────────┐                 │
│    │ Sites   │    │ Policies │    │ Contacts │                 │
│    │(Ubicac.)│    │ (Pólizas)│    │          │                 │
│    └────┬────┘    └────┬─────┘    └──────────┘                 │
│         │              │                                        │
│         ▼              ▼                                        │
│    ┌─────────┐    ┌──────────┐                                 │
│    │  Areas  │    │ Invoices │                                 │
│    └────┬────┘    └──────────┘                                 │
│         │                                                       │
│         ▼                                                       │
│    ┌─────────┐                                                  │
│    │ Assets  │◄────────────────┐                               │
│    │(Equipos)│                 │                               │
│    └────┬────┘                 │                               │
│         │                      │                               │
│         ▼                      │                               │
│    ┌─────────┐           ┌─────┴─────┐                         │
│    │ Tickets │──────────►│ WorkLogs  │                         │
│    │         │           │(Bitácoras)│                         │
│    └─────────┘           └───────────┘                         │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

### 4.4 Entidades por Esquema

#### Esquema `public` (Sistema)
| Entidad | Descripción | Multi-tenant |
|---------|-------------|--------------|
| `tenants` | Proveedores/marcas del sistema | ❌ Tabla maestra |
| `system_config` | Configuración global del sistema | ❌ Global |
| `modules` | Módulos del sistema | ❌ Global |
| `menus` | Menús dinámicos | ❌ Global |

#### Esquema `auth` (Autenticación)
| Entidad | Descripción | Multi-tenant |
|---------|-------------|--------------|
| `users` | Usuarios del sistema | ✅ Por tenant |
| `roles` | Roles de usuario | ✅ Por tenant |
| `permissions` | Permisos del sistema | ❌ Global |
| `role_permissions` | Asignación rol-permiso | ✅ Por tenant |
| `user_roles` | Asignación usuario-rol | ✅ Por tenant |
| `sessions` | Sesiones activas | ✅ Por tenant |

#### Esquema `cctv` (Negocio Principal)
| Entidad | Descripción | Multi-tenant |
|---------|-------------|--------------|
| `clients` | Empresas cliente | ✅ Por tenant |
| `client_contacts` | Contactos del cliente | ✅ Por tenant |
| `sites` | Ubicaciones/sucursales | ✅ Por tenant |
| `areas` | Áreas dentro de sitios | ✅ Por tenant |
| `assets` | Equipos CCTV (cámaras, NVR, etc.) | ✅ Por tenant |
| `asset_types` | Catálogo tipos de equipo | ✅ Por tenant |
| `coverages` | Catálogo de coberturas | ✅ Por tenant |
| `policies` | Pólizas/contratos | ✅ Por tenant |
| `tickets` | Tickets de servicio | ✅ Por tenant |
| `worklogs` | Bitácoras de trabajo | ✅ Por tenant |
| `preventive_maintenance` | Mantenimientos programados | ✅ Por tenant |
| `sla_definitions` | Definiciones de SLA | ✅ Por tenant |

#### Esquema `billing` (Facturación)
| Entidad | Descripción | Multi-tenant |
|---------|-------------|--------------|
| `invoices` | Facturas | ✅ Por tenant |
| `invoice_items` | Líneas de factura | ✅ Por tenant |
| `payments` | Pagos recibidos | ✅ Por tenant |
| `payment_methods` | Métodos de pago | ✅ Por tenant |

### 4.5 Row Level Security (RLS)

Todas las tablas multi-tenant implementan RLS para aislamiento automático:

```sql
-- Ejemplo de política RLS para tabla clients
ALTER TABLE cctv.clients ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation_policy ON cctv.clients
    USING (tenant_id = current_setting('app.current_tenant_id')::uuid);

-- El backend establece el tenant antes de cada query:
SET app.current_tenant_id = 'uuid-del-tenant';
```

### 4.6 Índices Multi-Tenant

Todas las tablas con `tenant_id` incluyen índices compuestos:

```sql
-- Índice compuesto para queries filtradas por tenant
CREATE INDEX idx_clients_tenant ON cctv.clients(tenant_id);
CREATE INDEX idx_clients_tenant_active ON cctv.clients(tenant_id, is_active);
CREATE INDEX idx_tickets_tenant_status ON cctv.tickets(tenant_id, status);
```

---

## 5. PLAN DE IMPLEMENTACIÓN

### Fase 0: Setup Inicial (Semana 1)
**Objetivo:** Configurar proyecto reutilizando código de SystemCattle

#### Tareas de Setup
- [ ] Crear estructura de directorios del proyecto
- [ ] Copiar módulos base de SystemCattle (auth, permisos, config)
- [ ] Configurar PostgreSQL con esquemas iniciales
- [ ] Adaptar modelos Go para el dominio CCTV
- [ ] Configurar Docker Compose para desarrollo

### Fase 1: MVP (Semanas 2-8)
**Objetivo:** Sistema funcional básico

#### Sprint 1-2: Backend Base (Go)
- [ ] Adaptar `auth_handler.go` para roles CCTV
- [ ] Crear handlers: `client_handler.go`, `site_handler.go`
- [ ] Crear modelos: `client.go`, `site.go`, `asset.go`, `ticket.go`
- [ ] Configurar rutas en `router.go`
- [ ] Documentar API con Swagger

#### Sprint 3-4: Core de Tickets
- [ ] Crear `ticket_handler.go` con CRUD completo
- [ ] Implementar flujo de estados del ticket
- [ ] Crear `worklog_handler.go` para bitácoras
- [ ] Cálculo automático de SLA
- [ ] Asignación de técnicos

#### Sprint 5-6: Inventario y Bitácoras
- [ ] Crear `asset_handler.go` (equipos CCTV)
- [ ] Vinculación ticket-activo
- [ ] Upload de evidencias a MinIO/PocketBase
- [ ] Historial de cambios en activos

#### Sprint 7-8: Portal Web Flutter
- [ ] Copiar estructura base de `webcattle_backend`
- [ ] Adaptar features: auth, dashboard
- [ ] Crear features: tickets, inventario, clientes
- [ ] Implementar DataTable2 para listados
- [ ] Dashboard con fl_chart

### Fase 2: Funcionalidades Completas (Semanas 9-16)

#### Sprint 9-10: Pólizas y Coberturas
- [ ] Crear `policy_handler.go`, `coverage_handler.go`
- [ ] Catálogo de coberturas configurables
- [ ] Gestión de contratos/pólizas
- [ ] Generación de contratos PDF (gofpdf)

#### Sprint 11-12: Facturación y Cobranza
- [ ] Crear `invoice_handler.go`, `payment_handler.go`
- [ ] Generación de facturas
- [ ] Registro de pagos
- [ ] Alertas de vencimiento

#### Sprint 13-14: App Móvil Flutter
- [ ] Copiar estructura base de `appcattlemobile`
- [ ] Adaptar auth y profile
- [ ] Crear features: inventario, tickets
- [ ] Captura de fotos para evidencias
- [ ] Push notifications

#### Sprint 15-16: Integraciones
- [ ] Webhook WhatsApp → Ticket
- [ ] Email → Ticket (parsing)
- [ ] Reportes PDF automáticos mensuales
- [ ] Dashboard ejecutivo con KPIs

### Fase 3: Optimización (Semanas 17-20)

- [ ] Mantenimientos preventivos programados
- [ ] Firma digital de bitácoras (cliente)
- [ ] Multi-tenancy completo (marca blanca)
- [ ] Auditoría y logs completos
- [ ] Optimización de rendimiento
- [ ] Documentación OEA

---

## 6. ESTRUCTURA DEL PROYECTO

```
symticketscctv/
├── documentation/              # Documentación del proyecto
│   ├── ANALISIS_PROYECTO_SYMTICKETS_CCTV.md
│   └── *.pdf                   # Especificaciones originales
│
├── cctv_server/                # Backend Go (basado en cattle_servermicro)
│   ├── cmd/
│   │   └── main.go
│   ├── internal/
│   │   ├── config/
│   │   │   └── config.go
│   │   ├── database/
│   │   │   ├── postgres.go
│   │   │   ├── sqlc.yaml              # 🆕 Configuración sqlc
│   │   │   ├── queries/               # 🆕 Archivos SQL para sqlc
│   │   │   │   ├── auth.sql           # Queries de autenticación
│   │   │   │   ├── clients.sql        # Queries de clientes
│   │   │   │   ├── sites.sql          # Queries de sitios
│   │   │   │   ├── assets.sql         # Queries de inventario
│   │   │   │   ├── tickets.sql        # Queries de tickets + SLA
│   │   │   │   ├── worklogs.sql       # Queries de bitácoras
│   │   │   │   ├── policies.sql       # Queries de pólizas
│   │   │   │   ├── invoices.sql       # Queries de facturación
│   │   │   │   └── reports.sql        # Queries complejas de reportes
│   │   │   └── generated/             # 🆕 Código Go generado por sqlc
│   │   │       ├── db.go
│   │   │       ├── models.go
│   │   │       └── queries.sql.go
│   │   ├── handlers/
│   │   │   ├── auth_handler.go         # ✅ Reutilizado
│   │   │   ├── permission_handler.go   # ✅ Reutilizado
│   │   │   ├── role_handler.go         # ✅ Reutilizado
│   │   │   ├── menu_handler.go         # ✅ Reutilizado
│   │   │   ├── module_handler.go       # ✅ Reutilizado
│   │   │   ├── system_config_handler.go# ✅ Reutilizado
│   │   │   ├── client_handler.go       # 🆕 Nuevo
│   │   │   ├── site_handler.go         # 🆕 Nuevo
│   │   │   ├── asset_handler.go        # 🆕 Nuevo
│   │   │   ├── ticket_handler.go       # 🆕 Nuevo
│   │   │   ├── worklog_handler.go      # 🆕 Nuevo
│   │   │   ├── policy_handler.go       # 🆕 Nuevo
│   │   │   ├── coverage_handler.go     # 🆕 Nuevo
│   │   │   ├── invoice_handler.go      # 🆕 Nuevo
│   │   │   └── payment_handler.go      # 🆕 Nuevo
│   │   ├── middleware/
│   │   │   ├── auth.go                 # ✅ Reutilizado
│   │   │   ├── cors.go                 # ✅ Reutilizado
│   │   │   └── logging.go              # ✅ Reutilizado (migrar a zap)
│   │   ├── router/
│   │   │   └── router.go
│   │   ├── services/
│   │   │   └── auth_service.go         # ✅ Reutilizado
│   │   └── storage/
│   ├── migrations/                     # golang-migrate
│   ├── docs/                           # Swagger docs
│   ├── go.mod
│   ├── go.sum
│   ├── sqlc.yaml                       # 🆕 Config sqlc raíz
│   └── Dockerfile
│
├── web_portal/                 # Frontend Flutter Web (basado en webcattle_backend)
│   ├── lib/
│   │   ├── core/
│   │   │   ├── auth/                   # ✅ Reutilizado
│   │   │   ├── config/
│   │   │   ├── constants/
│   │   │   ├── error/
│   │   │   ├── guards/                 # ✅ Reutilizado
│   │   │   ├── locale/
│   │   │   ├── models/
│   │   │   ├── network/                # ✅ Reutilizado
│   │   │   ├── providers/
│   │   │   ├── services/
│   │   │   ├── theme/                  # ✅ Reutilizado
│   │   │   ├── utils/
│   │   │   └── widgets/
│   │   ├── features/
│   │   │   ├── auth/                   # ✅ Reutilizado
│   │   │   ├── users/                  # ✅ Reutilizado
│   │   │   ├── roles/                  # ✅ Reutilizado
│   │   │   ├── configuration/          # ✅ Reutilizado
│   │   │   ├── menu/                   # ✅ Reutilizado
│   │   │   ├── dashboard/              # 🆕 Adaptado
│   │   │   ├── clients/                # 🆕 Nuevo
│   │   │   ├── sites/                  # 🆕 Nuevo
│   │   │   ├── assets/                 # 🆕 Nuevo (inventario)
│   │   │   ├── tickets/                # 🆕 Nuevo
│   │   │   ├── worklogs/               # 🆕 Nuevo (bitácoras)
│   │   │   ├── policies/               # 🆕 Nuevo (pólizas)
│   │   │   ├── invoices/               # 🆕 Nuevo
│   │   │   └── reports/                # 🆕 Nuevo
│   │   ├── layout/                     # ✅ Reutilizado
│   │   ├── routes/
│   │   ├── injection_container.dart
│   │   └── main.dart
│   ├── web/
│   ├── pubspec.yaml
│   └── Dockerfile
│
├── mobile_app/                 # App Flutter Móvil (basado en appcattlemobile)
│   ├── lib/
│   │   ├── core/
│   │   │   ├── constants/              # ✅ Reutilizado
│   │   │   ├── error/                  # ✅ Reutilizado
│   │   │   └── theme/                  # ✅ Reutilizado
│   │   ├── features/
│   │   │   ├── auth/                   # ✅ Reutilizado
│   │   │   ├── profile/                # ✅ Reutilizado
│   │   │   ├── dashboard/              # 🆕 Adaptado
│   │   │   ├── inventory/              # 🆕 Nuevo (ver equipos)
│   │   │   ├── tickets/                # 🆕 Nuevo (crear/ver tickets)
│   │   │   └── notifications/          # 🆕 Nuevo
│   │   ├── injection_container.dart
│   │   └── main.dart
│   ├── android/
│   ├── ios/
│   ├── assets/
│   └── pubspec.yaml
│
├── database/
│   ├── migrations/                     # Migraciones con goose
│   │   ├── 000001_init_schemas.sql     # 🆕 Crear esquemas: public, auth, cctv, billing
│   │   ├── 000002_tenants.sql          # 🆕 Tabla maestra de tenants
│   │   ├── 000003_auth_schema.sql      # ✅ Usuarios, roles, permisos (multi-tenant)
│   │   ├── 000004_cctv_clients.sql     # 🆕 Clientes y contactos
│   │   ├── 000005_cctv_sites.sql       # 🆕 Sitios y áreas
│   │   ├── 000006_cctv_assets.sql      # 🆕 Inventario de equipos
│   │   ├── 000007_cctv_policies.sql    # 🆕 Pólizas y coberturas
│   │   ├── 000008_cctv_tickets.sql     # 🆕 Tickets y worklogs
│   │   ├── 000009_billing.sql          # 🆕 Facturación y pagos
│   │   └── 000010_rls_policies.sql     # 🆕 Row Level Security
│   ├── queries/                        # Queries para sqlc
│   │   ├── tenants.sql
│   │   ├── auth.sql
│   │   ├── clients.sql
│   │   ├── sites.sql
│   │   ├── assets.sql
│   │   ├── policies.sql
│   │   ├── tickets.sql
│   │   ├── worklogs.sql
│   │   └── billing.sql
│   └── seeds/
│       ├── 001_default_tenant.sql      # Tenant inicial
│       ├── 002_permissions.sql         # Permisos del sistema
│       ├── 003_roles.sql               # Roles por defecto
│       ├── 004_asset_types.sql         # Tipos de equipo CCTV
│       └── 005_coverages.sql           # Coberturas de póliza
│
├── docker-compose.yml
├── docker-compose.dev.yml
├── .env.example
├── Makefile
└── README.md
```

---

## 7. ESTIMACIÓN DE RECURSOS

### Equipo Mínimo Recomendado
| Rol | Cantidad | Dedicación |
|-----|----------|------------|
| Tech Lead / Arquitecto | 1 | 100% |
| Backend Developer (Go) | 1 | 100% |
| Flutter Developer (Web + Mobile) | 1-2 | 100% |
| QA Engineer | 1 | 50% |
| DevOps (parcial) | 1 | 25% |

### Tiempo Estimado (Reducido por Reutilización)
- **Setup + Módulos base:** 1 semana (reutilizando SystemCattle)
- **MVP funcional:** 7 semanas adicionales
- **Sistema completo:** 14-16 semanas
- **Optimización y pulido:** 4 semanas adicionales

> **Nota:** El tiempo se reduce significativamente al reutilizar ~40% del código de SystemCattle

### Costos de Infraestructura (Estimado Mensual)
| Servicio | Costo Estimado |
|----------|----------------|
| VPS (4 vCPU, 8GB RAM) - Go + Flutter Web | $40-60 USD |
| Base de datos PostgreSQL (managed) | $15-30 USD |
| MinIO / PocketBase (mismo servidor) | $0 (incluido) |
| Almacenamiento adicional (100GB) | $5-10 USD |
| Dominio + SSL (Let's Encrypt) | $10-15 USD |
| **Total estimado** | **$70-115 USD/mes** |

---

## 8. CONSIDERACIONES ADICIONALES

### Seguridad
- HTTPS obligatorio
- Sanitización de inputs
- Rate limiting
- Auditoría de acciones sensibles
- Encriptación de datos sensibles
- Backups automáticos diarios

### Escalabilidad
- Arquitectura stateless
- Cache con Redis
- Índices optimizados en BD
- Paginación en todas las listas
- Lazy loading de imágenes

### Cumplimiento OEA
- Trazabilidad completa de acciones
- Reportes exportables
- Historial de cambios en inventario
- Documentación de procedimientos
- Evidencia fotográfica con timestamps

---

## 9. PRÓXIMOS PASOS

1. **Validar** este análisis con stakeholders
2. **Crear estructura** de directorios del proyecto
3. **Copiar módulos base** de SystemCattle:
   - Backend Go: auth, permissions, roles, menu, config
   - Flutter Web: core (theme, auth, network), features base
   - Flutter Mobile: core, auth, profile
4. **Configurar** PostgreSQL con esquemas iniciales
5. **Adaptar** modelos y handlers para dominio CCTV
6. **Iniciar** Sprint 1 con tickets y clientes

---

## 10. REFERENCIAS DEL PROYECTO SYSTEMCATTLE

### Ubicación del Proyecto Base
```
/Users/joslop/Documents/CBLUNA/proyectos/systemcattle/
├── cattle_servermicro/     # Backend Go
├── webcattle_backend/      # Flutter Web
├── appcattlemobile/        # Flutter Mobile
└── database/               # Migraciones SQL
```

### Archivos Clave a Reutilizar

#### Backend Go (cattle_servermicro)
| Archivo | Descripción | Adaptación Necesaria |
|---------|-------------|---------------------|
| `internal/handlers/auth_handler.go` | Autenticación JWT completa | Mínima - agregar roles CCTV |
| `internal/handlers/permission_handler.go` | CRUD de permisos | Ninguna |
| `internal/handlers/role_handler.go` | CRUD de roles | Ninguna |
| `internal/handlers/menu_handler.go` | Menú dinámico | Ninguna |
| `internal/handlers/system_config_handler.go` | Configuración sistema | Ninguna |
| `internal/middleware/auth.go` | Middleware JWT | Ninguna |
| `internal/models/*.go` | Modelos base | Copiar y adaptar |
| `go.mod` | Dependencias | Copiar y renombrar módulo |

#### Flutter Web (webcattle_backend)
| Archivo/Directorio | Descripción | Adaptación Necesaria |
|-------------------|-------------|---------------------|
| `lib/core/theme/` | Sistema de temas | Cambiar colores de marca |
| `lib/core/network/` | HTTP client (Dio) | Cambiar URL base |
| `lib/core/auth/` | Autenticación | Mínima |
| `lib/features/auth/` | Login/registro | Mínima |
| `lib/features/users/` | Gestión usuarios | Ninguna |
| `lib/features/roles/` | Gestión roles | Ninguna |
| `lib/features/configuration/` | Config sistema | Ninguna |
| `lib/layout/` | Layout principal | Adaptar menú |
| `pubspec.yaml` | Dependencias | Copiar y renombrar |

#### Flutter Mobile (appcattlemobile)
| Archivo/Directorio | Descripción | Adaptación Necesaria |
|-------------------|-------------|---------------------|
| `lib/core/` | Core completo | Cambiar colores |
| `lib/features/auth/` | Autenticación | Mínima |
| `lib/features/profile/` | Perfil usuario | Mínima |
| `lib/injection_container.dart` | DI setup | Adaptar servicios |
| `pubspec.yaml` | Dependencias | Copiar y renombrar |

### Comandos para Copiar Módulos Base

```bash
# Crear estructura del proyecto
mkdir -p symticketscctv/{cctv_server,web_portal,mobile_app,database}

# Copiar backend Go
cp -r systemcattle/cattle_servermicro/internal/handlers/{auth,permission,role,menu,module,system_config}_handler.go symticketscctv/cctv_server/internal/handlers/
cp -r systemcattle/cattle_servermicro/internal/models/{permission,role,menu,module,system_config,common}.go symticketscctv/cctv_server/internal/models/
cp -r systemcattle/cattle_servermicro/internal/middleware/ symticketscctv/cctv_server/internal/middleware/
cp systemcattle/cattle_servermicro/go.mod symticketscctv/cctv_server/

# Copiar Flutter Web
cp -r systemcattle/webcattle_backend/lib/core/ symticketscctv/web_portal/lib/core/
cp -r systemcattle/webcattle_backend/lib/features/{auth,users,roles,configuration,menu}/ symticketscctv/web_portal/lib/features/
cp -r systemcattle/webcattle_backend/lib/layout/ symticketscctv/web_portal/lib/layout/
cp systemcattle/webcattle_backend/pubspec.yaml symticketscctv/web_portal/

# Copiar Flutter Mobile
cp -r systemcattle/appcattlemobile/lib/core/ symticketscctv/mobile_app/lib/core/
cp -r systemcattle/appcattlemobile/lib/features/{auth,profile}/ symticketscctv/mobile_app/lib/features/
cp systemcattle/appcattlemobile/pubspec.yaml symticketscctv/mobile_app/
```

---

## 11. CONFIGURACIÓN DE SQLC

### Archivo sqlc.yaml (raíz del proyecto)
```yaml
version: "2"
sql:
  - engine: "postgresql"
    queries: "internal/database/queries"
    schema: "migrations"
    gen:
      go:
        package: "db"
        out: "internal/database/generated"
        sql_package: "pgx/v5"
        emit_json_tags: true
        emit_prepared_queries: true
        emit_interface: true
        emit_exact_table_names: false
```

### Ejemplo de Queries SQL para Tickets (tickets.sql)
```sql
-- name: CreateTicket :one
INSERT INTO cctv.tickets (
    client_id, site_id, asset_id, priority, 
    service_type, description, reported_by, status
) VALUES (
    $1, $2, $3, $4, $5, $6, $7, 'open'
) RETURNING *;

-- name: GetTicketByID :one
SELECT t.*, c.company_name, s.site_name, a.asset_type, a.brand, a.model
FROM cctv.tickets t
JOIN cctv.clients c ON t.client_id = c.client_id
JOIN cctv.sites s ON t.site_id = s.site_id
LEFT JOIN cctv.assets a ON t.asset_id = a.asset_id
WHERE t.ticket_id = $1;

-- name: GetTicketsByClient :many
SELECT * FROM cctv.tickets
WHERE client_id = $1
ORDER BY created_at DESC
LIMIT $2 OFFSET $3;

-- name: UpdateTicketStatus :one
UPDATE cctv.tickets
SET status = $2, updated_at = NOW()
WHERE ticket_id = $1
RETURNING *;

-- name: GetTicketSLAStats :many
SELECT 
    priority,
    COUNT(*) as total_tickets,
    AVG(EXTRACT(EPOCH FROM (resolved_at - created_at))/3600)::numeric(10,2) as avg_resolution_hours,
    (SUM(CASE WHEN resolved_within_sla THEN 1 ELSE 0 END)::float / COUNT(*) * 100)::numeric(5,2) as sla_compliance_percent
FROM cctv.tickets
WHERE client_id = $1 
  AND created_at >= $2 
  AND created_at <= $3
GROUP BY priority;

-- name: GetMonthlyTicketReport :many
SELECT 
    DATE_TRUNC('month', created_at) as month,
    priority,
    COUNT(*) as total,
    SUM(CASE WHEN status = 'closed' THEN 1 ELSE 0 END) as closed,
    SUM(CASE WHEN status = 'open' THEN 1 ELSE 0 END) as open
FROM cctv.tickets
WHERE client_id = $1 AND created_at >= $2
GROUP BY DATE_TRUNC('month', created_at), priority
ORDER BY month DESC;
```

### Dependencias Go Actualizadas (go.mod)
```go
module cctv_server

go 1.23.0

require (
    // Framework HTTP
    github.com/gin-gonic/gin v1.9.1
    
    // Database - sqlc + pgx
    github.com/jackc/pgx/v5 v5.5.0
    github.com/sqlc-dev/sqlc v1.25.0
    
    // Migraciones
    github.com/golang-migrate/migrate/v4 v4.17.0
    
    // Autenticación
    github.com/golang-jwt/jwt/v5 v5.0.0
    
    // Validación
    github.com/go-playground/validator/v10 v10.15.3
    
    // Logging
    go.uber.org/zap v1.26.0
    
    // Cache
    github.com/redis/go-redis/v9 v9.4.0
    
    // Tareas programadas
    github.com/robfig/cron/v3 v3.0.1
    
    // Swagger
    github.com/swaggo/gin-swagger v1.6.0
    github.com/swaggo/swag v1.16.1
    
    // Storage
    github.com/minio/minio-go/v7 v7.0.95
    
    // PDF
    github.com/jung-kurt/gofpdf/v2 v2.17.3
    
    // Email
    gopkg.in/mail.v2 v2.3.1
    
    // Utils
    github.com/google/uuid v1.6.0
    github.com/joho/godotenv v1.5.1
)
```

### Comandos de Desarrollo con sqlc
```bash
# Instalar sqlc
go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest

# Generar código Go desde queries SQL
sqlc generate

# Verificar queries sin generar
sqlc compile

# Ver diferencias antes de regenerar
sqlc diff
```

### Flujo de Trabajo con sqlc
```
1. Escribir migración SQL (migrations/00X_*.sql)
2. Ejecutar migración: migrate -path migrations -database $DATABASE_URL up
3. Escribir queries en internal/database/queries/*.sql
4. Generar código: sqlc generate
5. Usar en handlers: queries.GetTicketByID(ctx, ticketID)
```

---

## 12. DEVOPS Y DESPLIEGUE

> **NOTA:** El proyecto ya cuenta con archivos de configuración DevOps completos.
> Ver documentación detallada en: `MEJORES_PRACTICAS_DESPLIEGUE.md`

### 12.1 Archivos de Configuración Existentes

| Archivo | Descripción |
|---------|-------------|
| `docker-compose.yml` | Stack desarrollo: PostgreSQL 16, Valkey, NATS, PocketBase, PgAdmin |
| `docker-compose.prod.yml` | Configuración para producción |
| `.env.local.example` | Template de variables de entorno |
| `.dockerignore` | Archivos excluidos de Docker |
| `Makefile` | Comandos de automatización |
| `scripts/` | Scripts de setup, migraciones, etc. |

### 12.2 Stack de Infraestructura Local

```
┌─────────────────────────────────────────────────────────────┐
│                    DESARROLLO LOCAL                         │
├─────────────────────────────────────────────────────────────┤
│  docker-compose.yml                                         │
│  ┌───────────┐ ┌─────────┐ ┌─────────┐ ┌───────────┐       │
│  │PostgreSQL │ │ Valkey  │ │  NATS   │ │PocketBase │       │
│  │    16     │ │ (cache) │ │Jetstream│ │ (media)   │       │
│  │  :5432    │ │  :6379  │ │  :4222  │ │   :8090   │       │
│  └───────────┘ └─────────┘ └─────────┘ └───────────┘       │
│       │            │           │             │              │
│       └────────────┴───────────┴─────────────┘              │
│                    symtickets-network                       │
└─────────────────────────────────────────────────────────────┘
```

### 12.3 Comandos Principales

```bash
# Iniciar ambiente de desarrollo
docker-compose up -d

# Ver estado de servicios
docker-compose ps

# Ver logs
docker-compose logs -f

# Ejecutar migraciones
make db-migrate-up

# Generar código sqlc
make sqlc-generate

# Detener servicios
docker-compose down

# Limpiar volúmenes (reset completo)
docker-compose down -v
```

### 12.4 Acceso a Servicios Locales

| Servicio | URL/Puerto | Credenciales |
|----------|------------|--------------|
| **PostgreSQL** | `localhost:5432` | `symtickets` / `symtickets_dev_password` |
| **PgAdmin** | `http://localhost:5050` | `admin@symtickets.local` / `admin` |
| **PocketBase** | `http://localhost:8090` | Configurar en `/admin/` |
| **Valkey (Redis)** | `localhost:6379` | Sin password |
| **NATS** | `localhost:4222` | Sin auth |

### 12.5 Principios de Desarrollo → Producción

1. **Containerización desde el inicio** - Todo corre en Docker
2. **Variables de entorno** - Nunca hardcodear secretos
3. **Infraestructura como código** - docker-compose, scripts
4. **Health checks** - Endpoints `/health` y `/ready`
5. **Logging estructurado** - uber-go/zap con JSON
6. **CI/CD automatizado** - GitHub Actions (ver `.github/workflows/`)

### 12.6 Documentación Relacionada

| Documento | Contenido |
|-----------|-----------|
| `MEJORES_PRACTICAS_DESPLIEGUE.md` | Guía completa de DevOps |
| `DEPLOYMENT.md` | Instrucciones de despliegue |
| `GUIA_INICIO_RAPIDO.md` | Setup inicial del proyecto |
| `CHECKLIST_DESARROLLO_DESPLIEGUE.md` | Checklist de verificación |

---

*Documento generado: Enero 2026*
*Versión: 2.2 - Actualizado con sección DevOps y referencias a documentación existente*
