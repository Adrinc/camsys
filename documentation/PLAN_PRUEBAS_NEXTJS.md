# Plan de Pruebas - SymTickets CCTV (Next.js)

**Proyecto:** webcctv-next
**Versión:** 1.0
**Fecha:** 2026-03-28
**Stack:** Next.js 16, React 19, TypeScript 5.9, TanStack Query, Zustand, Zod v4, Recharts, react-konva, react-leaflet

---

## 1. Alcance

Este plan cubre las pruebas de **28 rutas**, **125 archivos TypeScript**, **5 Zustand stores**, **12 módulos de API**, **4 formularios con validación Zod**, **2 visualizaciones interactivas** (planos Konva, mapas Leaflet) y todos los componentes compartidos.

### Tipos de prueba

| Tipo | Herramienta | Carpeta | Objetivo |
|------|------------|---------|----------|
| **Unit** | Vitest + jsdom | `tests/unit/` | Stores, utils, hooks puros |
| **Componentes** | Vitest + Testing Library | `tests/components/` | Componentes aislados con mock data |
| **Integración** | Vitest + MSW | `tests/integration/` | Flujos con API mockeada |
| **E2E** | Playwright | `tests/e2e/` | Flujos completos en navegador |
| **Visual** | Playwright screenshots | `tests/e2e/` | Regresión visual de pantallas clave |

---

## 2. Matriz de Pruebas por Módulo

### 2.1 Autenticación (`/login`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| AUTH-01 | Renderiza formulario de login (email, password, botón) | E2E | Alta |
| AUTH-02 | Validación: email vacío muestra error "Correo electrónico inválido" | E2E | Alta |
| AUTH-03 | Validación: email sin @ muestra error | E2E | Alta |
| AUTH-04 | Validación: password < 4 caracteres muestra error "Mínimo 4 caracteres" | E2E | Alta |
| AUTH-05 | Login exitoso con 1 empresa → redirige a `/dashboard` | E2E | Alta |
| AUTH-06 | Login exitoso con N empresas → redirige a `/select-company` | E2E | Alta |
| AUTH-07 | Login fallido → toast error "Credenciales inválidas" | E2E | Alta |
| AUTH-08 | Botón muestra spinner durante login | Componente | Media |
| AUTH-09 | Icono ojo alterna visibilidad de contraseña | E2E | Media |
| AUTH-10 | Usuarios demo aparecen solo en `NODE_ENV=development` | E2E | Baja |
| AUTH-11 | Click en usuario demo rellena email y password | E2E | Baja |
| AUTH-12 | Token se guarda en cookie `auth_token` tras login | Unit | Alta |
| AUTH-13 | Cookie `company_id` se establece con primera empresa | Unit | Alta |
| AUTH-14 | Ruta `/dashboard` redirige a `/login` sin token (middleware) | E2E | Alta |
| AUTH-15 | Ruta `/login` redirige a `/dashboard` con token válido | E2E | Alta |

### 2.2 Logout y Sesión

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| SES-01 | Logout limpia cookies `auth_token`, `refresh_token`, `company_id` | Unit | Alta |
| SES-02 | Logout limpia stores `auth-storage`, `tenant-storage` de localStorage | Unit | Alta |
| SES-03 | Logout redirige a `/login` | E2E | Alta |
| SES-04 | 401 de API limpia tokens y redirige a `/login` | Integración | Alta |
| SES-05 | `checkAuth` sin token establece `isAuthenticated=false` | Unit | Alta |
| SES-06 | `checkAuth` con token válido llama a `/auth/me` y establece perfil | Integración | Alta |

### 2.3 Selector de Empresa (`/select-company`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| COMP-01 | Muestra todas las empresas disponibles con avatar y nombre | E2E | Alta |
| COMP-02 | Empresa actual tiene icono check verde | Componente | Media |
| COMP-03 | Click en empresa activa `switchCompany`, muestra spinner | Componente | Media |
| COMP-04 | Tras selección → redirige a `/dashboard` | E2E | Alta |
| COMP-05 | Theme (colores) se aplica al cambiar empresa | Integración | Media |
| COMP-06 | Menu se recarga al cambiar empresa | Integración | Media |
| COMP-07 | Cookie `company_id` se actualiza al cambiar | Unit | Alta |
| COMP-08 | Sin empresas muestra mensaje "No hay empresas disponibles" | Componente | Baja |

### 2.4 Layout Principal

