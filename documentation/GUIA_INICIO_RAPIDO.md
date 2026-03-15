# 🚀 Guía de Inicio Rápido - SyMTickets CCTV

**Versión:** 1.0  
**Fecha:** 8 de enero de 2026  
**Estado:** Listo para desarrollo

---

## ⚡ 5 Pasos para Iniciar

### 1️⃣ Clonar y Preparar Repositorio

```bash
# Crear estructura base
mkdir -p ~/projects/symtickets
cd ~/projects/symtickets

# Inicializar repositorio
git init
git config user.name "Your Name"
git config user.email "your@email.com"
```

### 2️⃣ Setup Backend (Go)

```bash
# Crear módulo Go
go mod init symtickets
go mod tidy

# Instalar dependencias principales
go get github.com/gin-gonic/gin
go get github.com/lib/pq
go get github.com/golang-jwt/jwt/v4
go get github.com/swaggo/gin-swagger

# Crear estructura
mkdir -p cmd/main internal/{handlers,services,repositories,models,middleware,database}
```

### 3️⃣ Setup Flutter Mobile

```bash
# Crear proyecto Flutter
flutter create symtickets_mobile --org com.symtickets

cd symtickets_mobile
flutter pub add dio get_it bloc flutter_bloc intl
flutter pub get
```

### 4️⃣ Setup Flutter Web

```bash
# Crear proyecto Flutter Web
flutter create symtickets_web --org com.symtickets -t web

cd symtickets_web
flutter pub add dio get_it bloc flutter_bloc intl
flutter pub get
```

### 5️⃣ Setup Base de Datos

```bash
# Crear carpeta de migraciones
mkdir -p database/migrations

# Crear archivo de conexión
cat > database/init.sql << 'SQL'
-- Crear schemas
CREATE SCHEMA IF NOT EXISTS public;
CREATE SCHEMA IF NOT EXISTS auth;
CREATE SCHEMA IF NOT EXISTS policies;
CREATE SCHEMA IF NOT EXISTS tickets;
CREATE SCHEMA IF NOT EXISTS billing;

-- Inicializar tablas base
-- (Ver ARQUITECTURA_TECNICA.md para DDL completo)
SQL
```

---

## 📊 Estructura de Carpetas Recomendada

```text
symtickets/
├── backend/                     # Go backend
│   ├── cmd/
│   │   └── main.go
│   ├── internal/
│   │   ├── handlers/
│   │   ├── services/
│   │   ├── repositories/
│   │   ├── models/
│   │   ├── middleware/
│   │   └── database/
│   ├── docs/                    # Swagger
│   ├── go.mod
│   ├── go.sum
│   ├── Dockerfile
│   └── docker-compose.yml
│
├── mobile/                      # Flutter Mobile
│   ├── lib/
│   │   ├── core/
│   │   │   ├── constants/
│   │   │   ├── theme/
│   │   │   ├── utils/
│   │   │   ├── widgets/
│   │   │   └── network/
│   │   ├── features/
│   │   │   ├── auth/
│   │   │   ├── tickets/
│   │   │   ├── inventory/
│   │   │   └── settings/
│   │   ├── injection_container.dart
│   │   └── main.dart
│   ├── pubspec.yaml
│   ├── android/
│   └── ios/
│
├── web/                        # Flutter Web
│   ├── lib/
│   │   ├── core/
│   │   ├── features/
│   │   ├── layout/
│   │   ├── routes/
│   │   └── main.dart
│   ├── web/
│   ├── pubspec.yaml
│   └── assets/
│
├── database/                    # SQL migrations
│   ├── migrations/
│   │   ├── 001_init.sql
│   │   ├── 002_auth.sql
│   │   └── ...
│   └── seeds/
│
├── docs/                        # Documentación
│   ├── ANALISIS_PROYECTO.md
│   ├── STACK_TECNOLOGICO_ACTUALIZADO.md
│   ├── ARQUITECTURA_TECNICA.md
│   └── ...
│
├── .gitignore
├── docker-compose.yml          # Stack local completo
└── README.md
```

---

## 🔧 Configuración del Entorno Local

### Requerimientos

- **Go:** 1.21+
- **Flutter:** 3.13+
- **PostgreSQL:** 16+
- **Docker:** 24+
- **Git:** 2.40+

### Variables de Entorno

```bash
# Crear .env.local en backend/
cat > backend/.env.local << 'ENV'
# Database
DB_HOST=localhost
DB_PORT=5432
DB_USER=postgres
DB_PASSWORD=your_password
DB_NAME=symtickets

# JWT
JWT_SECRET=your_secret_key_here
JWT_EXPIRY=24h

# Server
SERVER_PORT=8080
ENV_MODE=development

# PocketBase (multimedia)
POCKETBASE_URL=http://localhost:8090
ENV
```

### Docker Compose para Stack Local

```bash
# Ver docker-compose.yml en raíz del proyecto
docker-compose up -d

# Verificar servicios
docker-compose ps
```

---

## 📚 Componentes a Reutilizar de SystemCattle

### Copiar Directamente ✅

```bash
# 1. Auth module
cp -r ~/projects/systemcattle/cattle_servermicro/internal/handlers/auth_handler.go \
      ./backend/internal/handlers/

cp -r ~/projects/systemcattle/cattle_servermicro/internal/services/auth_service.go \
      ./backend/internal/services/

# 2. RBAC system
cp -r ~/projects/systemcattle/cattle_servermicro/internal/handlers/{role,permission}_*.go \
      ./backend/internal/handlers/

cp -r ~/projects/systemcattle/cattle_servermicro/internal/services/{role,permission}_*.go \
      ./backend/internal/services/

# 3. Database migrations
cp ~/projects/systemcattle/database/migrations/*.sql \
   ./database/migrations/

# 4. Models
cp ~/projects/systemcattle/cattle_servermicro/internal/models/{user,role,permission}.go \
   ./backend/internal/models/
```

