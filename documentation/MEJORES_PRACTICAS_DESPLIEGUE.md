# Mejores Prácticas para Desarrollo y Despliegue en la Nube

## 📋 Objetivo

Establecer desde el desarrollo local todas las prácticas necesarias para facilitar el despliegue en la nube, asegurando consistencia entre ambientes y procesos automatizados.

---

## 🎯 Principios Fundamentales

1. **Infraestructura como Código (IaC)**
2. **Containerización desde el inicio**
3. **Variables de entorno para configuración**
4. **Automatización de procesos**
5. **Documentación completa**
6. **Ambientes reproducibles**

---

## 📦 1. Containerización con Docker

### 1.1 Dockerfile para Backend

**Ubicación**: `Dockerfile` o `docker/backend/Dockerfile`

```dockerfile
# docker/backend/Dockerfile
# Build stage
FROM golang:1.23-alpine AS builder

WORKDIR /app

# Instalar dependencias del sistema necesarias
RUN apk add --no-cache git make

# Copiar go mod files
COPY go.mod go.sum ./
RUN go mod download

# Copiar código fuente
COPY . .

# Generar código con sqlc
RUN go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest
RUN sqlc generate

# Build de la aplicación
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o main ./cmd/main.go

# Runtime stage
FROM alpine:latest

RUN apk --no-cache add ca-certificates tzdata

WORKDIR /root/

# Copiar binario desde builder
COPY --from=builder /app/main .

# Exponer puerto
EXPOSE 8080

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://localhost:8080/health || exit 1

# Ejecutar aplicación
CMD ["./main"]
```

### 1.2 Docker Compose para Desarrollo Local

**Ubicación**: `docker-compose.yml`

```yaml
version: '3.8'

services:
  # Base de datos PostgreSQL
  postgres:
    image: postgres:16-alpine
    container_name: symtickets-postgres
    environment:
      POSTGRES_USER: ${DB_USER:-postgres}
      POSTGRES_PASSWORD: ${DB_PASSWORD:-postgres}
      POSTGRES_DB: ${DB_NAME:-symticketscctv}
      POSTGRES_INITDB_ARGS: "--encoding=UTF8 --locale=C"
    ports:
      - "${DB_PORT:-5432}:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./migrations:/docker-entrypoint-initdb.d
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${DB_USER:-postgres}"]
      interval: 10s
      timeout: 5s
      retries: 5
    networks:
      - symtickets-network

  # Backend API
  backend:
    build:
      context: .
      dockerfile: docker/backend/Dockerfile
    container_name: symtickets-backend
    environment:
      # Database
      DB_HOST: postgres
      DB_PORT: 5432
      DB_USER: ${DB_USER:-postgres}
      DB_PASSWORD: ${DB_PASSWORD:-postgres}
      DB_NAME: ${DB_NAME:-symticketscctv}
      DB_SSLMODE: disable
      
      # Auth Database
      AUTH_DB_NAME: ${AUTH_DB_NAME:-asimilados_dbase}
      
      # Server
      SERVER_HOST: 0.0.0.0
      SERVER_PORT: 8080
      GIN_MODE: release
      
      # JWT
      JWT_SECRET: ${JWT_SECRET:-change-me-in-production}
      
      # CORS
      CORS_ALLOWED_ORIGINS: ${CORS_ALLOWED_ORIGINS:-http://localhost:3000}
    ports:
      - "${SERVER_PORT:-8080}:8080"
    depends_on:
      postgres:
        condition: service_healthy
    volumes:
      - ./internal:/app/internal
      - ./migrations:/app/migrations
    networks:
      - symtickets-network
    restart: unless-stopped

  # Migraciones (ejecutar una vez)
  migrate:
    image: migrate/migrate:latest
    container_name: symtickets-migrate
    command: 
      - "-path=/migrations"
      - "-database=postgresql://${DB_USER:-postgres}:${DB_PASSWORD:-postgres}@postgres:5432/${DB_NAME:-symticketscctv}?sslmode=disable"
      - "up"
    volumes:
      - ./migrations:/migrations
    depends_on:
      postgres:
        condition: service_healthy
    networks:
      - symtickets-network
    profiles:
      - tools

volumes:
  postgres_data:
    driver: local

networks:
  symtickets-network:
    driver: bridge
```

