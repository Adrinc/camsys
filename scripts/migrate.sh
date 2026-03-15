#!/bin/bash

set -e

ACTION=${1:-up}
VERSION=${2:-}

# Cargar variables de entorno si existe .env
if [ -f cctv_server/.env ]; then
    export $(cat cctv_server/.env | grep -v '^#' | xargs)
elif [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
fi

# Construir URL de conexión
# Soportar tanto DATABASE_* como DB_* para compatibilidad
DB_USER=${DATABASE_USER:-${DB_USER:-postgres}}
DB_PASSWORD=${DATABASE_PASSWORD:-${DB_PASSWORD:-postgres}}
DB_HOST=${DATABASE_HOST:-${DB_HOST:-localhost}}
DB_PORT=${DATABASE_PORT:-${DB_PORT:-5432}}
DB_NAME=${DATABASE_NAME:-${DB_NAME:-symticketscctv}}
DB_SSLMODE=${DATABASE_SSLMODE:-${DB_SSLMODE:-disable}}

DB_URL="postgres://${DB_USER}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}?sslmode=${DB_SSLMODE}"

case $ACTION in
    up)
        echo "📦 Aplicando migraciones..."
        migrate -path cctv_server/internal/database/migrations -database "$DB_URL" up
        echo "✅ Migraciones aplicadas exitosamente"
        ;;
    down)
        COUNT=${VERSION:-1}
        echo "⬇️  Revirtiendo $COUNT migración(es)..."
        migrate -path cctv_server/internal/database/migrations -database "$DB_URL" down $COUNT
        echo "✅ Migraciones revertidas"
        ;;
    create)
        if [ -z "$VERSION" ]; then
            echo "❌ Debes especificar el nombre de la migración"
            echo "Uso: ./scripts/migrate.sh create nombre_migracion"
            exit 1
        fi
        echo "📝 Creando migración: $VERSION"
        migrate create -ext sql -dir cctv_server/internal/database/migrations -seq "$VERSION"
        echo "✅ Migración creada"
        ;;
    version)
        echo "📋 Versión actual de la base de datos:"
        migrate -path cctv_server/internal/database/migrations -database "$DB_URL" version
        ;;
    force)
        if [ -z "$VERSION" ]; then
            echo "❌ Debes especificar la versión"
            echo "Uso: ./scripts/migrate.sh force VERSION"
            exit 1
        fi
        echo "⚠️  Forzando versión a $VERSION"
        migrate -path cctv_server/internal/database/migrations -database "$DB_URL" force "$VERSION"
        echo "✅ Versión forzada"
        ;;
    goto)
        if [ -z "$VERSION" ]; then
            echo "❌ Debes especificar la versión"
            echo "Uso: ./scripts/migrate.sh goto VERSION"
            exit 1
        fi
        echo "🔄 Yendo a versión $VERSION..."
        migrate -path cctv_server/internal/database/migrations -database "$DB_URL" goto "$VERSION"
        echo "✅ Versión actualizada"
        ;;
    *)
        echo "❌ Acción no válida: $ACTION"
        echo ""
        echo "Uso: ./scripts/migrate.sh [acción] [valor]"
        echo ""
        echo "Acciones disponibles:"
        echo "  up [N]        - Aplicar migraciones (opcional: N migraciones)"
        echo "  down [N]      - Revertir N migraciones (default: 1)"
        echo "  create NAME   - Crear nueva migración"
        echo "  version       - Ver versión actual"
        echo "  force VERSION - Forzar versión (útil si hay errores)"
        echo "  goto VERSION  - Ir a versión específica"
        exit 1
        ;;
esac
