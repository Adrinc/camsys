# Plan de Migración: Flutter Web → Next.js 15 + React + TypeScript

> **Proyecto:** SymTickets CCTV
> **Fecha:** 2026-03-28
> **Alcance:** Migración del frontend web (`webcctv_frontend/`) a Next.js 15
> **No se modifica:** Backend Go, App móvil Flutter, Base de datos, Infraestructura Docker

---

## Tabla de Contenidos

1. [Resumen Ejecutivo](#1-resumen-ejecutivo)
2. [Análisis del Estado Actual](#2-análisis-del-estado-actual)
3. [Stack Tecnológico Propuesto](#3-stack-tecnológico-propuesto)
4. [Arquitectura del Nuevo Frontend](#4-arquitectura-del-nuevo-frontend)
5. [Mapeo de Funcionalidades](#5-mapeo-de-funcionalidades)
6. [Contrato API (Sin Cambios)](#6-contrato-api-sin-cambios)
7. [Estructura del Proyecto Next.js](#7-estructura-del-proyecto-nextjs)
8. [Plan de Migración por Fases](#8-plan-de-migración-por-fases)
9. [Detalles de Implementación por Módulo](#9-detalles-de-implementación-por-módulo)
10. [Sistema de Planos Interactivos (Nuevo)](#10-sistema-de-planos-interactivos-nuevo)
11. [Mapas Geográficos (Nuevo)](#11-mapas-geográficos-nuevo)
12. [Configuración y Despliegue](#12-configuración-y-despliegue)
13. [Estrategia de Testing](#13-estrategia-de-testing)
14. [Riesgos y Mitigaciones](#14-riesgos-y-mitigaciones)
15. [Criterios de Aceptación](#15-criterios-de-aceptación)

---

## 1. Resumen Ejecutivo

### Motivación

Flutter Web renderiza mediante canvas/WebGL, lo que impide:
- Integración nativa con librerías JS de mapas (Leaflet, Mapbox GL)
- Manipulación de SVG interactivo para planos de planta
- Uso de canvas 2D avanzado (Konva.js, Fabric.js) para edición de planos
- Acceso al ecosistema completo de componentes web (D3.js, ECharts, etc.)
- Accesibilidad estándar web y SEO

### Decisión

Migrar **solo el frontend web** de Flutter a **Next.js 15 (App Router) + React 19 + TypeScript**, manteniendo el backend Go intacto.

### Beneficios Esperados

| Área | Antes (Flutter Web) | Después (Next.js) |
|------|---------------------|-------------------|
| Planos interactivos | No implementado | react-konva + Fabric.js |
| Mapas geográficos | Solo coords en BD | Leaflet/Mapbox GL interactivo |
| Gráficas | fl_chart (limitado) | Recharts / Apache ECharts |
| Tablas de datos | data_table_2 | TanStack Table (virtualización) |
| Renderizado | Canvas/WebGL (lento) | DOM nativo (rápido, accesible) |
| Ecosistema de librerías | ~200 paquetes web | ~2M+ paquetes npm |
| SEO / Accesibilidad | Limitado | Nativo |
| Bundle size | ~2-5MB (WASM) | ~200-500KB (optimizado) |

---

## 2. Análisis del Estado Actual

### 2.1 Frontend Flutter Web (`webcctv_frontend/`)

**~97 archivos Dart** organizados en Clean Architecture:

```
webcctv_frontend/lib/
├── core/
│   ├── config/          → AppConfig (baseUrl, serverUrl)
│   ├── di/              → GetIt (dependency injection)
│   ├── error/           → Failures model (dartz Either)
│   ├── guards/          → AuthGuard
│   ├── locale/          → LocaleProvider (es, en)
│   ├── models/          → Company, MenuModule
│   ├── network/         → ApiClient (Dio + interceptors)
│   ├── providers/       → TenantProvider, MenuProvider
│   ├── router/          → GoRouter config
│   ├── services/        → AuthSessionService, TenantService
│   ├── theme/           → ThemeProvider (8 presets, custom colors)
│   └── utils/           → TokenManager
├── features/
│   ├── auth/            → Login, JWT, session management
│   ├── configuration/   → Settings, users, roles, permissions, menu admin
│   ├── dashboard/       → Analytics, charts, KPIs
│   ├── inventory/       → NVRs, cámaras, import batch
│   ├── tickets/         → CRUD tickets, timeline, comments, SLA
│   ├── policies/        → Pólizas (stub)
│   ├── tenants/         → Admin multi-tenant
│   ├── storage/         → MinIO config
│   └── ai_models/       → Config modelos IA
└── layout/              → MainLayout (sidebar + header + content)
```

### 2.2 Dependencias Flutter Actuales

| Paquete | Versión | Equivalente Next.js |
|---------|---------|---------------------|
| flutter_bloc | ^9.1.1 | Zustand + TanStack Query |
| go_router | ^17.0.0 | Next.js App Router (built-in) |
| dio | ^5.4.0 | fetch nativo / ky |
| get_it | ^9.0.5 | No necesario (React Context / modules) |
| fl_chart | ^1.1.1 | Recharts / Apache ECharts |
| data_table_2 | ^2.5.15 | TanStack Table |
| provider | ^6.1.1 | React Context / Zustand |
| flutter_secure_storage | ^10.0.0 | httpOnly cookies / js-cookie |
| shared_preferences | ^2.2.2 | localStorage / cookies |
| file_picker | ^10.3.6 | `<input type="file">` nativo |
| csv / excel | ^6.0.0 / ^4.0.6 | SheetJS (xlsx) / Papa Parse |
| intl | ^0.20.2 | next-intl |
| dartz | ^0.10.1 | neverthrow / Result pattern |
| equatable | ^2.0.5 | No necesario (TS structural equality) |
| palette_generator | ^0.3.3 | colord / chroma-js |
| uuid | ^4.2.1 | crypto.randomUUID() nativo |

### 2.3 Rutas Actuales (GoRouter)

| Ruta | Página | Estado |
|------|--------|--------|
| `/login` | LoginPage | ✅ Implementado |
| `/dashboard` | DashboardPage | ✅ Implementado |
| `/tickets` | TicketsPage | ✅ Implementado |
| `/inventory` | InventoryPage | ✅ Implementado |
| `/inventory/import` | ImportPage | ✅ Implementado |
| `/policies` | PoliciesPage | ⚠️ Stub |
| `/sla/policies` | SlaPoliciesPage | ⚠️ Stub |
| `/clients` | Placeholder | 🚧 WIP |
| `/billing/invoices` | Placeholder | 🚧 WIP |
| `/billing/payments` | Placeholder | 🚧 WIP |
| `/reports/tickets` | Placeholder | 🚧 WIP |
| `/reports/financial` | Placeholder | 🚧 WIP |
| `/users` | Placeholder | 🚧 WIP |
| `/roles` | RolesPage | ✅ Implementado |
| `/roles/:roleId/permissions` | RolePermissionsPage | ✅ Implementado |
| `/configuration` | ConfigurationPage | ✅ Implementado |
| `/admin` | AdminPage | ✅ Implementado |
| `/tenants` | TenantsPage | ✅ Implementado |
| `/storage/providers` | StorageProvidersPage | ✅ Implementado |
| `/ai-models` | AIModelsPage | ✅ Implementado |
| `/select-company` | CompanySelector | ✅ Implementado |

### 2.4 Backend Go (Sin Cambios)

- **Framework:** Gin + SQLC + PostgreSQL 16 (pgvector)
- **Puerto:** 8080
- **Base path:** `/api/v1`
- **Auth:** JWT Bearer token
- **Multi-tenant:** Header `X-Company-ID` + RLS
- **Storage:** MinIO (S3-compatible)
- **Endpoints:** 100+ endpoints en 15 módulos
- **Swagger:** `/swagger/*any`

### 2.5 Base de Datos (Sin Cambios)

4 schemas, 44+ tablas:
- `public`: tenants
- `auth`: users, roles, permissions, sessions, user_roles, role_permissions
- `cctv`: clients, contacts, sites, areas, asset_types, assets, asset_history, tickets, comments, worklogs, policies, coverages, sla_definitions, preventive_maintenance
- `billing`: invoices, invoice_items, payments, payment_methods

**Datos relevantes para planos interactivos:**
- `cctv.sites`: tiene `latitude`, `longitude` (para mapas)
- `cctv.areas`: tiene `area_type`, `floor_number` (para planos por piso)
- `cctv.assets`: tiene `ip_address`, `location_description`, `specifications` (JSONB)

---

## 3. Stack Tecnológico Propuesto

### 3.1 Core

| Capa | Tecnología | Versión | Justificación |
|------|-----------|---------|---------------|
| Framework | **Next.js** | 15.x (App Router) | SSR, routing, middleware, API routes |
| Lenguaje | **TypeScript** | 5.x | Type safety, DX, refactoring |
| UI Library | **React** | 19.x | Ecosistema más grande, hooks |
| Styling | **Tailwind CSS** | 4.x | Utility-first, theming dinámico |
| UI Components | **shadcn/ui** | latest | Componentes accesibles, personalizables |

### 3.2 State Management & Data Fetching

| Capa | Tecnología | Reemplaza |
|------|-----------|-----------|
| Server State | **TanStack Query v5** | BLoC + Dio |
| Client State | **Zustand** | Provider / ChangeNotifier |
| Forms | **React Hook Form + Zod** | TextEditingController + manual |
| URL State | **nuqs** | GoRouter query params |

### 3.3 Visualización y Gráficos

| Capa | Tecnología | Justificación |
|------|-----------|---------------|
| Planos interactivos | **react-konva** | Canvas 2D, drag-and-drop de cámaras, zonas |
| Planos SVG | **Fabric.js** | Importar/exportar SVG de planos arquitectónicos |
| Mapas geográficos | **react-leaflet** + **Leaflet** | Mapas OSM, markers, clusters |
| Charts/Dashboard | **Recharts** | Gráficas de tickets, KPIs, trends |
| Diagramas de red | **React Flow** | Topología NVR → cámaras |
| Tablas de datos | **TanStack Table** | Sorting, filtering, virtualización |

### 3.4 Utilidades

| Capa | Tecnología | Reemplaza |
|------|-----------|-----------|
| HTTP Client | **ky** (wrapper de fetch) | Dio |
| i18n | **next-intl** | intl + LocaleProvider |
| Auth tokens | **cookies (httpOnly)** + **js-cookie** | FlutterSecureStorage |
| Date handling | **date-fns** | intl DateFormat |
| Excel/CSV | **SheetJS (xlsx)** + **Papa Parse** | csv + excel packages |
| Icons | **Lucide React** | cupertino_icons + Material |
| Toast/Notifications | **sonner** | SnackBar |
| File upload | **react-dropzone** | file_picker |

### 3.5 Dev & Quality

| Herramienta | Propósito |
|------------|-----------|
| **ESLint** + **Prettier** | Linting + formatting |
| **Vitest** | Unit testing |
| **Playwright** | E2E testing |
| **Testing Library** | Component testing |
| **Storybook** (opcional) | Documentación de componentes |

---

## 4. Arquitectura del Nuevo Frontend

### 4.1 Diagrama de Arquitectura

```
┌─────────────────────────────────────────────────────────┐
│                   Next.js 15 (App Router)                │
│                                                          │
│  ┌─────────────────────────────────────────────────────┐│
│  │                    app/ (Routes)                     ││
│  │  ┌──────────┬──────────┬──────────┬──────────────┐  ││
│  │  │ /login   │/dashboard│/inventory│ /floor-plans  │  ││
│  │  │          │          │          │   (NUEVO)     │  ││
│  │  ├──────────┼──────────┼──────────┼──────────────┤  ││
│  │  │/tickets  │/policies │ /config  │   /maps       │  ││
│  │  │          │          │          │   (NUEVO)     │  ││
│  │  └──────────┴──────────┴──────────┴──────────────┘  ││
│  └─────────────────────────────────────────────────────┘│
│                                                          │
│  ┌───────────────────┐  ┌───────────────────────────┐   │
│  │   State Layer      │  │    UI Components          │   │
│  │  ┌──────────────┐  │  │  ┌─────────────────────┐  │  │
│  │  │TanStack Query│  │  │  │  shadcn/ui          │  │  │
│  │  │ (API cache)  │  │  │  │  (forms, tables,    │  │  │
│  │  ├──────────────┤  │  │  │   dialogs, etc.)    │  │  │
│  │  │   Zustand    │  │  │  ├─────────────────────┤  │  │
│  │  │ (client UI)  │  │  │  │  react-konva        │  │  │
│  │  └──────────────┘  │  │  │  (floor plan editor)│  │  │
│  └───────────────────┘  │  ├─────────────────────┤  │  │
│                          │  │  react-leaflet      │  │  │
│  ┌───────────────────┐  │  │  (geographic maps)  │  │  │
│  │   API Layer        │  │  ├─────────────────────┤  │  │
│  │  ┌──────────────┐  │  │  │  Recharts           │  │  │
│  │  │  ky client   │  │  │  │  (charts/KPIs)     │  │  │
│  │  │ + interceptor│  │  │  └─────────────────────┘  │  │
│  │  │ (JWT, tenant)│  │  └───────────────────────────┘  │
│  │  └──────────────┘  │                                  │
│  └───────────────────┘                                   │
└─────────────────────┬───────────────────────────────────┘
                      │ HTTP (REST API, sin cambios)
┌─────────────────────┴───────────────────────────────────┐
│              Go Backend (Gin + SQLC)                      │
│    PostgreSQL 16 │ MinIO │ NATS │ Valkey                 │
└─────────────────────────────────────────────────────────┘
```

### 4.2 Patrón de Capas

```
app/                    → Rutas (pages), layouts, middleware
├── (auth)/             → Grupo: páginas públicas (login)
├── (dashboard)/        → Grupo: páginas protegidas con MainLayout
│   ├── dashboard/
│   ├── tickets/
│   ├── inventory/
│   ├── floor-plans/    → NUEVO
│   ├── maps/           → NUEVO
│   └── ...
├── api/                → API routes (si se necesitan proxies)
└── layout.tsx          → Root layout

lib/
├── api/                → Funciones de llamada a la API (typed)
│   ├── client.ts       → ky instance con interceptors
│   ├── auth.ts         → login, logout, me, refresh
│   ├── inventory.ts    → NVRs, cameras CRUD
│   ├── tickets.ts      → Tickets CRUD
│   └── ...
├── hooks/              → Custom hooks (useAuth, useTenant, etc.)
├── stores/             → Zustand stores (tenant, theme, menu)
├── types/              → TypeScript interfaces/types (API DTOs)
├── utils/              → Helpers (formatDate, cn, etc.)
└── i18n/               → Traducciones (es, en)

components/
├── ui/                 → shadcn/ui components
├── layout/             → MainLayout, Sidebar, Header
├── forms/              → Form components reutilizables
├── tables/             → DataTable genérico con TanStack
├── charts/             → Dashboard chart components
├── floor-plan/         → NUEVO: Editor de planos Konva
└── map/                → NUEVO: Componentes de mapa Leaflet
```

---

## 5. Mapeo de Funcionalidades

### 5.1 Funcionalidades Existentes (Migración 1:1)

| # | Módulo Flutter | Módulo Next.js | Complejidad |
|---|---------------|----------------|-------------|
| 1 | Auth (BLoC + TokenManager) | Auth (Zustand + cookies + middleware) | Media |
| 2 | Multi-tenancy (TenantProvider + X-Company-ID) | Tenant store (Zustand + interceptor ky) | Media |
| 3 | Theme system (8 presets + custom) | CSS variables + Tailwind + Zustand | Media |
| 4 | Layout (Sidebar + Header + Menu dinámico) | Server Component layout + client sidebar | Media |
| 5 | Dashboard (fl_chart KPIs) | Recharts + TanStack Query | Media |
| 6 | Inventory - NVRs (CRUD + DataTable) | TanStack Table + React Hook Form | Media |
| 7 | Inventory - Cameras (CRUD + DataTable) | TanStack Table + React Hook Form | Media |
| 8 | Inventory - Import (CSV/Excel batch) | SheetJS + Papa Parse + stepper UI | Alta |
| 9 | Tickets (CRUD + timeline + comments) | TanStack Query + detail page | Alta |
| 10 | Roles & Permissions (CRUD + assignment matrix) | shadcn/ui tables + checkboxes | Media |
| 11 | Configuration (tabs: settings, users, menu) | Tabbed layout + forms | Media |
| 12 | Tenants admin (CRUD) | Table + form + logo upload | Baja |
| 13 | Storage providers (CRUD) | Form + table | Baja |
| 14 | AI Models config (CRUD) | Form + table | Baja |
| 15 | Policies (stub) | Implementar completo | Alta |
| 16 | SLA Policies (stub) | Implementar completo | Media |
| 17 | i18n (es/en) | next-intl | Baja |
| 18 | Company selector | Dialog/dropdown | Baja |

### 5.2 Funcionalidades Nuevas (Post-Migración)

| # | Funcionalidad | Tecnología | Prioridad |
|---|--------------|-----------|-----------|
| 19 | Editor de planos de planta | react-konva | Alta |
| 20 | Visor de planos con cámaras posicionadas | react-konva (read-only) | Alta |
| 21 | Mapa geográfico de sitios | react-leaflet | Media |
| 22 | Topología de red (NVR → cámaras) | React Flow | Media |
| 23 | Heat map de incidencias | Leaflet heatmap plugin | Baja |
| 24 | Cobertura visual de cámaras (conos FOV) | react-konva overlays | Media |
| 25 | Dashboard mejorado (ECharts) | Apache ECharts | Baja |

---

## 6. Contrato API (Sin Cambios)

El backend Go se mantiene intacto. El nuevo frontend consumirá exactamente los mismos endpoints.

### 6.1 Autenticación

```
POST   /api/v1/auth/register          → Registro
POST   /api/v1/auth/login             → Login (retorna JWT + companies[])
POST   /api/v1/auth/logout            → Logout
GET    /api/v1/auth/me                → Perfil + companies + roles + permissions
POST   /api/v1/auth/refresh           → Refresh token
POST   /api/v1/auth/switch-company    → Cambiar tenant activo
PUT    /api/v1/auth/profile/language   → Cambiar idioma
```

### 6.2 Headers Requeridos

```
Authorization: Bearer <jwt_token>       → En todas las rutas protegidas
X-Company-ID: <uuid>                    → En todas las rutas (excepto auth)
Content-Type: application/json          → Para JSON bodies
Content-Type: multipart/form-data       → Para uploads
```

### 6.3 Módulos API

| Módulo | Base Path | Operaciones |
|--------|-----------|-------------|
| Tenants | `/api/v1/tenants` | CRUD + stats + logo upload + activate/deactivate |
| Users | `/api/v1/users` | CRUD + avatar + password + roles |
| Roles | `/api/v1/roles` | CRUD + permissions assignment |
| Permissions | `/api/v1/permissions` | CRUD |
| Settings | `/api/v1/settings` | Get/Update + theme |
| Menu | `/api/v1/menu` | Items CRUD + templates + reorder + bulk assign |
| Inventory NVRs | `/api/v1/inventory/nvrs` | CRUD + stats + licenses + cameras |
| Inventory Cameras | `/api/v1/inventory/cameras` | CRUD + stats + search + semantic search |
| Inventory Import | `/api/v1/inventory/import` | Batches CRUD + process + validate + AI analyze |
| Inventory Summary | `/api/v1/inventory/summary` | Executive summary |
| Tickets | `/api/v1/tickets` | CRUD + status change + assign + timeline + comments + stats + workload |
| Policies | `/api/v1/policies` | CRUD + assets |
| SLA | `/api/v1/sla/policies` | CRUD |
| Clients | `/api/v1/clients` | CRUD |
| Dashboard | `/api/v1/dashboard` | Summary + tickets/clients/policies/invoices/users/inventory stats + trends |
| Storage | `/api/v1/storage` | Providers + configurations + upload/download + stats |
| Intelligence | `/api/v1/intelligence` | Models CRUD + templates + analyses + usage + embeddings reindex |
| Files | `/api/v1/storage/files` | Upload + list + content + stats |

### 6.4 Modelo de Respuesta Estándar

```typescript
// Éxito
{ ...data }  // Objeto o array directo

// Error
{ "error": "descriptive message" }

// Status codes: 200, 201, 204, 400, 401, 403, 404, 500
```

### 6.5 Paginación

```
?limit=20&offset=0    → Parámetros de paginación estándar
```

---

## 7. Estructura del Proyecto Next.js

```
webcctv-next/
├── .env.local                          → Variables de entorno (API_URL, etc.)
├── .env.example                        → Template de variables
├── next.config.ts                      → Config Next.js (rewrites, images, etc.)
├── tailwind.config.ts                  → Config Tailwind + theme tokens
├── tsconfig.json                       → TypeScript config
├── package.json
│
├── public/
│   ├── locales/
│   │   ├── es/common.json              → Traducciones español
│   │   └── en/common.json              → Traducciones inglés
│   └── images/                         → Assets estáticos
│
├── src/
│   ├── app/
│   │   ├── layout.tsx                  → Root layout (providers, fonts)
│   │   ├── not-found.tsx               → 404 page
│   │   │
│   │   ├── (auth)/                     → Grupo: rutas públicas
│   │   │   ├── login/
│   │   │   │   └── page.tsx            → Login page
│   │   │   └── layout.tsx              → Auth layout (centrado, sin sidebar)
│   │   │
│   │   └── (dashboard)/               → Grupo: rutas protegidas
│   │       ├── layout.tsx              → MainLayout (sidebar + header)
│   │       ├── dashboard/
│   │       │   └── page.tsx            → Dashboard principal
│   │       ├── tickets/
│   │       │   ├── page.tsx            → Lista de tickets
│   │       │   ├── [id]/
│   │       │   │   └── page.tsx        → Detalle ticket
│   │       │   └── new/
│   │       │       └── page.tsx        → Crear ticket
│   │       ├── inventory/
│   │       │   ├── page.tsx            → Inventario (tabs NVR/Cameras)
│   │       │   └── import/
│   │       │       └── page.tsx        → Import batch
│   │       ├── floor-plans/            → NUEVO
│   │       │   ├── page.tsx            → Lista de sitios con planos
│   │       │   └── [siteId]/
│   │       │       ├── page.tsx        → Visor de plano
│   │       │       └── edit/
│   │       │           └── page.tsx    → Editor de plano
│   │       ├── maps/                   → NUEVO
│   │       │   └── page.tsx            → Mapa geográfico de sitios
│   │       ├── policies/
│   │       │   └── page.tsx            → Pólizas
│   │       ├── sla/
│   │       │   └── page.tsx            → SLA policies
│   │       ├── clients/
│   │       │   └── page.tsx            → Clientes
│   │       ├── billing/
│   │       │   ├── invoices/
│   │       │   │   └── page.tsx        → Facturas
│   │       │   └── payments/
│   │       │       └── page.tsx        → Pagos
│   │       ├── reports/
│   │       │   ├── tickets/
│   │       │   │   └── page.tsx        → Reportes tickets
│   │       │   └── financial/
│   │       │       └── page.tsx        → Reportes financieros
│   │       ├── admin/
│   │       │   ├── page.tsx            → Admin dashboard
│   │       │   ├── users/
│   │       │   │   └── page.tsx        → Gestión usuarios
│   │       │   ├── roles/
│   │       │   │   ├── page.tsx        → Gestión roles
│   │       │   │   └── [roleId]/
│   │       │   │       └── permissions/
│   │       │   │           └── page.tsx → Permisos por rol
│   │       │   ├── tenants/
│   │       │   │   └── page.tsx        → Gestión tenants
│   │       │   └── settings/
│   │       │       └── page.tsx        → Configuración
│   │       ├── storage/
│   │       │   └── providers/
│   │       │       └── page.tsx        → Storage providers
│   │       ├── ai-models/
│   │       │   └── page.tsx            → Modelos IA
│   │       └── select-company/
│   │           └── page.tsx            → Selector de empresa
│   │
│   ├── components/
│   │   ├── ui/                         → shadcn/ui (button, dialog, input, etc.)
│   │   ├── layout/
│   │   │   ├── main-layout.tsx         → Layout principal
│   │   │   ├── sidebar.tsx             → Sidebar con menú dinámico
│   │   │   ├── header.tsx              → Header con búsqueda y perfil
│   │   │   └── company-switcher.tsx    → Selector de empresa
│   │   ├── data-table/
│   │   │   ├── data-table.tsx          → Componente genérico TanStack Table
│   │   │   ├── data-table-toolbar.tsx  → Filtros y búsqueda
│   │   │   └── data-table-pagination.tsx → Paginación
│   │   ├── charts/
│   │   │   ├── ticket-trend-chart.tsx  → Gráfica tendencia tickets
│   │   │   ├── stats-card.tsx          → Card de estadística
│   │   │   └── workload-chart.tsx      → Carga de trabajo técnicos
│   │   ├── floor-plan/                 → NUEVO
│   │   │   ├── floor-plan-editor.tsx   → Editor Konva completo
│   │   │   ├── floor-plan-viewer.tsx   → Visor read-only
│   │   │   ├── camera-icon.tsx         → Icono de cámara draggable
│   │   │   ├── coverage-cone.tsx       → Cono de cobertura visual
│   │   │   ├── area-zone.tsx           → Zona de área (polígono)
│   │   │   └── floor-selector.tsx      → Selector de piso
│   │   └── map/                        → NUEVO
│   │       ├── sites-map.tsx           → Mapa con sitios
│   │       ├── site-marker.tsx         → Marker personalizado
│   │       └── camera-cluster.tsx      → Cluster de cámaras
│   │
│   ├── lib/
│   │   ├── api/
│   │   │   ├── client.ts              → ky instance + interceptors (JWT, X-Company-ID)
│   │   │   ├── auth.ts                → Funciones auth API
│   │   │   ├── tenants.ts             → Funciones tenants API
│   │   │   ├── users.ts               → Funciones users API
│   │   │   ├── roles.ts               → Funciones roles API
│   │   │   ├── inventory.ts           → Funciones inventory API
│   │   │   ├── tickets.ts             → Funciones tickets API
│   │   │   ├── policies.ts            → Funciones policies API
│   │   │   ├── dashboard.ts           → Funciones dashboard API
│   │   │   ├── storage.ts             → Funciones storage API
│   │   │   ├── intelligence.ts        → Funciones AI API
│   │   │   ├── menu.ts                → Funciones menu API
│   │   │   └── settings.ts            → Funciones settings API
│   │   │
│   │   ├── hooks/
│   │   │   ├── use-auth.ts            → Hook de autenticación
│   │   │   ├── use-tenant.ts          → Hook de tenant activo
│   │   │   ├── use-permissions.ts     → Hook de permisos del usuario
│   │   │   └── queries/               → TanStack Query hooks por módulo
│   │   │       ├── use-tickets.ts
│   │   │       ├── use-inventory.ts
│   │   │       ├── use-dashboard.ts
│   │   │       └── ...
│   │   │
│   │   ├── stores/
│   │   │   ├── auth-store.ts          → Zustand: user, token, isAuthenticated
│   │   │   ├── tenant-store.ts        → Zustand: currentCompany, companies[]
│   │   │   ├── theme-store.ts         → Zustand: colors, font, darkMode
│   │   │   ├── menu-store.ts          → Zustand: menuItems, activeRoute
│   │   │   └── sidebar-store.ts       → Zustand: isCollapsed
│   │   │
│   │   ├── types/
│   │   │   ├── auth.ts                → User, LoginRequest, AuthResponse
│   │   │   ├── tenant.ts              → Company, TenantSettings
│   │   │   ├── inventory.ts           → NvrServer, Camera, ImportBatch
│   │   │   ├── ticket.ts              → Ticket, TicketDetail, Timeline, Comment
│   │   │   ├── policy.ts              → Policy, PolicyAsset, Coverage
│   │   │   ├── sla.ts                 → SlaPolicy
│   │   │   ├── menu.ts                → MenuItem, MenuTemplate
│   │   │   ├── dashboard.ts           → Stats, Trends, Workload
│   │   │   ├── storage.ts             → StorageProvider, StorageConfig, File
│   │   │   ├── intelligence.ts        → AIModel, PromptTemplate, Analysis
│   │   │   ├── role.ts                → Role, Permission
│   │   │   └── common.ts              → PaginatedResponse, ApiError
│   │   │
│   │   ├── utils/
│   │   │   ├── cn.ts                  → Tailwind class merger (clsx + twMerge)
│   │   │   ├── format.ts              → Formateo de fechas, moneda, números
│   │   │   └── constants.ts           → Constantes (status labels, colors, etc.)
│   │   │
│   │   └── i18n/
│   │       ├── config.ts              → next-intl config
│   │       └── request.ts             → getRequestConfig
│   │
│   └── middleware.ts                   → Auth guard + redirect logic
│
├── messages/
│   ├── es.json                         → Traducciones español
│   └── en.json                         → Traducciones inglés
│
└── tests/
    ├── unit/                           → Vitest unit tests
    ├── integration/                    → Component tests
    └── e2e/                            → Playwright E2E tests
```

---

## 8. Plan de Migración por Fases

### Fase 0: Setup del Proyecto (1 semana)

**Objetivo:** Scaffolding completo, configuración base, sin funcionalidad.

| Tarea | Detalle |
|-------|---------|
| Crear proyecto Next.js 15 | `npx create-next-app@latest webcctv-next --typescript --tailwind --app --src-dir` |
| Instalar dependencias | shadcn/ui, TanStack Query, Zustand, ky, next-intl, zod, react-hook-form |
| Configurar shadcn/ui | `npx shadcn@latest init` + components base |
| Configurar ky client | Interceptors para JWT y X-Company-ID |
| Configurar Zustand stores | auth-store, tenant-store, theme-store |
| Configurar next-intl | Traducciones es/en |
| Configurar middleware | Auth guard, redirect logic |
| Configurar variables de entorno | `.env.local` con `NEXT_PUBLIC_API_URL` |
| Configurar ESLint + Prettier | Reglas del proyecto |
| Configurar Vitest | Setup para testing |
| Definir tipos TypeScript | Todas las interfaces de API |

**Entregable:** Proyecto que compila, con login funcional contra el backend.

---

### Fase 1: Core + Auth + Layout (1-2 semanas)

**Objetivo:** Infraestructura de app funcional con auth y navegación.

| Tarea | Detalle |
|-------|---------|
| **Login page** | Form con React Hook Form + Zod, llamada a `/auth/login` |
| **Auth store** | JWT en cookie, user data en Zustand, refresh token |
| **Auth middleware** | Next.js middleware para proteger rutas |
| **Tenant store** | Sync de companies desde `/auth/me`, switch company |
| **API client** | ky instance con interceptors (Bearer token, X-Company-ID, 401 handling) |
| **Main Layout** | Sidebar colapsable + Header con perfil |
| **Menu dinámico** | Fetch de `/menu`, renderizar jerárquico |
| **Theme system** | CSS variables dinámicas, 8 presets, sync con tenant branding |
| **Company switcher** | Dialog para cambiar empresa activa |
| **i18n** | next-intl con es/en, sync con perfil de usuario |
| **Auth guard** | Redirect `/login` si no autenticado, redirect `/dashboard` si ya logueado |

**Entregable:** App con login, layout completo, navegación entre secciones vacías.

---

### Fase 2: Dashboard + Tablas Base (1-2 semanas)

**Objetivo:** Dashboard funcional y componente de tabla reutilizable.

| Tarea | Detalle |
|-------|---------|
| **DataTable genérico** | TanStack Table wrapper con sorting, filtering, paginación |
| **Dashboard page** | Cards de KPIs (tickets, cámaras, NVRs, clientes) |
| **Ticket trend chart** | Recharts line chart (tendencia de tickets por día) |
| **Workload chart** | Recharts bar chart (carga de trabajo por técnico) |
| **Stats cards** | Componentes reutilizables para métricas |
| **Tenant selector** | Para super admin: filtrar dashboard por tenant |

**Entregable:** Dashboard con datos reales del backend, charts interactivos.

---

### Fase 3: Inventario (2 semanas)

**Objetivo:** CRUD completo de NVRs y cámaras + import.

| Tarea | Detalle |
|-------|---------|
| **NVR list** | DataTable con filtros (status, site), acciones (edit, delete) |
| **NVR form** | Dialog/page con React Hook Form + Zod (todos los campos) |
| **Camera list** | DataTable con filtros (type, NVR, status), acciones |
| **Camera form** | Dialog/page con React Hook Form + Zod |
| **Camera search** | Búsqueda textual + semántica |
| **Inventory stats** | Cards con resumen ejecutivo |
| **Import page** | Stepper: Upload → Mapeo columnas → Validación → Procesamiento |
| **Import: upload** | react-dropzone para Excel/CSV |
| **Import: column mapping** | UI para mapear columnas del archivo a campos |
| **Import: AI analysis** | Llamada a `/import/assistant/analyze` para sugerencia automática |
| **Import: batch list** | DataTable de batches con status y progreso |

**Entregable:** Inventario completo con import funcional.

---

### Fase 4: Tickets (2 semanas)

**Objetivo:** Gestión completa de tickets con timeline.

| Tarea | Detalle |
|-------|---------|
| **Ticket list** | DataTable con filtros (status, priority, type, SLA, technician) |
| **Ticket detail** | Page con información completa + tabs |
| **Ticket timeline** | Componente visual de timeline (status changes, comments) |
| **Ticket comments** | Lista de comentarios + formulario para agregar |
| **Create ticket** | Dialog/page con form completo |
| **Status change** | Dialog con selector de status + razón |
| **Assign technician** | Dialog con lista de técnicos + workload |
| **Ticket stats** | Dashboard de tickets (por status, prioridad, tipo) |
| **SLA indicators** | Badges visuales de estado SLA (en tiempo, en riesgo, vencido) |

**Entregable:** Tickets completamente funcionales.

---

### Fase 5: Configuración + Admin (1-2 semanas)

**Objetivo:** Todas las pantallas de administración.

| Tarea | Detalle |
|-------|---------|
| **Configuration page** | Tabs: Settings, Users, Menu Admin |
| **System settings** | Form de configuración general del tenant |
| **User management** | DataTable + CRUD + avatar upload + role assignment |
| **Role management** | DataTable + CRUD + permission matrix |
| **Permission assignment** | Checkbox grid (permisos × roles) |
| **Menu admin** | Drag-and-drop reorder + toggle visibility + templates |
| **Tenant management** | DataTable + CRUD + logo upload + activate/deactivate |
| **Storage providers** | DataTable + form para configurar MinIO/S3 |
| **AI Models config** | DataTable + form para configurar modelos |
| **Admin dashboard** | Métricas de super admin (tenants, users, usage) |

**Entregable:** Toda la administración funcional.

---

### Fase 6: Pólizas + SLA + Facturación (1-2 semanas)

**Objetivo:** Módulos que estaban stub/WIP en Flutter.

| Tarea | Detalle |
|-------|---------|
| **Policies list** | DataTable con filtros (status, client, vendor) |
| **Policy form** | Form completo (número, cliente, cobertura, fechas, montos) |
| **Policy assets** | Asociar cámaras/NVRs a una póliza |
| **SLA policies** | DataTable + CRUD (prioridad, tiempos respuesta/resolución) |
| **Clients** | DataTable + CRUD |
| **Invoices** (si API lo soporta) | Lista de facturas |
| **Payments** (si API lo soporta) | Lista de pagos |

**Entregable:** Módulos de negocio completamente funcionales.

---

### Fase 7: Planos Interactivos - NUEVO (2-3 semanas)

**Objetivo:** Editor y visor de planos de planta con cámaras posicionadas.

Ver detalle completo en [Sección 10](#10-sistema-de-planos-interactivos-nuevo).

| Tarea | Detalle |
|-------|---------|
| **Floor plan list** | Lista de sitios con planos disponibles |
| **Floor plan upload** | Upload de imagen/SVG de plano de planta |
| **Floor plan viewer** | Visor Konva con zoom, pan, capas por piso |
| **Camera placement** | Drag-and-drop de iconos de cámara sobre el plano |
| **Coverage cones** | Visualización de ángulo de cobertura por cámara |
| **Area zones** | Polígonos para delimitar áreas |
| **Floor selector** | Tabs o dropdown para cambiar entre pisos |
| **Export** | Exportar plano como imagen PNG/PDF |
| **Save/Load** | Persistir posiciones de cámaras vía API |

**Entregable:** Editor de planos funcional con cámaras posicionadas.

**Nota:** Requiere nuevo endpoint en el backend para guardar posiciones de cámaras en el plano (coordenadas X,Y relativas al plano). Sugerencia: campo JSONB `floor_plan_position` en `cctv.assets` o tabla nueva `cctv.floor_plan_placements`.

---

### Fase 8: Mapas Geográficos - NUEVO (1-2 semanas)

**Objetivo:** Vista de mapa con todos los sitios y drill-down.

Ver detalle completo en [Sección 11](#11-mapas-geográficos-nuevo).

| Tarea | Detalle |
|-------|---------|
| **Sites map** | Mapa Leaflet con markers por cada sitio |
| **Marker popups** | Info del sitio + resumen cámaras + link a plano |
| **Clustering** | Agrupar sitios cercanos |
| **Filters** | Filtrar por cliente, status, tipo de sitio |
| **Drill-down** | Click en sitio → ir al plano interactivo |
| **Heat map** (opcional) | Densidad de incidentes por zona geográfica |

**Entregable:** Vista geográfica de toda la infraestructura CCTV.

---

### Fase 9: Polish + Testing + Despliegue (1-2 semanas)

| Tarea | Detalle |
|-------|---------|
| **Responsive design** | Verificar todas las páginas en diferentes resoluciones |
| **Error handling** | Error boundaries, toast notifications, loading states |
| **Empty states** | UI para listas vacías, sin datos, sin permisos |
| **Keyboard shortcuts** | Navegación rápida |
| **Performance** | Lazy loading de rutas, optimización de re-renders |
| **E2E tests** | Playwright: login flow, CRUD tickets, CRUD inventory |
| **Unit tests** | Vitest: stores, utils, hooks |
| **Docker config** | Dockerfile para Next.js, integrar en docker-compose |
| **CI/CD** | GitHub Actions o similar |
| **Documentación** | README, guía de desarrollo |

---

## 9. Detalles de Implementación por Módulo

### 9.1 API Client (`lib/api/client.ts`)

```typescript
// Concepto del API client con ky
import ky from 'ky';

const api = ky.create({
  prefixUrl: process.env.NEXT_PUBLIC_API_URL, // http://127.0.0.1:8080/api/v1
  timeout: 30000,
  hooks: {
    beforeRequest: [
      (request) => {
        // Inyectar JWT
        const token = getAuthToken(); // de cookie
        if (token) request.headers.set('Authorization', `Bearer ${token}`);

        // Inyectar tenant
        const companyId = getTenantId(); // de Zustand o cookie
        if (companyId) request.headers.set('X-Company-ID', companyId);
      }
    ],
    afterResponse: [
      async (_request, _options, response) => {
        if (response.status === 401) {
          // Intentar refresh o redirect a login
          clearAuth();
          window.location.href = '/login';
        }
      }
    ]
  }
});
```

### 9.2 Auth Store (`lib/stores/auth-store.ts`)

```typescript
// Concepto del auth store con Zustand
interface AuthState {
  user: User | null;
  companies: Company[];
  isAuthenticated: boolean;
  isLoading: boolean;

  login: (email: string, password: string) => Promise<void>;
  logout: () => Promise<void>;
  checkAuth: () => Promise<void>;
  fetchProfile: () => Promise<void>;
}
```

### 9.3 Tenant Store (`lib/stores/tenant-store.ts`)

```typescript
// Concepto del tenant store
interface TenantState {
  currentCompany: Company | null;
  availableCompanies: Company[];

  setCompanies: (companies: Company[]) => void;
  switchCompany: (companyId: string) => void;
  syncFromUser: (user: User) => void;
}
```

### 9.4 Theme System

El sistema de themes se implementa con CSS variables dinámicas:

```typescript
// Concepto: aplicar theme del tenant como CSS variables
function applyTheme(company: Company) {
  const root = document.documentElement;
  root.style.setProperty('--primary', company.primaryColor);
  root.style.setProperty('--secondary', company.secondaryColor);
  root.style.setProperty('--tertiary', company.tertiaryColor);
}
```

Tailwind consume estas variables:
```css
/* globals.css */
@layer base {
  :root {
    --primary: 220 90% 56%;    /* default blue */
    --secondary: 150 60% 50%;
    /* ... */
  }
}
```

### 9.5 Auth Middleware (`middleware.ts`)

```typescript
// Concepto del middleware Next.js
import { NextResponse } from 'next/server';
import type { NextRequest } from 'next/server';

export function middleware(request: NextRequest) {
  const token = request.cookies.get('auth_token')?.value;
  const isAuthPage = request.nextUrl.pathname.startsWith('/login');

  if (!token && !isAuthPage) {
    return NextResponse.redirect(new URL('/login', request.url));
  }
  if (token && isAuthPage) {
    return NextResponse.redirect(new URL('/dashboard', request.url));
  }
  return NextResponse.next();
}

export const config = {
  matcher: ['/((?!api|_next/static|_next/image|favicon.ico).*)'],
};
```

### 9.6 TanStack Query Pattern

```typescript
// Ejemplo: hook para tickets
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { ticketsApi } from '@/lib/api/tickets';

export function useTickets(filters?: TicketFilters) {
  return useQuery({
    queryKey: ['tickets', filters],
    queryFn: () => ticketsApi.list(filters),
  });
}

export function useCreateTicket() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: ticketsApi.create,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['tickets'] });
    },
  });
}
```

---

## 10. Sistema de Planos Interactivos (Nuevo)

### 10.1 Concepto

Un editor visual donde el usuario puede:
1. Subir la imagen/SVG del plano de planta de un sitio
2. Posicionar cámaras sobre el plano arrastrándolas
3. Definir zonas/áreas como polígonos
4. Visualizar conos de cobertura de las cámaras
5. Navegar entre pisos del edificio
6. Ver información de cada cámara al hacer click

### 10.2 Componentes react-konva

```
<Stage>                          → Canvas principal (zoom, pan)
  <Layer name="background">      → Imagen del plano
    <Image />                    → Plano de planta (PNG/JPG/SVG)
  </Layer>
  <Layer name="areas">           → Zonas del edificio
    <Line />                     → Polígono de cada área (fill semitransparente)
    <Text />                     → Nombre del área
  </Layer>
  <Layer name="coverage">        → Conos de cobertura
    <Wedge />                    → Cono FOV de cada cámara
  </Layer>
  <Layer name="cameras">         → Iconos de cámaras
    <Group draggable>            → Grupo draggable por cámara
      <Circle />                 → Icono base
      <Text />                   → Nombre/código
    </Group>
  </Layer>
  <Layer name="annotations">     → Anotaciones del usuario
    <Text />, <Arrow />
  </Layer>
</Stage>
```

### 10.3 Datos Necesarios del Backend

**Datos existentes que se aprovechan:**
- `cctv.sites` → plano base (necesita campo para URL de imagen del plano)
- `cctv.areas` → zonas del edificio (floor_number, area_type)
- `cctv.assets` → cámaras con tipo, IP, status
- `cctv.assets.specifications` (JSONB) → puede almacenar ángulo FOV, dirección

**Campos nuevos sugeridos (requiere migración de BD):**

```sql
-- Opción A: campo JSONB en sites para el plano
ALTER TABLE cctv.sites ADD COLUMN floor_plans JSONB DEFAULT '[]';
-- Estructura: [{ "floor": 1, "image_url": "...", "width": 1200, "height": 800 }]

-- Opción B: tabla nueva para posiciones de cámaras en planos
CREATE TABLE cctv.floor_plan_placements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES public.tenants(id),
    site_id UUID NOT NULL REFERENCES cctv.sites(id),
    asset_id UUID NOT NULL REFERENCES cctv.assets(id),
    floor_number INTEGER NOT NULL DEFAULT 1,
    x_position FLOAT NOT NULL,        -- posición X relativa (0-1)
    y_position FLOAT NOT NULL,        -- posición Y relativa (0-1)
    rotation FLOAT DEFAULT 0,          -- ángulo de rotación
    fov_angle FLOAT DEFAULT 90,        -- ángulo de visión (grados)
    fov_distance FLOAT DEFAULT 100,    -- distancia de visión (pixels)
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(site_id, asset_id, floor_number)
);
```

### 10.4 Flujo de Usuario

```
1. Ir a /floor-plans
2. Ver lista de sitios (con thumbnail del plano si existe)
3. Click en un sitio → /floor-plans/[siteId]
   a. Si no hay plano → mostrar botón "Subir plano"
   b. Si hay plano → mostrar visor con cámaras posicionadas
4. Click "Editar" → /floor-plans/[siteId]/edit
   a. Modo editor: drag-and-drop de cámaras
   b. Panel lateral: lista de cámaras no posicionadas
   c. Click en cámara del panel → se agrega al plano
   d. Drag en canvas → mover cámara
   e. Click derecho → opciones (rotar, eliminar, info)
   f. Guardar → POST posiciones al backend
5. Selector de piso → cambiar entre floor_number
```

---

## 11. Mapas Geográficos (Nuevo)

### 11.1 Componentes react-leaflet

```
<MapContainer center={[defaultLat, defaultLng]} zoom={5}>
  <TileLayer url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png" />
  <MarkerClusterGroup>
    {sites.map(site => (
      <Marker position={[site.latitude, site.longitude]}>
        <Popup>
          <SiteInfoCard site={site} />
          <Link href={`/floor-plans/${site.id}`}>Ver plano</Link>
        </Popup>
      </Marker>
    ))}
  </MarkerClusterGroup>
</MapContainer>
```

### 11.2 Datos Existentes

La tabla `cctv.sites` ya tiene `latitude` y `longitude`. Solo se necesita un endpoint que retorne sitios con sus coordenadas (el endpoint de clients/sites ya lo hace).

### 11.3 Funcionalidades

- **Markers por sitio** con color según status (activo/inactivo)
- **Clustering** automático al hacer zoom out
- **Popup** con info del sitio: nombre, dirección, # cámaras, # NVRs
- **Filtros** por cliente, tipo de sitio, status
- **Drill-down** click → navegar al plano interactivo del sitio
- **Heat map** (opcional) de tickets por zona geográfica

---

## 12. Configuración y Despliegue

### 12.1 Variables de Entorno

```env
# .env.local
NEXT_PUBLIC_API_URL=http://127.0.0.1:8080/api/v1
NEXT_PUBLIC_APP_NAME=SymTickets CCTV
NEXT_PUBLIC_DEFAULT_LOCALE=es
NEXT_PUBLIC_MAPBOX_TOKEN=pk.xxx          # Solo si se usa Mapbox en vez de OSM
```

### 12.2 Dockerfile

```dockerfile
FROM node:20-alpine AS builder
WORKDIR /app
COPY package.json pnpm-lock.yaml ./
RUN corepack enable && pnpm install --frozen-lockfile
COPY . .
RUN pnpm build

FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public
EXPOSE 3000
CMD ["node", "server.js"]
```

### 12.3 Docker Compose (agregar al existente)

```yaml
# Agregar a docker-compose.yml
services:
  frontend:
    build:
      context: ./webcctv-next
      dockerfile: Dockerfile
    ports:
      - "3000:3000"
    environment:
      - NEXT_PUBLIC_API_URL=http://backend:8080/api/v1
    depends_on:
      - backend
    networks:
      - symtickets-network
```

### 12.4 Next.js Config

```typescript
// next.config.ts
const nextConfig = {
  output: 'standalone',
  images: {
    remotePatterns: [
      { protocol: 'http', hostname: 'localhost', port: '9000' },  // MinIO
      { protocol: 'http', hostname: 'minio', port: '9000' },
    ],
  },
  // Proxy API calls en desarrollo
  async rewrites() {
    return [
      {
        source: '/api/v1/:path*',
        destination: 'http://127.0.0.1:8080/api/v1/:path*',
      },
    ];
  },
};
```

---

## 13. Estrategia de Testing

### 13.1 Unit Tests (Vitest)

| Qué testear | Ejemplo |
|-------------|---------|
| Zustand stores | auth-store: login sets user, logout clears state |
| Utils | format.ts: formatDate, formatCurrency |
| API functions | Mock ky, verify request params |
| Type guards | isNvrServer, isCamera |

### 13.2 Component Tests (Testing Library)

| Qué testear | Ejemplo |
|-------------|---------|
| DataTable | Renderiza columnas, sorting funciona |
| Login form | Validación, submit, error display |
| Company switcher | Muestra companies, switch funciona |
| Floor plan viewer | Canvas renderiza, zoom funciona |

### 13.3 E2E Tests (Playwright)

| Flujo | Steps |
|-------|-------|
| Login | Navegar a /login → llenar form → submit → redirect a /dashboard |
| CRUD Ticket | Login → crear ticket → verificar en lista → editar → eliminar |
| Inventory import | Login → subir Excel → mapear columnas → procesar → verificar |
| Floor plan | Login → ir a plano → posicionar cámara → guardar → recargar → verificar |

---

## 14. Riesgos y Mitigaciones

| Riesgo | Impacto | Probabilidad | Mitigación |
|--------|---------|-------------|------------|
| API response format inconsistente (snake_case vs camelCase) | Medio | Alta | Crear transformadores en el API client para normalizar |
| Campos nuevos para planos requieren migración de BD | Medio | Segura | Planificar migración 011 antes de Fase 7 |
| Performance con muchas cámaras en canvas Konva | Medio | Media | Virtualización, LOD (level of detail), clustering |
| Tokens en cookies vs localStorage | Bajo | Baja | Usar httpOnly cookies para seguridad; js-cookie solo para UI state |
| CORS issues con Next.js dev server | Bajo | Media | Usar rewrites en next.config.ts para proxy |
| Leaflet SSR crash (window undefined) | Bajo | Segura | Dynamic import con `ssr: false` |
| Bundle size con todas las librerías gráficas | Medio | Media | Code splitting, lazy loading por ruta |
| Pérdida de funcionalidad durante migración | Alto | Media | Migrar por fases, mantener Flutter activo hasta validación completa |

---

## 15. Criterios de Aceptación

### Por Fase

**Fase 0-1 (Core):**
- [ ] Login funcional contra backend Go
- [ ] Layout con sidebar dinámico desde `/menu`
- [ ] Cambio de empresa funcional
- [ ] Theme sync con branding del tenant
- [ ] i18n español/inglés funcional
- [ ] Redirect automático si no autenticado

**Fase 2 (Dashboard):**
- [ ] KPIs muestran datos reales
- [ ] Charts de tendencia interactivos
- [ ] Filtro por tenant (super admin)

**Fase 3 (Inventario):**
- [ ] CRUD completo NVRs con filtros
- [ ] CRUD completo cámaras con búsqueda
- [ ] Import desde Excel/CSV con mapeo de columnas
- [ ] AI analysis de archivos de importación

**Fase 4 (Tickets):**
- [ ] CRUD completo tickets
- [ ] Timeline visual funcional
- [ ] Comentarios (internos y públicos)
- [ ] Cambio de status con validación
- [ ] Asignación de técnico
- [ ] Indicadores SLA visuales

**Fase 5 (Admin):**
- [ ] CRUD usuarios con avatar
- [ ] CRUD roles con matrix de permisos
- [ ] Administración de menú con drag-and-drop
- [ ] CRUD tenants con logo
- [ ] Configuración storage y AI models

**Fase 6 (Negocio):**
- [ ] CRUD pólizas con assets asociados
- [ ] CRUD SLA policies
- [ ] CRUD clientes

**Fase 7 (Planos):**
- [ ] Subir imagen de plano de planta
- [ ] Posicionar cámaras arrastrando sobre el plano
- [ ] Visualizar conos de cobertura
- [ ] Navegar entre pisos
- [ ] Guardar y cargar posiciones
- [ ] Exportar como imagen

**Fase 8 (Mapas):**
- [ ] Mapa con todos los sitios posicionados
- [ ] Clustering de sitios
- [ ] Popup con información del sitio
- [ ] Navegación a plano interactivo desde el mapa

**Fase 9 (Polish):**
- [ ] Responsive en desktop (1024px+)
- [ ] Loading states en todas las páginas
- [ ] Error handling con mensajes claros
- [ ] Tests E2E principales passing

### Criterio Global de Migración Completa

La migración se considera completa cuando:
1. Todas las funcionalidades de Flutter Web están replicadas en Next.js
2. Las funcionalidades nuevas (planos, mapas) están operativas
3. El frontend Flutter Web puede ser retirado
4. La app móvil Flutter sigue funcionando sin cambios
5. El backend Go sigue funcionando sin cambios

---

## Resumen de Timeline Estimado

| Fase | Duración | Acumulado |
|------|----------|-----------|
| 0: Setup | 1 semana | 1 semana |
| 1: Core + Auth + Layout | 1-2 semanas | 2-3 semanas |
| 2: Dashboard + Tablas | 1-2 semanas | 3-5 semanas |
| 3: Inventario | 2 semanas | 5-7 semanas |
| 4: Tickets | 2 semanas | 7-9 semanas |
| 5: Configuración + Admin | 1-2 semanas | 8-11 semanas |
| 6: Pólizas + SLA | 1-2 semanas | 9-13 semanas |
| 7: Planos Interactivos | 2-3 semanas | 11-16 semanas |
| 8: Mapas Geográficos | 1-2 semanas | 12-18 semanas |
| 9: Polish + Testing | 1-2 semanas | 13-20 semanas |

**Estimación total: 13-20 semanas (3-5 meses)**

> **Nota:** Las funcionalidades nuevas (planos y mapas) requieren una migración de base de datos (nueva tabla o campos) y posiblemente nuevos endpoints en el backend Go.