### 1.3 .dockerignore

**Ubicación**: `.dockerignore`

```
# Git
.git
.gitignore

# Documentation
*.md
docs/
documentation/

# IDE
.vscode/
.idea/
*.swp

# OS
.DS_Store
Thumbs.db

# Build artifacts
bin/
dist/
*.exe

# Generated code (se genera en build)
internal/db/generated/

# Environment files
.env
.env.local
*.local

# Logs
*.log
logs/

# Testing
coverage.out
*.test

# Dependencies (se descargan en build)
vendor/
```

---

## 🔐 2. Gestión de Variables de Entorno

### 2.1 Archivo .env.example

**Ubicación**: `.env.example`

```bash
# ============================================
# BASE DE DATOS
# ============================================
DB_HOST=localhost
DB_PORT=5432
DB_USER=postgres
DB_PASSWORD=postgres
DB_NAME=symticketscctv
DB_SSLMODE=disable

# Base de datos de autenticación (puede ser la misma)
AUTH_DB_NAME=asimilados_dbase

# ============================================
# SERVIDOR
# ============================================
SERVER_HOST=0.0.0.0
SERVER_PORT=8080
GIN_MODE=debug

# ============================================
# JWT
# ============================================
JWT_SECRET=your-secret-key-here-min-32-characters-long
JWT_EXPIRES_IN=24h

# ============================================
# CORS
# ============================================
CORS_ALLOWED_ORIGINS=http://localhost:3000,http://localhost:8080

# ============================================
# POCKETBASE (Multimedia)
# ============================================
POCKETBASE_BASE_URL=http://localhost:8090
POCKETBASE_EMAIL=admin@example.com
POCKETBASE_PASSWORD=password

# ============================================
# STORAGE (Opcional - MinIO/S3)
# ============================================
STORAGE_TYPE=pocketbase
# STORAGE_TYPE=s3
# AWS_ACCESS_KEY_ID=your-access-key
# AWS_SECRET_ACCESS_KEY=your-secret-key
# AWS_REGION=us-east-1
# AWS_S3_BUCKET=your-bucket-name

# ============================================
# LOGGING
# ============================================
LOG_LEVEL=info
LOG_FORMAT=json

# ============================================
# ENVIRONMENT
# ============================================
ENVIRONMENT=development
```

### 2.2 .env.production.example

**Ubicación**: `.env.production.example`

```bash
# ============================================
# PRODUCTION CONFIGURATION
# ============================================

# Database (usar valores de producción)
DB_HOST=your-production-db-host
DB_PORT=5432
DB_USER=your-db-user
DB_PASSWORD=your-secure-password
DB_NAME=symticketscctv
DB_SSLMODE=require

# Server
SERVER_HOST=0.0.0.0
SERVER_PORT=8080
GIN_MODE=release

# JWT (GENERAR SECRET SEGURO)
JWT_SECRET=generate-secure-random-secret-min-64-characters

# CORS (solo dominios de producción)
CORS_ALLOWED_ORIGINS=https://admin.symticketscctv.com,https://app.symticketscctv.com

# Environment
ENVIRONMENT=production
LOG_LEVEL=warn
```

### 2.3 Script para Generar Secretos

**Ubicación**: `scripts/generate-secrets.sh`

```bash
#!/bin/bash

echo "Generando secretos seguros para producción..."
echo ""

# Generar JWT Secret (64 caracteres)
JWT_SECRET=$(openssl rand -hex 32)
echo "JWT_SECRET=$JWT_SECRET"
echo ""

# Generar DB Password (32 caracteres)
DB_PASSWORD=$(openssl rand -base64 24 | tr -d "=+/" | cut -c1-32)
echo "DB_PASSWORD=$DB_PASSWORD"
echo ""

echo "✅ Secretos generados. Guarda estos valores de forma segura!"
```

---

## 🚀 3. Scripts de Automatización