#### 2.4.1 Sidebar

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| SB-01 | Sidebar renderiza con items de menú por defecto si API falla | Componente | Alta |
| SB-02 | Sidebar renderiza items del endpoint `/menu` si disponible | Integración | Alta |
| SB-03 | Item activo tiene estilo `bg-primary/10 text-primary` | Componente | Media |
| SB-04 | Botón colapsa sidebar a 64px; expande a 256px | E2E | Media |
| SB-05 | Sidebar colapsado muestra tooltips en hover | E2E | Media |
| SB-06 | Items con hijos se expanden/colapsan con chevron | E2E | Media |
| SB-07 | Items filtrados por permisos del usuario | Integración | Alta |
| SB-08 | Nombre de empresa aparece en sidebar expandido | Componente | Baja |
| SB-09 | Estado colapsado persiste en `sidebar-storage` (localStorage) | Unit | Media |

#### 2.4.2 Header

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| HD-01 | Muestra breadcrumb correcto según ruta actual | Componente | Media |
| HD-02 | Muestra nombre de empresa actual | Componente | Media |
| HD-03 | Botón "Cambiar" aparece solo con >1 empresa | Componente | Alta |
| HD-04 | Dropdown de usuario muestra nombre, email y rol | E2E | Media |
| HD-05 | Dropdown: "Configuración" navega a `/admin/settings` | E2E | Media |
| HD-06 | Dropdown: "Cerrar Sesión" ejecuta logout | E2E | Alta |
| HD-07 | Avatar muestra iniciales cuando no hay `avatar_url` | Componente | Baja |
| HD-08 | Avatar muestra imagen cuando hay `avatar_url` | Componente | Baja |

### 2.5 Sistema de Temas

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| TH-01 | 8 presets existen con colores hex válidos | Unit | Alta |
| TH-02 | `applyPreset("green")` cambia `primaryColor` a `#4CAF50` | Unit | Alta |
| TH-03 | `applyPreset` con ID inválido no cambia nada | Unit | Media |
| TH-04 | CSS variable `--primary` se actualiza al cambiar tema | Integración | Media |
| TH-05 | `setThemeMode("dark")` agrega clase `dark` al html | Unit | Media |
| TH-06 | `setThemeMode("light")` remueve clase `dark` | Unit | Media |
| TH-07 | `setThemeMode("system")` respeta `prefers-color-scheme` | Integración | Baja |
| TH-08 | Tema persiste en `theme-storage` (localStorage) | Unit | Media |
| TH-09 | Tema se re-aplica al recargar página (onRehydrate) | Integración | Media |

### 2.6 Dashboard (`/dashboard`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| DASH-01 | Renderiza 8 KPI cards con skeleton en carga | E2E | Alta |
| DASH-02 | KPI cards muestran valores del resumen de API | Integración | Alta |
| DASH-03 | Gráfica "Tendencia de Tickets" renderiza LineChart | Componente | Media |
| DASH-04 | Gráfica "Carga de Trabajo" renderiza BarChart | Componente | Media |
| DASH-05 | Sin datos de tendencia muestra "Sin datos de tendencia" | Componente | Media |
| DASH-06 | Sin datos de workload muestra "Sin datos de carga" | Componente | Media |
| DASH-07 | Formato moneda MXN correcto en "Ingresos del Mes" | Unit | Alta |
| DASH-08 | Porcentaje SLA muestra 1 decimal | Componente | Baja |

### 2.7 Tickets (`/tickets`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| TK-01 | Lista de tickets renderiza DataTable con columnas correctas | E2E | Alta |
| TK-02 | 4 stats cards muestran conteos (abiertos, urgentes, completados, en progreso) | Integración | Alta |
| TK-03 | Búsqueda filtra tickets por título | E2E | Alta |
| TK-04 | Click en número de ticket navega a `/tickets/[id]` | E2E | Alta |
| TK-05 | "Nuevo Ticket" navega a `/tickets/new` | E2E | Alta |
| TK-06 | Dropdown "Cambiar estado" abre diálogo con select de estados | E2E | Media |
| TK-07 | Cambio de estado envía mutación y muestra toast éxito | Integración | Alta |
| TK-08 | Paginación funciona: cambiar página, cambiar tamaño | E2E | Media |
| TK-09 | Ordenamiento por columna (click header) invierte orden | E2E | Media |
| TK-10 | Sin tickets muestra "Sin resultados" | Componente | Media |

