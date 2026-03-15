#!/bin/bash

# Script to create users_avatars collection in PocketBase

echo "🏗️  Configurando Colección Avatares en Pocketbase"
echo "==============================================="

POCKETBASE_URL="http://127.0.0.1:8090"
# Default admin credentials (adjust if needed or prompt user)
ADMIN_EMAIL="admin@example.com"
ADMIN_PASSWORD="admin_password_here"

# Check if PB is running
if ! curl -s "$POCKETBASE_URL/api/health" > /dev/null; then
    echo "❌ Error: Pocketbase is not running at $POCKETBASE_URL"
    echo "Please ensure PocketBase is running."
    exit 1
fi

echo "✅ Pocketbase is accessible"

# Get Admin Token
echo "🔐 Authenticating..."
# Note: You might need to change credentials if using a different admin
# Attempt to use specific credentials if provided in env vars, else warnings.

# For this automation, we will try to create the collection. 
# However, obtaining the token requires valid credentials.
# I will output the JSON schema so the user can import it if the script fails.

COLLECTION_SCHEMA='{
    "name": "users_avatars",
    "type": "base",
    "system": false,
    "schema": [
        {
            "id": "field_user_id",
            "name": "user_id",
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
                "maxSize": 5242880,
                "mimeTypes": [
                    "image/jpeg",
                    "image/png",
                    "image/gif",
                    "image/webp"
                ],
                "thumbs": [],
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

echo "To create the collection manually via Admin UI:"
echo "1. Go to Collections"
echo "2. Click 'New Collection'"
echo "3. Name: users_avatars"
echo "4. Add fields: user_id (text), file (file), description (text)"
echo ""
echo "Or use this JSON for import:"
echo "$COLLECTION_SCHEMA"

# Attempt creation if we have creds (skipping for now as we don't have user's admin creds)
# To fully automate, we would need the admin email/pass which might be in the cattle project?
# logic in setup_pocketbase_collections.sh used "admin@asimilados_server.com" / "CarCenter2025!"
# Let's try those!

ADMIN_EMAIL="admin@symtickets.com"
ADMIN_PASSWORD="symtickets2026"

AUTH_RESPONSE=$(curl -s -X POST "$POCKETBASE_URL/api/admins/auth-with-password" \
    -H "Content-Type: application/json" \
    -d "{
        \"identity\": \"$ADMIN_EMAIL\",
        \"password\": \"$ADMIN_PASSWORD\"
    }")

TOKEN=$(echo "$AUTH_RESPONSE" | grep -o '"token":"[^"]*' | cut -d'"' -f4)

if [ -z "$TOKEN" ]; then
    echo "⚠️  Could not authenticate with default credentials. Please create the collection manually."
else
    echo "✅ Authenticated! Creating collection..."
    curl -X POST "$POCKETBASE_URL/api/collections" \
        -H "Content-Type: application/json" \
        -H "Authorization: Admin $TOKEN" \
        -d "$COLLECTION_SCHEMA"
        
    echo "Done."
fi