### Adaptar para SyMTickets 🔄

```bash
# 1. Crear nuevos handlers
touch backend/internal/handlers/{client,policy,ticket,equipment,invoice,payment}_handler.go

# 2. Crear nuevos services
touch backend/internal/services/{policy,ticket,billing,collection}_service.go

# 3. Crear nuevos repositories
touch backend/internal/repositories/{client,policy,ticket,equipment,invoice}_repository.go

# 4. Agregar modelos
touch backend/internal/models/{client,policy,ticket,equipment,invoice,payment}.go
```

---

## 🏃 Comandos Principales

### Backend (Go)

```bash
cd backend

# Generar documentación Swagger
swag init

# Ejecutar tests
go test ./...

# Ejecutar servidor
go run cmd/main.go

# Build para producción
go build -o bin/symtickets cmd/main.go

# Run con hot reload (instalar air primero)
go install github.com/cosmtrek/air@latest
air
```

### Mobile (Flutter)

```bash
cd mobile

# Instalar dependencias
flutter pub get

# Ejecutar en emulador/dispositivo
flutter run

# Build APK (Android)
flutter build apk

# Build iOS
flutter build ios
```

### Web (Flutter)

```bash
cd web

# Instalar dependencias
flutter pub get

# Ejecutar servidor web
flutter run -d web-server

# Build para producción
flutter build web
```

### Database

```bash
# Conectar a PostgreSQL
psql -h localhost -U postgres -d symtickets

# Ejecutar migraciones (crear herramienta migrator)
./scripts/migrate.sh up

# Rollback
./scripts/migrate.sh down
```

---

## 🧪 Checklist de Setup

- [ ] Clonar repositorio base
- [ ] Instalar Go 1.21+
- [ ] Instalar Flutter 3.13+
- [ ] Instalar PostgreSQL 16+
- [ ] Configurar variables de entorno
- [ ] Inicializar backend Go
- [ ] Inicializar mobile Flutter
- [ ] Inicializar web Flutter
- [ ] Copiar componentes de SystemCattle
- [ ] Ejecutar migraciones DB
- [ ] Ejecutar backend en localhost:8080
- [ ] Ejecutar mobile en emulador
- [ ] Ejecutar web en localhost:8081
- [ ] Verificar conexión entre servicios

---

## 🐛 Troubleshooting

### Backend no inicia

```bash
# Verificar puerto 8080
lsof -i :8080

# Verificar conexión a DB
psql -h localhost -U postgres -d symtickets -c "SELECT 1"

# Verificar Go version
go version
```

### Flutter compilation errors

```bash
# Limpiar cache
flutter clean
flutter pub get

# Verificar doctor
flutter doctor
```

### Database connection fails

```bash
# Verificar PostgreSQL está corriendo
pg_isready -h localhost

# Crear user y database
psql -U postgres -c "CREATE USER symtickets WITH PASSWORD 'password';"
psql -U postgres -c "CREATE DATABASE symtickets OWNER symtickets;"
```

---

## 📖 Documentación Completa

Para detalles adicionales, consulta:

1. **ANALISIS_PROYECTO.md** - Análisis completo del proyecto
2. **STACK_TECNOLOGICO_ACTUALIZADO.md** - Stack técnico detallado
3. **ARQUITECTURA_TECNICA.md** - Arquitectura y diseño
4. **ANALISIS_SYSTEMCATTLE_REUTILIZACION.md** - Qué reutilizar de SystemCattle
5. **ESTRUCTURA_PROYECTO.md** - Estructura detallada de carpetas

---

## 🤝 Equipo y Roles

```text
Tech Lead / Arquitecto (1)      - Supervisión técnica general
Backend Developer (2)            - Desarrollo Go, APIs
Frontend Developer (2)           - Desarrollo Flutter Web
Mobile Developer (2)             - Desarrollo Flutter Mobile
DevOps Engineer (1)              - Infrastructure, CI/CD
QA Engineer (1)                  - Testing, QA
UI/UX Designer (1)               - Diseño de interfaces
```

---

## 📅 Timeline Estimado

```text
Semana 1-2:   Setup + Migraciones de Auth
Semana 3-4:   Módulos de Pólizas + Clientes
Semana 5-6:   Módulo de Tickets
Semana 7-8:   Facturación + Cobranza
Semana 9-10:  Inventario + Equipos
Semana 11-12: Flutter Mobile Adaptation
Semana 13-14: Flutter Web Adaptation
Semana 15-16: Testing + Documentación
Semana 17-18: Beta + Lanzamiento

Total: 18 semanas (4.5 meses)
```

---

## 💡 Tips Importantes

1. **Reutilización:** Comienza copiando componentes de SystemCattle (Auth, RBAC, Config)
2. **Testing:** Escribe tests desde el inicio (Go testing builtin)
3. **Documentación:** Mantén Swagger actualizado
4. **CI/CD:** Setup temprano con GitHub Actions
5. **Database:** Usa migraciones desde el día 1
6. **Versionamiento:** Sigue semantic versioning (v0.1.0, etc.)

---

**¡Listo para comenzar!** 🎉

Contacta a tu Tech Lead si tienes dudas durante el setup.