### 2.8 Crear Ticket (`/tickets/new`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| TK-NEW-01 | Formulario renderiza campos: título, tipo, prioridad, descripción | E2E | Alta |
| TK-NEW-02 | Validación: título vacío muestra error "Título requerido" | E2E | Alta |
| TK-NEW-03 | Selects de tipo y prioridad muestran opciones correctas | Componente | Media |
| TK-NEW-04 | Submit exitoso crea ticket y redirige a `/tickets` | Integración | Alta |
| TK-NEW-05 | Submit fallido muestra toast error | Integración | Media |
| TK-NEW-06 | Botón "←" navega de vuelta a `/tickets` | E2E | Baja |

### 2.9 Detalle Ticket (`/tickets/[id]`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| TK-DET-01 | Muestra número de ticket, título, badges (tipo, prioridad, status, SLA) | Integración | Alta |
| TK-DET-02 | Sección descripción muestra texto o "Sin descripción" | Componente | Media |
| TK-DET-03 | Timeline muestra eventos con tipo, usuario, fecha relativa | Integración | Alta |
| TK-DET-04 | Timeline vacío muestra "Sin actividad registrada" | Componente | Media |
| TK-DET-05 | Lista de comentarios con nombre de usuario y fecha | Integración | Alta |
| TK-DET-06 | Badge "Interno" aparece en comentarios internos | Componente | Media |
| TK-DET-07 | Formulario de comentario: escribir texto y enviar | E2E | Alta |
| TK-DET-08 | Checkbox "Comentario interno" marca `is_internal=true` | E2E | Media |
| TK-DET-09 | Sidebar detalle muestra: cliente, sitio, asignado, fechas, SLA, póliza | Integración | Alta |
| TK-DET-10 | Skeleton loading mientras carga ticket | Componente | Media |
| TK-DET-11 | Ticket inexistente muestra "Ticket no encontrado" | E2E | Media |

### 2.10 Inventario (`/inventory`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| INV-01 | 4 stats cards: NVRs, Cámaras, Almacenamiento, Canales | Integración | Alta |
| INV-02 | Tabs "NVRs" y "Cámaras" cambian contenido | E2E | Alta |
| INV-03 | DataTable NVR muestra columnas: nombre, IP, sitio, marca, canales, storage, estado, fecha | Componente | Alta |
| INV-04 | DataTable Cámaras muestra columnas: nombre, tipo, IP, NVR, sitio, resolución, estado, fecha | Componente | Alta |
| INV-05 | "Nuevo NVR" abre diálogo con formulario completo (6 secciones) | E2E | Alta |
| INV-06 | Crear NVR: llenar nombre, IP, canales → submit → toast éxito | Integración | Alta |
| INV-07 | Editar NVR: diálogo precargado con datos existentes | Integración | Alta |
| INV-08 | Eliminar NVR: confirmación → toast éxito → fila desaparece | Integración | Alta |
| INV-09 | "Nueva Cámara" abre diálogo con formulario completo (5 secciones + conteo) | E2E | Alta |
| INV-10 | Crear cámara con tipo, IP, megapíxeles → submit → toast éxito | Integración | Alta |
| INV-11 | Editar cámara: datos precargados incluyendo checkboxes conteo | Integración | Media |
| INV-12 | Eliminar cámara: confirmación AlertDialog | Integración | Alta |
| INV-13 | Búsqueda filtra NVRs por nombre | E2E | Media |
| INV-14 | Búsqueda filtra cámaras por nombre | E2E | Media |
| INV-15 | Link "Importar" navega a `/inventory/import` | E2E | Baja |

### 2.11 Importación de Datos (`/inventory/import`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| IMP-01 | Stepper muestra 4 pasos: Upload, Mapeo, Revisar, Procesar | E2E | Alta |
| IMP-02 | Paso 1: Subir archivo .xlsx/.csv activa botón "Subir y Continuar" | E2E | Alta |
| IMP-03 | Paso 1: Sin archivo, botón "Subir y Continuar" deshabilitado | Componente | Media |
| IMP-04 | Paso 1: Campo nombre de batch se llena automáticamente con nombre de archivo | E2E | Media |
| IMP-05 | Paso 1: Select "Tabla Destino" cambia entre cámaras y NVRs | E2E | Media |
| IMP-06 | Paso 2: Botón "Análisis AI" llama a mutación aiAnalyze | Integración | Media |
| IMP-07 | Paso 3: Resumen muestra archivo, destino y batch | Componente | Media |
| IMP-08 | Paso 3: "Procesar Importación" inicia procesamiento | Integración | Alta |
| IMP-09 | Paso 4: Muestra icono éxito y botón "Nueva Importación" | Componente | Media |
| IMP-10 | Historial de batches en DataTable con columnas: nombre, tipo, destino, filas, estado, fecha | Integración | Alta |
| IMP-11 | Badge de estado batch usa colores: pending=amarillo, completed=verde, failed=rojo | Componente | Media |
| IMP-12 | Botón "←" navega de vuelta a `/inventory` | E2E | Baja |

