# Sistema de Gestión de Pólizas CCTV - SymTickets

Sistema integral para la gestión de pólizas de servicios de soporte y mantenimiento para empresas que tienen sistemas de cámaras de seguridad (CCTV) en sus instalaciones.

## 📋 Descripción del Proyecto

Este sistema permite gestionar de manera integral:

- Contratación y administración de pólizas de mantenimiento
- Gestión de inventario de equipos CCTV
- Creación y seguimiento de tickets de atención (preventivos y no planeados)
- Facturación y cobranza
- Panel de administración web
- Aplicación móvil para clientes

## 🏗️ Arquitectura

El proyecto está dividido en tres componentes principales:

1. **Backend API** - Servidor REST API para toda la lógica de negocio
2. **Frontend Admin** - Panel web de administración
3. **Mobile App** - Aplicación móvil para clientes (iOS y Android)

## 📚 Documentación

- **[Análisis y Plan del Proyecto](./ANALISIS_Y_PLAN_PROYECTO.md)** - Análisis detallado, arquitectura tecnológica y plan de implementación
- **[Estructura del Proyecto](./ESTRUCTURA_PROYECTO.md)** - Estructura de directorios, convenciones y configuración
- **[Mejores Prácticas de Despliegue](./MEJORES_PRACTICAS_DESPLIEGUE.md)** - Configuración para desarrollo y despliegue en la nube
- **[Guía de Despliegue](./DEPLOYMENT.md)** - Instrucciones para desplegar en producción
- **[Guía de sqlc](./GUIA_SQLC.md)** - Uso de sqlc para generación de código type-safe
- **[Arquitectura Multi-Tenant](./ARQUITECTURA_MULTI_TENANT.md)** - Diseño e implementación multi-tenant
- **[Guía Multi-Tenant](./GUIA_MULTI_TENANT.md)** - Guía de uso del modelo multi-tenant

## 🛠️ Stack Tecnológico

### Backend API

- **Go (Golang)** + **Gin Framework**
- **PostgreSQL** (Base de datos)
- **sqlc** - Generación de código type-safe desde SQL
- **JWT** (Autenticación)
- **Swagger/OpenAPI** (Documentación)

**📋 Guía de sqlc**: Ver [GUIA_SQLC.md](./GUIA_SQLC.md)

### Frontend Web (Panel Admin)

- **Flutter Web**
- **Flutter Bloc + Provider** (Estado)
- **Go Router** (Navegación)
- **Dio** (HTTP Client)
- **FL Chart** (Gráficos)

### Mobile App

- **Flutter Mobile**
- **Flutter Bloc** (Estado)
- **Dio** (HTTP Client)
- **SharedPreferences** (Almacenamiento local)

## 📦 Módulos del Sistema

1. **Módulo de Autenticación** - Login, roles, permisos
2. **Módulo de Pólizas** - Contratación y gestión de pólizas
3. **Módulo de Inventario** - Gestión de equipos CCTV
4. **Módulo de Tickets** - Creación y seguimiento de tickets
5. **Módulo de Facturación** - Generación de facturas
6. **Módulo de Cobranza** - Gestión de pagos y adeudos
7. **Módulo de Mantenimientos** - Registro de mantenimientos preventivos y correctivos

## 🚀 Inicio Rápido

### Prerrequisitos

- Docker y Docker Compose (recomendado)
- Go 1.23+ (para desarrollo local sin Docker)
- Flutter 3.8+ (para frontend)
- Git

### Instalación con Docker (Recomendado)

```bash
# Infraestructura aislada de symticketscctv
docker compose up -d postgres valkey nats minio pgadmin backend

# Verificar estado
docker compose ps

# Ver logs del backend Go
docker compose logs -f backend
```

Puertos Docker recomendados para evitar conflictos con otros proyectos:

- Backend Go: `8087`
- PostgreSQL: `5437`
- Valkey: `6387`
- NATS: `4227`
- NATS Monitor: `8227`
- MinIO API: `9007`
- MinIO Console: `9008`
- PgAdmin: `5057`
- Next.js web opcional: `3017` con `docker compose --profile frontend up -d frontend`

