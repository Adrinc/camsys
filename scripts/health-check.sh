#!/bin/bash

set -e

echo "🏥 Verificando salud de los servicios..."
echo ""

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
    echo "❌ Backend API: ERROR (puede que no esté iniciado)"
    exit 1
fi

echo ""
echo "✅ Todos los servicios están saludables"