### 2.12 Planos de Planta (`/floor-plans`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| FP-01 | Grid de sitios renderiza cards con nombre, dirección, conteo de cámaras | E2E | Media |
| FP-02 | Click en card navega a `/floor-plans/[siteId]` | E2E | Media |
| FP-03 | Sin sitios muestra empty state "No hay sitios con planos disponibles" | Componente | Baja |
| FP-04 | Loading muestra skeleton grid | Componente | Baja |

### 2.13 Visor de Plano (`/floor-plans/[siteId]`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| FPV-01 | Canvas Konva renderiza sin errores (dynamic import SSR-safe) | E2E | Alta |
| FPV-02 | Cámaras mock aparecen como puntos coloreados por estado | Componente | Media |
| FPV-03 | Conos de cobertura (Wedge) visibles cuando `showCoverage=true` | Componente | Media |
| FPV-04 | Zoom in/out con botones +/- cambia escala | E2E | Media |
| FPV-05 | Botón "Reset" restaura zoom a 100% | E2E | Media |
| FPV-06 | Scroll wheel hace zoom (0.3x a 3x) | E2E | Baja |
| FPV-07 | Drag/pan mueve el canvas | E2E | Baja |
| FPV-08 | Click en cámara dispara `onCameraClick` | Componente | Media |
| FPV-09 | Botón "Editar Plano" navega a `/floor-plans/[siteId]/edit` | E2E | Baja |

### 2.14 Mapa Geográfico (`/maps`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| MAP-01 | Mapa Leaflet renderiza sin errores (dynamic import SSR-safe) | E2E | Alta |
| MAP-02 | Tiles de OpenStreetMap cargan | E2E | Media |
| MAP-03 | Markers aparecen para sitios con coordenadas | Integración | Media |
| MAP-04 | Click en marker abre popup con nombre, dirección, conteo | E2E | Media |
| MAP-05 | Popup tiene link "Ver plano →" | E2E | Baja |
| MAP-06 | Texto "N sitios en mapa" muestra conteo correcto | Componente | Baja |
| MAP-07 | Skeleton mientras carga datos | Componente | Baja |

### 2.15 Pólizas (`/policies`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| POL-01 | DataTable muestra: # póliza, cliente, proveedor, tipo, estado, monto, fechas | Integración | Alta |
| POL-02 | Badge de estado usa colores: active=verde, expired=rojo, suspended=amarillo | Componente | Media |
| POL-03 | Formato moneda MXN en columna "Mensual" | Componente | Media |
| POL-04 | Eliminar póliza: confirmación → toast éxito | Integración | Alta |
| POL-05 | Búsqueda por número de póliza | E2E | Media |

### 2.16 SLA (`/sla`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| SLA-01 | DataTable muestra: nombre, descripción, prioridad, tiempo respuesta, tiempo resolución, activa | Integración | Alta |
| SLA-02 | Tiempo se muestra en formato "Xh" | Componente | Media |
| SLA-03 | Badge prioridad coincide con TICKET_PRIORITY labels | Componente | Media |
| SLA-04 | Eliminar política SLA con confirmación | Integración | Alta |

### 2.17 Admin - Usuarios (`/admin/users`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| USR-01 | DataTable muestra: avatar, nombre completo, email, roles (badges), estado, fecha | Integración | Alta |
| USR-02 | Avatar muestra iniciales cuando no hay imagen | Componente | Media |
| USR-03 | Roles como badges individuales por usuario | Componente | Media |
| USR-04 | Badge activo/inactivo para estado | Componente | Media |
| USR-05 | Eliminar usuario con confirmación muestra nombre completo | Integración | Alta |
| USR-06 | Búsqueda por nombre | E2E | Media |