### 3.1 Script de Setup Inicial

**Ubicación**: `scripts/setup.sh`

```bash
#!/bin/bash

set -e

echo "🚀 Configurando ambiente de desarrollo..."

# Verificar que Docker esté instalado
if ! command -v docker &> /dev/null; then
    echo "❌ Docker no está instalado. Por favor instálalo primero."
    exit 1
fi

# Verificar que Docker Compose esté instalado
if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose no está instalado. Por favor instálalo primero."
    exit 1
fi

# Copiar .env.example a .env si no existe
if [ ! -f .env ]; then
    echo "📝 Creando archivo .env desde .env.example..."
    cp .env.example .env
    echo "⚠️  Por favor edita .env con tus configuraciones"
fi

# Construir imágenes
echo "🔨 Construyendo imágenes Docker..."
docker-compose build

# Iniciar servicios
echo "🚀 Iniciando servicios..."
docker-compose up -d postgres

# Esperar a que PostgreSQL esté listo
echo "⏳ Esperando a que PostgreSQL esté listo..."
sleep 5

# Ejecutar migraciones
echo "📦 Ejecutando migraciones..."
docker-compose run --rm migrate

# Iniciar backend
echo "🚀 Iniciando backend..."
docker-compose up -d backend

echo "✅ Setup completado!"
echo ""
echo "📋 Servicios disponibles:"
echo "  - Backend API: http://localhost:8080"
echo "  - Health Check: http://localhost:8080/health"
echo "  - Swagger: http://localhost:8080/swagger/index.html"
echo "  - PostgreSQL: localhost:5432"
echo ""
echo "Para ver logs: docker-compose logs -f"
```

### 3.2 Script de Migraciones

**Ubicación**: `scripts/migrate.sh`

```bash
#!/bin/bash

set -e

ACTION=${1:-up}
MIGRATION_FILE=${2:-}

case $ACTION in
    up)
        echo "📦 Ejecutando migraciones..."
        docker-compose run --rm migrate
        ;;
    down)
        echo "⬇️  Revirtiendo última migración..."
        docker-compose run --rm migrate down 1
        ;;
    create)
        if [ -z "$MIGRATION_FILE" ]; then
            echo "❌ Debes especificar el nombre de la migración"
            echo "Uso: ./scripts/migrate.sh create nombre_migracion"
            exit 1
        fi
        echo "📝 Creando nueva migración: $MIGRATION_FILE"
        docker-compose run --rm migrate create -ext sql -dir /migrations -seq $MIGRATION_FILE
        ;;
    *)
        echo "❌ Acción no válida: $ACTION"
        echo "Uso: ./scripts/migrate.sh [up|down|create] [nombre_migracion]"
        exit 1
        ;;
esac
```

### 3.3 Script de Build para Producción

**Ubicación**: `scripts/build-production.sh`

```bash
#!/bin/bash

set -e

VERSION=${1:-latest}
REGISTRY=${2:-}

echo "🔨 Construyendo imagen para producción..."

# Generar código con sqlc
echo "📝 Generando código con sqlc..."
sqlc generate

# Build de Docker
if [ -z "$REGISTRY" ]; then
    docker build -f docker/backend/Dockerfile -t symtickets-backend:$VERSION .
else
    docker build -f docker/backend/Dockerfile -t $REGISTRY/symtickets-backend:$VERSION .
    echo "✅ Imagen construida: $REGISTRY/symtickets-backend:$VERSION"
fi

echo "✅ Build completado!"
```

---

## 📝 4. Configuración de Base de Datos

### 4.1 Script de Inicialización de Base de Datos

**Ubicación**: `scripts/init-db.sh`

```bash
#!/bin/bash

set -e

echo "🗄️  Inicializando base de datos..."

# Cargar variables de entorno
source .env

# Crear base de datos si no existe
docker-compose exec -T postgres psql -U $DB_USER -c "SELECT 1 FROM pg_database WHERE datname='$DB_NAME'" | grep -q 1 || \
docker-compose exec -T postgres psql -U $DB_USER -c "CREATE DATABASE $DB_NAME"

# Crear base de datos de autenticación si no existe
docker-compose exec -T postgres psql -U $DB_USER -c "SELECT 1 FROM pg_database WHERE datname='$AUTH_DB_NAME'" | grep -q 1 || \
docker-compose exec -T postgres psql -U $DB_USER -c "CREATE DATABASE $AUTH_DB_NAME"

echo "✅ Bases de datos inicializadas"
```

