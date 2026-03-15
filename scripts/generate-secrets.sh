#!/bin/bash

echo "🔐 Generando secretos seguros para producción..."
echo ""

# Generar JWT Secret (64 caracteres)
JWT_SECRET=$(openssl rand -hex 32)
echo "JWT_SECRET=$JWT_SECRET"
echo ""

# Generar DB Password (32 caracteres)
DB_PASSWORD=$(openssl rand -base64 24 | tr -d "=+/" | cut -c1-32)
echo "DB_PASSWORD=$DB_PASSWORD"
echo ""

# Generar PocketBase password
POCKETBASE_PASSWORD=$(openssl rand -base64 16 | tr -d "=+/" | cut -c1-24)
echo "POCKETBASE_PASSWORD=$POCKETBASE_PASSWORD"
echo ""

echo "✅ Secretos generados. Guarda estos valores de forma segura!"
echo ""
echo "⚠️  IMPORTANTE:"
echo "  1. Copia estos valores a tu archivo .env de producción"
echo "  2. NO commitees estos valores al repositorio"
echo "  3. Usa un gestor de secretos (AWS Secrets Manager, HashiCorp Vault, etc.) en producción"
