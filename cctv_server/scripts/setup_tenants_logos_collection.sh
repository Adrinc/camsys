#!/bin/bash

# Script to create tenants_logos collection in PocketBase

echo "🏗️  Configurando Colección Logos de Empresas en Pocketbase"
echo "=========================================================="

POCKETBASE_URL="http://127.0.0.1:8090"

# Check if PB is running
if ! curl -s "$POCKETBASE_URL/api/health" > /dev/null; then
    echo "❌ Error: Pocketbase is not running at $POCKETBASE_URL"
    echo "Please ensure PocketBase is running."
    exit 1
fi

echo "✅ Pocketbase is accessible"

COLLECTION_SCHEMA='{
    "name": "tenants_logos",
    "type": "base",
    "system": false,
    "schema": [
        {
            "id": "field_tenant_id",
            "name": "tenant_id",
            "type": "text",
            "required": true,
            "options": {
                "min": 1,
                "max": null,
                "pattern": ""
            }
        },
        {
            "id": "field_file",
            "name": "file",
            "type": "file",
            "required": true,
            "options": {
                "maxSelect": 1,
                "maxSize": 10485760,
                "mimeTypes": [
                    "image/jpeg",
                    "image/png",
                    "image/gif",
                    "image/webp",
                    "image/svg+xml"
                ],
                "thumbs": ["100x100", "200x200"],
                "protected": false
            }
        },
        {
            "id": "field_description",
            "name": "description",
            "type": "text",
            "required": false,
            "options": {
                "min": null,
                "max": null,
                "pattern": ""
            }
        }
    ],
    "listRule": "",
    "viewRule": "",
    "createRule": "",
    "updateRule": "",
    "deleteRule": ""
}'

echo ""
echo "📋 To create the collection manually via Admin UI:"
echo "1. Go to http://127.0.0.1:8090/_/"
echo "2. Click 'New Collection'"
echo "3. Name: tenants_logos"
echo "4. Add fields:"
echo "   - tenant_id (text, required)"
echo "   - file (file, required, max 10MB, image types only)"
echo "   - description (text, optional)"
echo ""
echo "📦 Or use this JSON for import:"
echo "$COLLECTION_SCHEMA"
echo ""

# Attempt authentication and creation
ADMIN_EMAIL="admin@symtickets.com"
ADMIN_PASSWORD="symtickets2026"

echo "🔐 Authenticating..."
AUTH_RESPONSE=$(curl -s -X POST "$POCKETBASE_URL/api/admins/auth-with-password" \
    -H "Content-Type: application/json" \
    -d "{
        \"identity\": \"$ADMIN_EMAIL\",
        \"password\": \"$ADMIN_PASSWORD\"
    }")

TOKEN=$(echo "$AUTH_RESPONSE" | grep -o '"token":"[^"]*' | cut -d'"' -f4)

if [ -z "$TOKEN" ]; then
    echo "⚠️  Could not authenticate with default credentials."
    echo "Please create the collection manually using the JSON above."
else
    echo "✅ Authenticated! Creating collection..."
    RESULT=$(curl -s -X POST "$POCKETBASE_URL/api/collections" \
        -H "Content-Type: application/json" \
        -H "Authorization: $TOKEN" \
        -d "$COLLECTION_SCHEMA")
    
    if echo "$RESULT" | grep -q '"id"'; then
        echo "✅ Collection 'tenants_logos' created successfully!"
    else
        if echo "$RESULT" | grep -q 'already exists'; then
            echo "ℹ️  Collection 'tenants_logos' already exists."
        else
            echo "⚠️  Result: $RESULT"
            echo ""
            echo "Please create the collection manually via Admin UI at http://127.0.0.1:8090/_/"
        fi
    fi
fi

echo ""
echo "Done."