### 2.18 Admin - Roles (`/admin/roles`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| ROL-01 | DataTable muestra: nombre con icono Shield, descripción, fecha | Integración | Alta |
| ROL-02 | Badge "Sistema" en roles de sistema | Componente | Media |
| ROL-03 | Botón "Permisos" navega a `/admin/roles/[id]/permissions` | E2E | Alta |
| ROL-04 | Eliminar deshabilitado para roles de sistema (`is_system=true`) | Componente | Alta |
| ROL-05 | Eliminar rol no-sistema con confirmación | Integración | Alta |

### 2.19 Admin - Permisos de Rol (`/admin/roles/[roleId]/permissions`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| PERM-01 | Permisos agrupados por módulo/categoría en cards separados | Integración | Alta |
| PERM-02 | Checkboxes marcados para permisos asignados al rol | Integración | Alta |
| PERM-03 | Marcar checkbox → llama `assignPermission` → sin error | Integración | Alta |
| PERM-04 | Desmarcar checkbox → llama `removePermission` → sin error | Integración | Alta |
| PERM-05 | Muestra código del permiso en monospace | Componente | Baja |
| PERM-06 | Loading muestra skeletons | Componente | Baja |
| PERM-07 | Botón "←" navega a `/admin/roles` | E2E | Baja |

### 2.20 Admin - Empresas (`/admin/tenants`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| TEN-01 | DataTable muestra: logo+nombre, código, email, plan, max users, activo | Integración | Alta |
| TEN-02 | Avatar usa `primary_color` como fondo del fallback | Componente | Media |
| TEN-03 | Badge del plan de suscripción | Componente | Media |
| TEN-04 | Eliminar empresa con confirmación | Integración | Alta |

### 2.21 Admin - Configuración (`/admin/settings`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| SET-01 | Settings agrupados por categoría en cards | Integración | Alta |
| SET-02 | Cada setting muestra key, descripción e input con valor actual | Componente | Alta |
| SET-03 | Botón guardar deshabilitado si valor no cambió | Componente | Alta |
| SET-04 | Editar valor y guardar → toast "X actualizado" | Integración | Alta |
| SET-05 | Sin settings muestra "No hay configuraciones definidas" | Componente | Media |

### 2.22 Storage Providers (`/storage/providers`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| STO-01 | DataTable: icono HardDrive, nombre, código, descripción, configs, activo, conectado | Integración | Alta |
| STO-02 | Badges "Conectado"/"Desconectado" para estado de conexión | Componente | Media |
| STO-03 | Eliminar proveedor con confirmación | Integración | Alta |

### 2.23 Modelos IA (`/ai-models`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| AI-01 | DataTable: icono Brain, nombre, proveedor/modelo, temperatura, tokens, activo, default | Integración | Alta |
| AI-02 | Badge "Default" en modelo predeterminado | Componente | Media |
| AI-03 | Eliminar modelo con confirmación | Integración | Alta |

### 2.24 Clientes (`/clients`)

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| CLI-01 | DataTable: nombre, email, teléfono, contacto | Integración | Alta |
| CLI-02 | Búsqueda por nombre de cliente | E2E | Media |

---

## 3. Pruebas de Componentes Compartidos

### 3.1 DataTable

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| DT-01 | Renderiza headers y filas con datos proporcionados | Componente | Alta |
| DT-02 | `isLoading=true` muestra spinner centrado | Componente | Alta |
| DT-03 | Data vacía muestra "Sin resultados" | Componente | Alta |
| DT-04 | Búsqueda filtra filas por `searchKey` | Componente | Alta |
| DT-05 | Sorting: click header alterna asc/desc/none | Componente | Alta |
| DT-06 | Paginación: botones primera/anterior/siguiente/última página | Componente | Alta |
| DT-07 | Paginación: select cambia pageSize (10/20/30/50/100) | Componente | Media |
| DT-08 | Conteo "N registro(s)" refleja filas filtradas | Componente | Media |
| DT-09 | Botón "Limpiar" resetea filtros de columna | Componente | Media |
| DT-10 | Slot `toolbar` renderiza contenido custom | Componente | Baja |

### 3.2 StatsCard

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| SC-01 | Muestra título, valor e icono con color | Componente | Alta |
| SC-02 | `isLoading=true` muestra Skeleton en lugar de valor | Componente | Alta |
| SC-03 | `description` se muestra debajo del valor | Componente | Media |
| SC-04 | `trend` positivo muestra texto verde con "+" | Componente | Media |
| SC-05 | `trend` negativo muestra texto rojo | Componente | Media |

