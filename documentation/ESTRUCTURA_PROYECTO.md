# Estructura del Proyecto - Sistema de Gestión de Pólizas CCTV

## Estructura de Directorios (Basada en SystemCattle)

```
symticketscctv/
├── cattle_servermicro/         # Backend API (Go + Gin)
│   ├── cmd/
│   │   └── main.go             # Punto de entrada
│   ├── internal/
│   │   ├── config/             # Configuración
│   │   │   └── config.go
│   │   ├── database/           # Conexión a BD
│   │   │   └── database.go
│   │   ├── handlers/           # Controladores HTTP
│   │   │   ├── auth_handler.go
│   │   │   ├── role_handler.go
│   │   │   ├── permission_handler.go
│   │   │   ├── system_config_handler.go
│   │   │   ├── menu_handler.go
│   │   │   ├── policy_handler.go      # Nuevo
│   │   │   ├── ticket_handler.go      # Nuevo
│   │   │   ├── invoice_handler.go     # Nuevo
│   │   │   ├── payment_handler.go     # Nuevo
│   │   │   └── equipment_handler.go   # Nuevo
│   │   ├── services/           # Lógica de negocio
│   │   │   ├── auth_service.go
│   │   │   ├── system_config_service.go
│   │   │   ├── menu_service.go
│   │   │   ├── policy_service.go      # Nuevo
│   │   │   ├── ticket_service.go      # Nuevo
│   │   │   └── ...
│   │   ├── repositories/       # Acceso a datos
│   │   │   ├── auth_repository.go
│   │   │   ├── system_config_repository.go
│   │   │   ├── policy_repository.go    # Nuevo
│   │   │   └── ...
│   │   ├── models/             # Modelos de datos
│   │   │   ├── common.go
│   │   │   ├── policy.go              # Nuevo
│   │   │   ├── ticket.go              # Nuevo
│   │   │   └── ...
│   │   ├── middleware/         # Middleware
│   │   │   ├── auth.go
│   │   │   ├── cors.go
│   │   │   └── logging.go
│   │   ├── router/             # Configuración de rutas
│   │   │   └── router.go
│   │   └── interfaces/         # Interfaces
│   │       └── storage_adapter.go
│   ├── migrations/             # Migraciones SQL
│   │   ├── 001_create_auth_schemas.sql  # Reutilizado
│   │   ├── 002_create_cctv_schema.sql  # Nuevo
│   │   └── ...
│   ├── docs/                   # Documentación Swagger
│   ├── go.mod
│   ├── go.sum
│   └── README.md
│
├── webcattle_backend/          # Frontend Web (Flutter Web)
│   ├── lib/
│   │   ├── core/               # Componentes base
│   │   │   ├── auth/           # Autenticación (reutilizado)
│   │   │   ├── theme/          # Temas (reutilizado)
│   │   │   ├── network/        # Cliente HTTP (reutilizado)
│   │   │   ├── guards/         # Guards de rutas (reutilizado)
│   │   │   └── utils/          # Utilidades (reutilizado)
│   │   ├── features/           # Módulos de funcionalidad
│   │   │   ├── auth/           # Reutilizado de SystemCattle
│   │   │   ├── configuration/  # Reutilizado de SystemCattle
│   │   │   ├── policies/       # Nuevo módulo
│   │   │   │   ├── data/
│   │   │   │   ├── domain/
│   │   │   │   └── presentation/
│   │   │   ├── tickets/        # Nuevo módulo
│   │   │   ├── invoices/       # Nuevo módulo
│   │   │   ├── payments/       # Nuevo módulo
│   │   │   └── equipment/      # Nuevo módulo
│   │   ├── routes/             # Configuración de rutas
│   │   │   └── app_router.dart
│   │   └── main.dart
│   ├── pubspec.yaml
│   └── README.md
│
├── appcattlemobile/            # App Móvil (Flutter Mobile)
│   ├── lib/
│   │   ├── core/               # Componentes base (compartidos)
│   │   │   ├── auth/           # Reutilizado
│   │   │   ├── network/        # Reutilizado
│   │   │   └── utils/          # Reutilizado
│   │   ├── features/           # Módulos de funcionalidad
│   │   │   ├── auth/           # Reutilizado
│   │   │   ├── inventory/      # Nuevo módulo
│   │   │   │   ├── data/
│   │   │   │   ├── domain/
│   │   │   │   └── presentation/
│   │   │   ├── tickets/        # Nuevo módulo
│   │   │   └── profile/        # Reutilizado
│   │   └── main.dart
│   ├── android/
│   ├── ios/
│   ├── pubspec.yaml
│   └── README.md
│
├── shared/                     # Código compartido (opcional)
│   ├── types/                  # Types compartidos
│   └── constants/              # Constantes compartidas
│
├── documentation/              # Documentación del proyecto
│   ├── api/                    # Documentación de API
│   ├── database/               # Diagramas de BD
│   └── user-guides/            # Manuales de usuario
│
├── docker/                     # Configuración Docker
│   ├── Dockerfile.backend
│   ├── Dockerfile.frontend
│   └── docker-compose.yml
│
├── scripts/                    # Scripts de utilidad
│   ├── setup.sh
│   ├── migrate.sh
│   └── seed.sh
│
├── .gitignore
├── README.md
└── ANALISIS_Y_PLAN_PROYECTO.md
```

