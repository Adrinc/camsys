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

# Verificar que PostgreSQL esté saludable
until docker-compose exec -T postgres pg_isready -U postgres > /dev/null 2>&1; do
    echo "⏳ Esperando PostgreSQL..."
    sleep 2
done

echo "✅ PostgreSQL está listo!"

# Ejecutar migraciones (si existe el servicio migrate)
if docker-compose config --services | grep -q migrate; then
    echo "📦 Ejecutando migraciones..."
    docker-compose run --rm migrate
fi

# Iniciar backend
echo "🚀 Iniciando backend..."
docker-compose up -d backend

echo ""
echo "✅ Setup completado!"
echo ""
echo "📋 Servicios disponibles:"
echo "  - Backend API: http://localhost:8080"
echo "  - Health Check: http://localhost:8080/health"
echo "  - Swagger: http://localhost:8080/swagger/index.html"
echo "  - PostgreSQL: localhost:5432"
echo ""
echo "Para ver logs: docker-compose logs -f"
echo "Para detener: docker-compose down"
