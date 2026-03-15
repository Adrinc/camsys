#!/bin/bash
# start_pocketbase.sh - Script para iniciar PocketBase

set -e

POCKETBASE_DIR="$(cd "$(dirname "$0")/../cctv_server/pocketbase" && pwd)"

echo "🚀 Iniciando PocketBase..."
echo "📁 Directorio: $POCKETBASE_DIR"

cd "$POCKETBASE_DIR"

# Verificar que el binario existe
if [ ! -f "./pocketbase" ]; then
    echo "❌ Error: No se encontró el binario de PocketBase"
    echo "Por favor descarga PocketBase desde: https://pocketbase.io/docs/"
    exit 1
fi

echo ""
echo "📋 Información de PocketBase:"
echo "  - Admin UI: http://127.0.0.1:8090/_/"
echo "  - API: http://127.0.0.1:8090/api/"
echo "  - Credenciales: admin@symtickets.com / symtickets2026"
echo ""
echo "Para detener: Ctrl+C"
echo ""

# Iniciar PocketBase
./pocketbase serve --http=127.0.0.1:8090