### 4.2 Health Check de Base de Datos

**Ubicación**: `scripts/health-check.sh`

```bash
#!/bin/bash

set -e

echo "🏥 Verificando salud de los servicios..."

# Verificar PostgreSQL
if docker-compose exec -T postgres pg_isready -U postgres > /dev/null 2>&1; then
    echo "✅ PostgreSQL: OK"
else
    echo "❌ PostgreSQL: ERROR"
    exit 1
fi

# Verificar Backend
if curl -f http://localhost:8080/health > /dev/null 2>&1; then
    echo "✅ Backend API: OK"
else
    echo "❌ Backend API: ERROR"
    exit 1
fi

echo "✅ Todos los servicios están saludables"
```

---

## 🔄 5. CI/CD Pipeline

### 5.1 GitHub Actions - CI

**Ubicación**: `.github/workflows/ci.yml`

```yaml
name: CI

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main, develop ]

jobs:
  test:
    runs-on: ubuntu-latest
    
    services:
      postgres:
        image: postgres:16-alpine
        env:
          POSTGRES_USER: postgres
          POSTGRES_PASSWORD: postgres
          POSTGRES_DB: symticketscctv_test
        options: >-
          --health-cmd pg_isready
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5
        ports:
          - 5432:5432

    steps:
    - uses: actions/checkout@v4

    - name: Set up Go
      uses: actions/setup-go@v5
      with:
        go-version: '1.23'

    - name: Install sqlc
      run: go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest

    - name: Cache Go modules
      uses: actions/cache@v3
      with:
        path: ~/go/pkg/mod
        key: ${{ runner.os }}-go-${{ hashFiles('**/go.sum') }}
        restore-keys: |
          ${{ runner.os }}-go-

    - name: Download dependencies
      run: go mod download

    - name: Validate queries
      run: sqlc vet

    - name: Generate code
      run: sqlc generate

    - name: Run tests
      env:
        DB_HOST: localhost
        DB_PORT: 5432
        DB_USER: postgres
        DB_PASSWORD: postgres
        DB_NAME: symticketscctv_test
      run: go test -v -race -coverprofile=coverage.out ./...

    - name: Upload coverage
      uses: codecov/codecov-action@v3
      with:
        file: ./coverage.out

  lint:
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@v4
    
    - name: Set up Go
      uses: actions/setup-go@v5
      with:
        go-version: '1.23'

    - name: Run golangci-lint
      uses: golangci/golangci-lint-action@v3
      with:
        version: latest

  build:
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@v4

    - name: Set up Docker Buildx
      uses: docker/setup-buildx-action@v3

    - name: Build Docker image
      uses: docker/build-push-action@v5
      with:
        context: .
        file: ./docker/backend/Dockerfile
        push: false
        tags: symtickets-backend:test
        cache-from: type=registry,ref=symtickets-backend:buildcache
        cache-to: type=inline
```

### 5.2 GitHub Actions - CD

**Ubicación**: `.github/workflows/deploy.yml`