## Convenciones de Nomenclatura

### Backend (Go)

- **Archivos**: snake_case (ej: `auth_handler.go`)
- **Paquetes**: lowercase (ej: `package handlers`)
- **Structs**: PascalCase (ej: `User`, `AuthHandler`)
- **Funciones/Métodos**: PascalCase si es público, camelCase si es privado (ej: `GetUser`, `validateToken`)
- **Variables**: camelCase (ej: `userID`, `authService`)
- **Constantes**: UPPER_SNAKE_CASE (ej: `MAX_RETRY_ATTEMPTS`)
- **Interfaces**: PascalCase con sufijo `er` si es comportamiento (ej: `StorageAdapter`)

### Frontend (Flutter/Dart)

- **Archivos**: snake_case (ej: `auth_handler.dart`)
- **Clases**: PascalCase (ej: `AuthHandler`, `UserList`)
- **Variables/Funciones**: camelCase (ej: `getUserById`, `userService`)
- **Constantes**: UPPER_SNAKE_CASE (ej: `MAX_RETRY_ATTEMPTS`)
- **Widgets**: PascalCase (ej: `UserListWidget`)

### Base de Datos

- **Tablas**: snake_case plural (ej: `users`, `ticket_comments`)
- **Columnas**: snake_case (ej: `created_at`, `user_id`)
- **Índices**: `idx_<tabla>_<columna>` (ej: `idx_users_email`)

## Estructura de Módulos Backend (Go)

Cada módulo sigue esta estructura (basada en SystemCattle):

```
module_name/
├── handlers/
│   └── module_handler.go      # Controlador HTTP (endpoints)
├── services/
│   └── module_service.go      # Lógica de negocio
├── repositories/
│   └── module_repository.go   # Acceso a datos
└── models/
    └── module.go              # Modelos de datos (structs)
```

**Ejemplo de Handler:**

```go
package handlers

type ModuleHandler struct {
    service *services.ModuleService
}

func NewModuleHandler(service *services.ModuleService) *ModuleHandler {
    return &ModuleHandler{service: service}
}

func (h *ModuleHandler) GetModule(ctx *gin.Context) {
    // Implementación
}
```

**Ejemplo de Service:**

```go
package services

type ModuleService struct {
    repo *repositories.ModuleRepository
}

func NewModuleService(repo *repositories.ModuleRepository) *ModuleService {
    return &ModuleService{repo: repo}
}
```

**Ejemplo de Repository:**

```go
package repositories

type ModuleRepository struct {
    db *sql.DB
}

func NewModuleRepository(db *sql.DB) *ModuleRepository {
    return &ModuleRepository{db: db}
}
```

## Estructura de Features Frontend (Flutter)

Cada feature sigue la arquitectura Clean Architecture (basada en SystemCattle):

```
feature_name/
├── data/
│   ├── datasources/           # Fuentes de datos (API, local)
│   │   ├── feature_remote_datasource.dart
│   │   └── feature_local_datasource.dart
│   ├── models/                # Modelos de datos
│   │   └── feature_model.dart
│   └── repositories/
│       └── feature_repository_impl.dart
├── domain/
│   ├── entities/              # Entidades de dominio
│   │   └── feature_entity.dart
│   ├── repositories/          # Interfaces de repositorios
│   │   └── feature_repository.dart
│   └── usecases/              # Casos de uso
│       └── get_feature_usecase.dart
└── presentation/
    ├── bloc/                  # State management (BLoC)
    │   ├── feature_event.dart
    │   ├── feature_state.dart
    │   └── feature_bloc.dart
    └── pages/                 # Pantallas
        └── feature_page.dart
```