### 3.3 EmptyState

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| ES-01 | Renderiza icono, título, descripción | Componente | Media |
| ES-02 | Slot `action` renderiza botón o link | Componente | Media |

### 3.4 Charts

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| CH-01 | TicketTrendChart: renderiza SVG con 2 líneas (opened, completed) | Componente | Media |
| CH-02 | TicketTrendChart: `isLoading` muestra Skeleton | Componente | Media |
| CH-03 | TicketTrendChart: data vacía muestra mensaje fallback | Componente | Media |
| CH-04 | WorkloadChart: renderiza SVG con 2 barras | Componente | Media |
| CH-05 | WorkloadChart: data vacía muestra mensaje fallback | Componente | Media |

---

## 4. Pruebas de Stores (Unit)

### 4.1 auth-store ✅ (38 tests existentes)

| ID | Caso de prueba | Estado |
|----|---------------|--------|
| AS-01 | Estado inicial: user=null, isAuthenticated=false | ✅ Existente |
| AS-02 | `setUser` actualiza user | ✅ Existente |
| AS-03 | `reset` limpia todo el estado | ✅ Existente |
| AS-04 | `updateAvatar` actualiza avatar_url del user | ✅ Existente |
| AS-05 | `updateAvatar` sin user no hace nada | ✅ Existente |

### 4.2 tenant-store ✅ (existente)

| ID | Caso de prueba | Estado |
|----|---------------|--------|
| TS-01 | Estado inicial vacío | ✅ Existente |
| TS-02 | `setCompanies` selecciona primera empresa | ✅ Existente |
| TS-03 | `syncFromUser` mantiene empresa actual si válida | ✅ Existente |
| TS-04 | `syncFromUser` resetea a primera si actual inválida | ✅ Existente |

### 4.3 theme-store ✅ (existente)

| ID | Caso de prueba | Estado |
|----|---------------|--------|
| THS-01 | 8 presets con colores hex válidos | ✅ Existente |
| THS-02 | `applyPreset` cambia colores | ✅ Existente |
| THS-03 | IDs de presets son únicos | ✅ Existente |

### 4.4 Utils ✅ (existente)

| ID | Caso de prueba | Estado |
|----|---------------|--------|
| UT-01 | `formatCurrency` con MXN | ✅ Existente |
| UT-02 | `formatBytes` de 0 a TB | ✅ Existente |
| UT-03 | `formatDate` ISO → dd/MM/yyyy | ✅ Existente |
| UT-04 | Constantes TICKET_STATUS, PRIORITY, etc. | ✅ Existente |

---

## 5. Pruebas de Error Handling

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| ERR-01 | Error boundary global renderiza con botón "Reintentar" | Componente | Alta |
| ERR-02 | Error boundary dashboard renderiza con "Ir al Dashboard" | Componente | Alta |
| ERR-03 | `/nonexistent` muestra página 404 con "Página no encontrada" | E2E | Alta |
| ERR-04 | API timeout muestra error en toast | Integración | Media |
| ERR-05 | API 500 muestra "Error del servidor" | Integración | Media |
| ERR-06 | API 403 muestra "No tienes permisos" | Integración | Media |

---

## 6. Pruebas de Permisos

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| PERM-R-01 | `hasPermission("*")` retorna true (super admin) | Unit | Alta |
| PERM-R-02 | `hasPermission("tickets.create")` con permiso asignado → true | Unit | Alta |
| PERM-R-03 | `hasPermission("tickets.create")` sin permiso → false | Unit | Alta |
| PERM-R-04 | `hasAnyPermission(["a", "b"])` retorna true si tiene al menos 1 | Unit | Alta |
| PERM-R-05 | `hasAllPermissions(["a", "b"])` retorna false si falta 1 | Unit | Alta |
| PERM-R-06 | `isSuperAdmin` true cuando role="super_admin" | Unit | Media |
| PERM-R-07 | Menu items con `requires_permission` se filtran correctamente | Integración | Alta |

---

## 7. Pruebas de Responsividad

| ID | Caso de prueba | Tipo | Prioridad |
|----|---------------|------|-----------|
| RES-01 | Dashboard: 4 columnas en lg, 2 en sm, 1 en xs | Visual | Media |
| RES-02 | Sidebar colapsado en pantallas < 768px | Visual | Media |
| RES-03 | DataTable con scroll horizontal en mobile | Visual | Media |
| RES-04 | Login card centrado en todas las resoluciones | Visual | Media |
| RES-05 | Header: nombre empresa oculto en mobile | Visual | Baja |
| RES-06 | Formularios NVR/Cámara: 2 cols → 1 col en mobile | Visual | Baja |

