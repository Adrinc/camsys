# Guía de Uso: golang-migrate

## 📋 Instalación

```bash
# Instalar golang-migrate
go install -tags 'postgres' github.com/golang-migrate/migrate/v4/cmd/migrate@latest

# Verificar instalación
migrate -version
```

---

## 🚀 Uso Básico

### 1. Crear Nueva Migración

```bash
migrate create -ext sql -dir migrations -seq nombre_migracion
```

Esto crea dos archivos:
- `migrations/XXXXXX_nombre_migracion.up.sql` - Migración hacia adelante
- `migrations/XXXXXX_nombre_migracion.down.sql` - Rollback

### 2. Escribir Migración

**Up (aplicar):**
```sql
-- migrations/000001_create_companies.up.sql
CREATE SCHEMA IF NOT EXISTS cctv;

CREATE TABLE cctv.companies (
    company_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    rfc VARCHAR(20) UNIQUE,
    -- ...
);
```

**Down (revertir):**
```sql
-- migrations/000001_create_companies.down.sql
DROP TABLE IF EXISTS cctv.companies;
DROP SCHEMA IF EXISTS cctv CASCADE;
```

### 3. Ejecutar Migraciones

```bash
# Aplicar todas las migraciones pendientes
migrate -path migrations \
  -database "postgres://user:password@localhost:5432/symticketscctv?sslmode=disable" \
  up

# Aplicar N migraciones
migrate -path migrations -database "..." up 2

# Revertir última migración
migrate -path migrations -database "..." down 1

# Ir a versión específica
migrate -path migrations -database "..." goto 5

# Ver versión actual
migrate -path migrations -database "..." version

# Forzar versión (útil en desarrollo)
migrate -path migrations -database "..." force 5
```

---

## 🔧 Integración con Docker

### Docker Compose

```yaml
services:
  migrate:
    image: migrate/migrate:latest
    container_name: symtickets-migrate
    command:
      - "-path=/migrations"
      - "-database=postgresql://${DB_USER}:${DB_PASSWORD}@postgres:5432/${DB_NAME}?sslmode=disable"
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
```

### Uso

```bash
# Ejecutar migraciones
docker-compose run --rm migrate

# Ver versión
docker-compose run --rm migrate version

# Revertir
docker-compose run --rm migrate down 1
```

---

## 📝 Mejores Prácticas

### 1. Nombres de Migraciones

```bash
# ✅ Bueno
migrate create -ext sql -dir migrations -seq create_companies
migrate create -ext sql -dir migrations -seq add_equipment_indexes
migrate create -ext sql -dir migrations -seq enable_rls_policies

# ❌ Evitar
migrate create -ext sql -dir migrations -seq migration1
migrate create -ext sql -dir migrations -seq fix
```

### 2. Migraciones Atómicas

Cada migración debe ser independiente y reversible:

```sql
-- ✅ Bueno: Atómico y reversible
-- UP
CREATE TABLE cctv.policies (...);

-- DOWN
DROP TABLE IF EXISTS cctv.policies;
```

### 3. No Modificar Migraciones Aplicadas

**❌ NUNCA modifiques una migración que ya fue aplicada en producción**

Si necesitas cambios:
1. Crear nueva migración
2. Aplicar nueva migración

### 4. Testing de Migraciones

```bash
# En desarrollo, probar up y down
migrate -path migrations -database "..." up
migrate -path migrations -database "..." down 1
migrate -path migrations -database "..." up
```

---

## 🔄 Flujo de Trabajo

### Desarrollo

1. **Crear migración:**
   ```bash
   migrate create -ext sql -dir migrations -seq add_new_feature
   ```

2. **Escribir SQL:**
   - Editar `.up.sql`
   - Editar `.down.sql`

3. **Aplicar:**
   ```bash
   migrate -path migrations -database "..." up
   ```

4. **Regenerar código sqlc:**
   ```bash
   sqlc generate
   ```

### Producción

1. **Verificar migraciones pendientes:**
   ```bash
   migrate -path migrations -database "..." version
   ```

2. **Aplicar migraciones:**
   ```bash
   migrate -path migrations -database "..." up
   ```