## Variables de Entorno

### Backend (Go) - .env

```env
# Database
DB_HOST=localhost
DB_PORT=5432
DB_USER=postgres
DB_PASSWORD=password
DB_NAME=symticketscctv
DB_SSLMODE=disable

# Auth Database (puede ser la misma o diferente)
AUTH_DB_NAME=asimilados_dbase

# JWT
JWT_SECRET=your-secret-key-here-min-32-chars
JWT_EXPIRES_IN=24h

# Server
SERVER_HOST=0.0.0.0
SERVER_PORT=8080
GIN_MODE=release

# CORS
CORS_ALLOWED_ORIGINS=http://localhost:3000,http://localhost:8080

# PocketBase (para multimedia)
POCKETBASE_BASE_URL=http://localhost:8090
POCKETBASE_EMAIL=admin@example.com
POCKETBASE_PASSWORD=password

# Storage (opcional - MinIO/S3)
STORAGE_TYPE=pocketbase
# O si usas MinIO/S3:
# STORAGE_TYPE=s3
# AWS_ACCESS_KEY_ID=your-access-key
# AWS_SECRET_ACCESS_KEY=your-secret-key
# AWS_REGION=us-east-1
# AWS_S3_BUCKET=your-bucket-name
```

### Frontend Web (Flutter) - lib/core/config/app_config.dart

```dart
class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080/api/v1',
  );
  
  static const String appName = 'SymTickets CCTV';
}
```

### Mobile App (Flutter) - lib/core/config/app_config.dart

```dart
class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080/api/v1',
  );
  
  static const String apiBaseUrlProduction = String.fromEnvironment(
    'API_BASE_URL_PRODUCTION',
    defaultValue: 'https://api.symticketscctv.com/api/v1',
  );
}
```

## Scripts y Comandos Recomendados

### Backend (Go)

```bash
# Desarrollo
go run cmd/main.go

# Build
go build -o bin/server cmd/main.go

# Tests
go test ./...

# Tests con coverage
go test -cover ./...

# Linting (golangci-lint)
golangci-lint run

# Migraciones (manual con psql)
psql -U postgres -d symticketscctv -f migrations/001_create_auth_schemas.sql
```

### Frontend Web (Flutter)

```bash
# Desarrollo
flutter run -d chrome

# Build web
flutter build web

# Tests
flutter test

# Análisis de código
flutter analyze

# Formateo
flutter format lib/
```

### Mobile App (Flutter)

```bash
# Desarrollo Android
flutter run -d android

# Desarrollo iOS
flutter run -d ios

# Build Android
flutter build apk

# Build iOS
flutter build ios

# Tests
flutter test
```

## Configuración de Git

### .gitignore

```
# Dependencies
node_modules/
package-lock.json
yarn.lock

# Environment variables
.env
.env.local
.env.*.local

# Build outputs
dist/
build/
*.log

# IDE
.vscode/
.idea/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# Database
*.db
*.sqlite

# Uploads
uploads/
temp/

# Mobile
*.apk
*.aab
*.ipa
ios/Pods/
android/app/build/
android/.gradle/
```

## Flujo de Trabajo Git

1. **main/master**: Código de producción
2. **develop**: Código de desarrollo
3. **feature/**: Features nuevas
4. **bugfix/**: Corrección de bugs
5. **hotfix/**: Correcciones urgentes

### Convención de Commits

```
feat: agregar módulo de tickets
fix: corregir error en autenticación
docs: actualizar documentación
style: formatear código
refactor: refactorizar servicio de usuarios
test: agregar tests para módulo de pólizas
chore: actualizar dependencias
```

## Próximos Pasos para Inicialización

1. Crear repositorio Git
2. Inicializar proyectos backend, frontend y mobile
3. Configurar base de datos
4. Configurar variables de entorno
5. Crear primer módulo (autenticación)
6. Configurar CI/CD básico
