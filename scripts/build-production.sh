#!/bin/bash

set -e

VERSION=${1:-latest}
REGISTRY=${2:-}

echo "🔨 Construyendo imagen para producción..."

# Verificar que sqlc esté instalado
if ! command -v sqlc &> /dev/null; then
    echo "📦 Instalando sqlc..."
    go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest
fi

# Generar código con sqlc
echo "📝 Generando código con sqlc..."
sqlc generate

# Build de Docker
if [ -z "$REGISTRY" ]; then
    echo "🔨 Construyendo imagen local: symtickets-backend:$VERSION"
    docker build -f docker/backend/Dockerfile -t symtickets-backend:$VERSION .
    echo "✅ Imagen construida: symtickets-backend:$VERSION"
else
    echo "🔨 Construyendo y etiquetando imagen: $REGISTRY/symtickets-backend:$VERSION"
    docker build -f docker/backend/Dockerfile -t $REGISTRY/symtickets-backend:$VERSION .
    echo "✅ Imagen construida: $REGISTRY/symtickets-backend:$VERSION"
    echo ""
    echo "Para hacer push:"
    echo "  docker push $REGISTRY/symtickets-backend:$VERSION"
fi

echo ""
echo "✅ Build completado!"