---

## 8. Plan de Ejecución

### Fase 1 — Unit tests (5 suites existentes + 3 nuevas)
1. ✅ `format.test.ts` — 10 tests
2. ✅ `constants.test.ts` — 12 tests
3. ✅ `auth-store.test.ts` — 5 tests
4. ✅ `tenant-store.test.ts` — 5 tests
5. ✅ `theme-store.test.ts` — 6 tests
6. 🔲 `permissions-hook.test.ts` — 7 tests (PERM-R-01 a 07)
7. 🔲 `sidebar-store.test.ts` — 3 tests (SB-09)
8. 🔲 `api-client.test.ts` — 4 tests (interceptors, error parsing)

### Fase 2 — Component tests (con Testing Library)
9. 🔲 `stats-card.test.tsx` — 5 tests (SC-01 a 05)
10. 🔲 `data-table.test.tsx` — 10 tests (DT-01 a 10)
11. 🔲 `empty-state.test.tsx` — 2 tests (ES-01, 02)
12. 🔲 `error-boundary.test.tsx` — 2 tests (ERR-01, 02)

### Fase 3 — Integration tests (con MSW)
13. 🔲 `auth-flow.test.tsx` — Login → fetch profile → set stores
14. 🔲 `company-switch.test.tsx` — Switch company → theme update → menu reload
15. 🔲 `tickets-crud.test.tsx` — List, create, change status, add comment
16. 🔲 `inventory-crud.test.tsx` — List NVRs/Cameras, create, edit, delete

### Fase 4 — E2E (Playwright)
17. ✅ `login.spec.ts` — 6 tests
18. ✅ `navigation.spec.ts` — 2 tests
19. 🔲 `dashboard.spec.ts` — DASH-01 a 06
20. 🔲 `tickets.spec.ts` — TK-01 a 10
21. 🔲 `inventory.spec.ts` — INV-01 a 15
22. 🔲 `admin.spec.ts` — USR-01, ROL-01 a 05

### Fase 5 — Visual regression (Playwright screenshots)
23. 🔲 Screenshots de login, dashboard, tickets list, inventory, floor plan viewer

---

## 9. Criterios de Aceptación

| Criterio | Umbral |
|----------|--------|
| Tests unitarios passing | 100% |
| Tests de componentes passing | 100% |
| Tests E2E passing | ≥ 95% |
| Cobertura de código (statements) | ≥ 70% |
| Cero errores TypeScript en build | 0 |
| Tiempo de build producción | < 60s |
| Lighthouse Performance score | ≥ 80 |
| Sin vulnerabilidades `pnpm audit` | 0 critical |

---

## 10. Resumen de Cobertura

| Módulo | Total casos | Unit | Componente | Integración | E2E |
|--------|------------|------|------------|-------------|-----|
| Auth + Sesión | 21 | 7 | 1 | 2 | 11 |
| Company Switcher | 8 | 2 | 3 | 2 | 1 |
| Layout (Sidebar+Header) | 17 | 1 | 5 | 2 | 9 |
| Theme | 9 | 6 | 0 | 3 | 0 |
| Dashboard | 8 | 1 | 4 | 1 | 2 |
| Tickets | 21 | 0 | 3 | 5 | 13 |
| Inventario | 15 | 0 | 0 | 5 | 10 |
| Importación | 12 | 0 | 3 | 2 | 7 |
| Planos | 13 | 0 | 3 | 0 | 10 |
| Mapas | 7 | 0 | 1 | 1 | 5 |
| Pólizas+SLA | 9 | 0 | 3 | 3 | 3 |
| Admin (Users/Roles/Tenants/Settings) | 23 | 0 | 4 | 8 | 11 |
| Storage+AI | 6 | 0 | 2 | 2 | 2 |
| Componentes compartidos | 22 | 0 | 22 | 0 | 0 |
| Error Handling | 6 | 0 | 2 | 2 | 2 |
| Permisos | 7 | 5 | 0 | 1 | 1 |
| Responsividad | 6 | 0 | 0 | 0 | 6 |
| **TOTAL** | **210** | **22** | **56** | **39** | **93** |