3. **Verificar:**
   ```bash
   migrate -path migrations -database "..." version
   ```

---

## 🛠️ Scripts Útiles

### Script de Migración

**Ubicación**: `scripts/migrate.sh`

```bash
#!/bin/bash

set -e

ACTION=${1:-up}
VERSION=${2:-}

DB_URL="postgres://${DB_USER:-postgres}:${DB_PASSWORD:-postgres}@${DB_HOST:-localhost}:${DB_PORT:-5432}/${DB_NAME:-symticketscctv}?sslmode=disable"

case $ACTION in
    up)
        echo "📦 Aplicando migraciones..."
        migrate -path migrations -database "$DB_URL" up
        ;;
    down)
        echo "⬇️  Revirtiendo migraciones..."
        migrate -path migrations -database "$DB_URL" down ${VERSION:-1}
        ;;
    create)
        if [ -z "$VERSION" ]; then
            echo "❌ Debes especificar el nombre de la migración"
            echo "Uso: ./scripts/migrate.sh create nombre_migracion"
            exit 1
        fi
        echo "📝 Creando migración: $VERSION"
        migrate create -ext sql -dir migrations -seq "$VERSION"
        ;;
    version)
        echo "📋 Versión actual:"
        migrate -path migrations -database "$DB_URL" version
        ;;
    force)
        if [ -z "$VERSION" ]; then
            echo "❌ Debes especificar la versión"
            exit 1
        fi
        echo "⚠️  Forzando versión a $VERSION"
        migrate -path migrations -database "$DB_URL" force "$VERSION"
        ;;
    *)
        echo "❌ Acción no válida: $ACTION"
        echo "Uso: ./scripts/migrate.sh [up|down|create|version|force] [valor]"
        exit 1
        ;;
esac
```

### Uso del Script

```bash
# Aplicar migraciones
./scripts/migrate.sh up

# Revertir última
./scripts/migrate.sh down

# Revertir 2
./scripts/migrate.sh down 2

# Crear nueva migración
./scripts/migrate.sh create add_new_table

# Ver versión
./scripts/migrate.sh version
```

---

## 🔐 Variables de Entorno

### .env
```bash
DB_HOST=localhost
DB_PORT=5432
DB_USER=postgres
DB_PASSWORD=postgres
DB_NAME=symticketscctv
```

### Script con Variables

```bash
#!/bin/bash
source .env

DB_URL="postgres://${DB_USER}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=disable"

migrate -path migrations -database "$DB_URL" up
```

---

## 📊 Tabla de Versiones

golang-migrate crea automáticamente una tabla `schema_migrations`:

```sql
CREATE TABLE IF NOT EXISTS schema_migrations (
    version bigint NOT NULL PRIMARY KEY,
    dirty boolean NOT NULL
);
```

Esta tabla:
- ✅ Rastrea qué migraciones se han aplicado
- ✅ Previene aplicar migraciones duplicadas
- ✅ Permite rollback seguro

---

## ⚠️ Troubleshooting

### Error: "dirty database version"

**Problema**: Una migración falló a mitad de camino.

**Solución:**
```bash
# Forzar versión limpia
migrate -path migrations -database "..." force VERSION

# Luego aplicar migraciones
migrate -path migrations -database "..." up
```

### Error: "no change"

**Problema**: No hay migraciones pendientes.

**Solución**: Verificar versión actual y crear nueva migración si es necesario.

---

## ✅ Checklist de Implementación

- [ ] Instalar golang-migrate
- [ ] Crear estructura de directorios `migrations/`
- [ ] Convertir migración existente a formato golang-migrate
- [ ] Crear script de migración
- [ ] Integrar con Docker Compose
- [ ] Probar up/down
- [ ] Documentar proceso

---

## 📚 Recursos

- [Documentación oficial](https://github.com/golang-migrate/migrate)
- [Ejemplos](https://github.com/golang-migrate/migrate/tree/master/examples)
- [CLI Reference](https://github.com/golang-migrate/migrate/tree/master/cmd/migrate)

---

*Última actualización: Enero 2026*