```yaml
name: Deploy

on:
  push:
    branches: [ main ]
    tags:
      - 'v*'

jobs:
  deploy:
    runs-on: ubuntu-latest
    if: github.event_name == 'push' && github.ref == 'refs/heads/main'
    
    steps:
    - uses: actions/checkout@v4

    - name: Set up Docker Buildx
      uses: docker/setup-buildx-action@v3

    - name: Login to Docker Registry
      uses: docker/login-action@v3
      with:
        registry: ${{ secrets.DOCKER_REGISTRY }}
        username: ${{ secrets.DOCKER_USERNAME }}
        password: ${{ secrets.DOCKER_PASSWORD }}

    - name: Build and push
      uses: docker/build-push-action@v5
      with:
        context: .
        file: ./docker/backend/Dockerfile
        push: true
        tags: |
          ${{ secrets.DOCKER_REGISTRY }}/symtickets-backend:latest
          ${{ secrets.DOCKER_REGISTRY }}/symtickets-backend:${{ github.sha }}
        cache-from: type=registry,ref=${{ secrets.DOCKER_REGISTRY }}/symtickets-backend:buildcache
        cache-to: type=registry,ref=${{ secrets.DOCKER_REGISTRY }}/symtickets-backend:buildcache,mode=max

    - name: Deploy to production
      uses: appleboy/ssh-action@master
      with:
        host: ${{ secrets.PROD_HOST }}
        username: ${{ secrets.PROD_USER }}
        key: ${{ secrets.PROD_SSH_KEY }}
        script: |
          cd /opt/symtickets-backend
          docker-compose pull
          docker-compose up -d
          docker-compose exec -T backend migrate up
```

---

## 📊 6. Monitoreo y Logging

### 6.1 Configuración de Logging Estructurado

**Ubicación**: `internal/config/logger.go`

```go
package config

import (
    "go.uber.org/zap"
    "go.uber.org/zap/zapcore"
)

func NewLogger(env string) (*zap.Logger, error) {
    var config zap.Config
    
    if env == "production" {
        config = zap.NewProductionConfig()
        config.EncoderConfig.TimeKey = "timestamp"
        config.EncoderConfig.EncodeTime = zapcore.ISO8601TimeEncoder
    } else {
        config = zap.NewDevelopmentConfig()
    }
    
    return config.Build()
}
```

### 6.2 Health Check Endpoint

**Ubicación**: `internal/handlers/health_handler.go`

```go
package handlers

import (
    "database/sql"
    "net/http"
    
    "github.com/gin-gonic/gin"
)

type HealthHandler struct {
    db *sql.DB
}

func NewHealthHandler(db *sql.DB) *HealthHandler {
    return &HealthHandler{db: db}
}

func (h *HealthHandler) Check(c *gin.Context) {
    // Verificar conexión a base de datos
    if err := h.db.Ping(); err != nil {
        c.JSON(http.StatusServiceUnavailable, gin.H{
            "status": "unhealthy",
            "database": "disconnected",
            "error": err.Error(),
        })
        return
    }
    
    c.JSON(http.StatusOK, gin.H{
        "status": "healthy",
        "database": "connected",
        "service": "symtickets-backend",
        "version": "1.0.0",
    })
}
```

---

## 📚 7. Documentación de Despliegue

### 7.1 README de Despliegue

**Ubicación**: `DEPLOYMENT.md`

```markdown
# Guía de Despliegue - SymTickets CCTV

## Requisitos Previos

- Docker y Docker Compose instalados
- Acceso a servidor en la nube
- Base de datos PostgreSQL (o usar container)
- Variables de entorno configuradas

## Despliegue en Producción

### 1. Preparar Servidor

```bash
# Instalar Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# Instalar Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
```

### 2. Clonar Repositorio

```bash
git clone <repository-url>
cd symtickets-backend
```

### 3. Configurar Variables de Entorno

```bash
cp .env.production.example .env
# Editar .env con valores de producción
```

### 4. Generar Secretos

```bash
./scripts/generate-secrets.sh
```

### 5. Desplegar

```bash
docker-compose -f docker-compose.prod.yml up -d
```

## Verificación

```bash
# Health check
curl http://localhost:8080/health

# Ver logs
docker-compose logs -f backend
```
```

---

## ✅ Checklist de Implementación

- [ ] Crear Dockerfile para backend
- [ ] Crear docker-compose.yml para desarrollo
- [ ] Crear docker-compose.prod.yml para producción
- [ ] Configurar .env.example
- [ ] Crear scripts de automatización
- [ ] Configurar CI/CD pipeline
- [ ] Implementar health checks
- [ ] Configurar logging estructurado
- [ ] Documentar proceso de despliegue
- [ ] Crear scripts de backup de base de datos

---

*Documento creado: Enero 2026*
