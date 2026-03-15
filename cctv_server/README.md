# SyMTickets CCTV - Backend Server

## 🚀 Inicio Rápido

### Requisitos
- Go 1.23+
- PostgreSQL 17+
- golang-migrate

### Configuración de Base de Datos

```bash
# Credenciales de desarrollo
Host: localhost
Puerto: 5433
Usuario: postgres
Password: joselo1341
Base de datos: symtickets
```

### Crear Base de Datos

```bash
# Conectar a PostgreSQL
PGPASSWORD=joselo1341 psql -h localhost -p 5433 -U postgres

# Crear base de datos
CREATE DATABASE symtickets;
\q
```

### Ejecutar Migraciones

```bash
# Instalar golang-migrate
go install -tags 'postgres' github.com/golang-migrate/migrate/v4/cmd/migrate@latest

# Ejecutar todas las migraciones
migrate -path internal/database/migrations \
        -database "postgres://postgres:joselo1341@localhost:5433/symtickets?sslmode=disable" up

# Ver estado
migrate -path internal/database/migrations \
        -database "postgres://postgres:joselo1341@localhost:5433/symtickets?sslmode=disable" version

# Revertir última migración
migrate -path internal/database/migrations \
        -database "postgres://postgres:joselo1341@localhost:5433/symtickets?sslmode=disable" down 1
```

### Estructura del Proyecto

```
cctv_server/
├── cmd/
│   └── main.go
├── internal/
│   ├── database/
│   │   ├── migrations/      # 16 archivos de migración (up/down)
│   │   ├── queries/         # Queries SQL para sqlc
│   │   └── sqlc/            # Código generado (no editar)
│   ├── handlers/
│   ├── middleware/
│   ├── models/
│   └── repositories/
├── .env.example
├── go.mod
└── README.md
```

### Variables de Entorno

Copiar `.env.example` a `.env` y configurar:

```bash
DATABASE_URL=postgres://postgres:joselo1341@localhost:5433/symtickets?sslmode=disable
JWT_SECRET=tu-secreto-jwt
SERVER_PORT=8080
```

## 🚀 Ejecutar Servidor

### Opción 1: Usando scripts (recomendado)

```bash
# Compilar y ejecutar
./run.sh

# Solo compilar
./build.sh

# Desarrollo con hot reload
./dev.sh

# Regenerar documentación Swagger
./swagger.sh
```

### Opción 2: Comandos manuales

```bash
# Compilar
go build -o bin/server ./cmd/main.go

# Ejecutar
./bin/server

# O directamente con go run
go run cmd/main.go
```

## 📚 Documentación Swagger

Una vez que el servidor esté corriendo, accede a:

**Swagger UI:** http://localhost:8080/swagger/index.html

### Endpoints Disponibles

- **Health Check:** `GET /health`
- **Swagger JSON:** `GET /swagger/doc.json`
- **Clients:**
  - `GET /api/v1/clients` - Listar clientes
  - `GET /api/v1/clients/:id` - Obtener cliente
  - `POST /api/v1/clients` - Crear cliente

### Regenerar Documentación

Después de agregar anotaciones Swagger a nuevos handlers:

```bash
./swagger.sh
# O manualmente:
~/go/bin/swag init -g cmd/main.go
```

## 🔐 Autenticación

Todos los endpoints bajo `/api/v1/*` requieren autenticación JWT.

Header requerido:
```
Authorization: Bearer <tu-jwt-token>
```