### Arranque Local Rápido del Backend

Para pruebas locales del backend con PostgreSQL, MinIO, Valkey, NATS y PgAdmin en Docker:

```bash
./scripts/start-backend-local.sh --seed-demo
```

Si también quieres dejar configurado Claude para el tenant demo:

```bash
ANTHROPIC_API_KEY=tu_api_key_real ./scripts/start-backend-local.sh --seed-demo --bootstrap-claude
```

Credenciales demo:

```bash
email: admin@demo.com
password: Password123!
```

### Instalación Manual (Sin Docker)

```bash
# Backend (Go)
cd cattle_servermicro
go mod download

# Instalar sqlc
go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest

# Generar código
sqlc generate

# Configurar variables de entorno
cp .env.example .env
# Editar .env con tus credenciales

# Ejecutar migraciones
# (usar golang-migrate o psql directamente)

# Iniciar servidor
go run cmd/main.go
```

**Ver más detalles**: [MEJORES_PRACTICAS_DESPLIEGUE.md](./MEJORES_PRACTICAS_DESPLIEGUE.md)

## 📁 Estructura del Proyecto

```
symticketscctv/
├── cattle_servermicro/    # Backend API (Go + Gin)
│   ├── cmd/
│   ├── internal/
│   │   ├── handlers/      # Controladores HTTP
│   │   ├── services/      # Lógica de negocio
│   │   ├── repositories/  # Acceso a datos
│   │   ├── models/        # Modelos
│   │   └── middleware/    # Middleware
│   └── migrations/        # Migraciones SQL
├── webcattle_backend/     # Frontend Web (Flutter Web)
│   └── lib/
│       ├── core/          # Componentes base
│       └── features/      # Módulos de funcionalidad
├── appcattlemobile/       # App Móvil (Flutter Mobile)
│   └── lib/
│       ├── core/          # Componentes base
│       └── features/      # Módulos de funcionalidad
├── database/              # Scripts y migraciones de BD
└── documentation/         # Documentación del proyecto
```

Ver [ESTRUCTURA_PROYECTO.md](./ESTRUCTURA_PROYECTO.md) y [ANALISIS_SYSTEMCATTLE_REUTILIZACION.md](./ANALISIS_SYSTEMCATTLE_REUTILIZACION.md) para más detalles.

## 📅 Plan de Implementación

El proyecto se desarrollará en 5 fases:

1. **Fase 1: Fundación** (4-6 semanas) - Base del sistema y autenticación
2. **Fase 2: Módulos Core** (6-8 semanas) - Pólizas, inventario y tickets
3. **Fase 3: Facturación y Cobranza** (4-6 semanas) - Módulos financieros
4. **Fase 4: Aplicación Móvil** (6-8 semanas) - App para clientes
5. **Fase 5: Mejoras y Optimización** (4-6 semanas) - Pulido final

Ver [ANALISIS_Y_PLAN_PROYECTO.md](./ANALISIS_Y_PLAN_PROYECTO.md) para el plan completo.

## 🔐 Seguridad

- Autenticación JWT
- Encriptación de contraseñas (bcrypt)
- Validación de inputs
- Rate limiting
- CORS configurado
- HTTPS obligatorio en producción

## 🧪 Testing

```bash
# Backend
cd backend
npm test

# Frontend
cd frontend-admin
npm test

# Mobile
cd mobile-app
npm test
```

## 📝 Convenciones

- **Commits**: Seguir convención de commits convencionales
- **Código**: TypeScript estricto, ESLint, Prettier
- **Branches**: Git Flow (main, develop, feature/*, bugfix/*)

## 🤝 Contribución

1. Crear branch desde `develop`
2. Realizar cambios
3. Crear Pull Request
4. Revisión de código
5. Merge a `develop`

## 📄 Licencia

[Especificar licencia]

## 👥 Equipo

[Información del equipo]

## 📞 Contacto

[Información de contacto]

---

**Estado del Proyecto**: 🚧 En Planificación

**Última actualización**: Enero 2026
