#!/bin/bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SERVER_DIR="$ROOT_DIR/cctv_server"
MIGRATIONS_DIR="$SERVER_DIR/internal/database/migrations"

DATABASE_PORT="${DATABASE_PORT:-5437}"
REDIS_PORT="${REDIS_PORT:-6379}"
NATS_CLIENT_PORT="${NATS_CLIENT_PORT:-4222}"
NATS_MONITOR_PORT="${NATS_MONITOR_PORT:-8222}"
MINIO_API_PORT="${MINIO_API_PORT:-9007}"
MINIO_CONSOLE_PORT="${MINIO_CONSOLE_PORT:-9008}"
PGADMIN_PORT="${PGADMIN_PORT:-5057}"
POCKETBASE_PORT="${POCKETBASE_PORT:-8097}"
SERVER_PORT="${SERVER_PORT:-8081}"

DATABASE_USER="${DATABASE_USER:-postgres}"
DATABASE_PASSWORD="${DATABASE_PASSWORD:-joselo1341}"
DATABASE_NAME="${DATABASE_NAME:-symtickets}"
MINIO_ACCESS_KEY="${MINIO_ACCESS_KEY:-minioadmin}"
MINIO_SECRET_KEY="${MINIO_SECRET_KEY:-minioadmin}"
MINIO_BUCKET="${MINIO_BUCKET:-symtickets}"

SEED_DEMO=false
BOOTSTRAP_CLAUDE=false
WITH_LEGACY=false

usage() {
  cat <<EOF
Uso:
  $(basename "$0") [opciones]

Opciones:
  --seed-demo           Carga tenant y usuarios demo si no existen
  --bootstrap-claude    Registra Claude para el tenant demo si ANTHROPIC_API_KEY esta disponible
  --with-legacy         Levanta PocketBase legacy tambien
  --help                Muestra esta ayuda

Puertos por defecto:
  PostgreSQL: $DATABASE_PORT
  MinIO API: $MINIO_API_PORT
  MinIO Console: $MINIO_CONSOLE_PORT
  Backend API: $SERVER_PORT

Variables utiles:
  DATABASE_PORT, MINIO_API_PORT, MINIO_CONSOLE_PORT, PGADMIN_PORT, SERVER_PORT
  ANTHROPIC_API_KEY
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --seed-demo)
      SEED_DEMO=true
      shift
      ;;
    --bootstrap-claude)
      BOOTSTRAP_CLAUDE=true
      shift
      ;;
    --with-legacy)
      WITH_LEGACY=true
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      echo "Opcion no reconocida: $1" >&2
      usage
      exit 1
      ;;
  esac
done

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Falta el comando requerido: $1" >&2
    exit 1
  fi
}

find_migrate() {
  if command -v migrate >/dev/null 2>&1; then
    command -v migrate
    return 0
  fi
  if [[ -x "$HOME/go/bin/migrate" ]]; then
    echo "$HOME/go/bin/migrate"
    return 0
  fi
  return 1
}

wait_for_postgres() {
  echo "Esperando PostgreSQL en puerto $DATABASE_PORT..."
  for _ in $(seq 1 30); do
    if PGPASSWORD="$DATABASE_PASSWORD" psql -h localhost -p "$DATABASE_PORT" -U "$DATABASE_USER" -d postgres -c "select 1" >/dev/null 2>&1; then
      echo "PostgreSQL listo."
      return 0
    fi
    sleep 2
  done
  echo "PostgreSQL no respondio a tiempo." >&2
  exit 1
}

ensure_env_file() {
  if [[ ! -f "$SERVER_DIR/.env" && -f "$SERVER_DIR/.env.example" ]]; then
    cp "$SERVER_DIR/.env.example" "$SERVER_DIR/.env"
    echo "Se creo cctv_server/.env desde .env.example"
  fi
}

apply_migrations() {
  local migrate_bin
  migrate_bin="$(find_migrate)" || {
    echo "No se encontro golang-migrate. Instala 'migrate' o coloca el binario en \$HOME/go/bin/migrate" >&2
    exit 1
  }

  local database_url
  database_url="postgres://${DATABASE_USER}:${DATABASE_PASSWORD}@localhost:${DATABASE_PORT}/${DATABASE_NAME}?sslmode=disable"

  echo "Aplicando migraciones..."
  "$migrate_bin" -path "$MIGRATIONS_DIR" -database "$database_url" up || {
    local status=$?
    if [[ $status -ne 0 ]]; then
      echo "La migracion devolvio estado $status. Si el esquema ya estaba al dia, revisa el mensaje anterior." >&2
      exit $status
    fi
  }
}

seed_demo_data() {
  echo "Sembrando tenant demo..."
  PGPASSWORD="$DATABASE_PASSWORD" psql \
    -h localhost \
    -p "$DATABASE_PORT" \
    -U "$DATABASE_USER" \
    -d "$DATABASE_NAME" \
    -f "$SERVER_DIR/scripts/seed_test_data.sql"
}

bootstrap_claude() {
  if [[ -z "${ANTHROPIC_API_KEY:-}" ]]; then
    echo "ANTHROPIC_API_KEY no esta definida. Se omite bootstrap de Claude."
    return 0
  fi

  echo "Registrando Claude para el tenant demo..."
  (
    cd "$SERVER_DIR"
    DATABASE_URL="postgres://${DATABASE_USER}:${DATABASE_PASSWORD}@localhost:${DATABASE_PORT}/${DATABASE_NAME}?sslmode=disable" \
      go run ./scripts/bootstrap_anthropic_model \
      --tenant-id "550e8400-e29b-41d4-a716-446655440000" \
      --name "Claude Inventory Assistant" \
      --model "claude-sonnet-4-5-20250929" \
      --set-default
  )
}

start_compose() {
  echo "Levantando infraestructura Docker..."
  export DATABASE_PORT REDIS_PORT NATS_CLIENT_PORT NATS_MONITOR_PORT
  export MINIO_API_PORT MINIO_CONSOLE_PORT PGADMIN_PORT POCKETBASE_PORT
  export DATABASE_USER DATABASE_PASSWORD DATABASE_NAME
  export MINIO_ACCESS_KEY MINIO_SECRET_KEY MINIO_BUCKET

  local services=(postgres valkey nats minio pgadmin)
  if [[ "$WITH_LEGACY" == "true" ]]; then
    docker compose --profile legacy up -d "${services[@]}" pocketbase
  else
    docker compose up -d "${services[@]}"
  fi
}

print_summary() {
  cat <<EOF

Backend listo para pruebas:
  API:            http://127.0.0.1:${SERVER_PORT}
  Swagger:        http://127.0.0.1:${SERVER_PORT}/swagger/index.html
  Health:         http://127.0.0.1:${SERVER_PORT}/health
  PostgreSQL:     localhost:${DATABASE_PORT}
  MinIO API:      http://127.0.0.1:${MINIO_API_PORT}
  MinIO Console:  http://127.0.0.1:${MINIO_CONSOLE_PORT}
  PgAdmin:        http://127.0.0.1:${PGADMIN_PORT}

Credenciales demo:
  email: admin@demo.com
  password: Password123!

Para detener infraestructura:
  cd "$ROOT_DIR" && docker compose down
EOF
}

require_cmd docker
require_cmd psql
require_cmd go

ensure_env_file

cd "$ROOT_DIR"
start_compose
wait_for_postgres
apply_migrations

if [[ "$SEED_DEMO" == "true" ]]; then
  seed_demo_data
fi

if [[ "$BOOTSTRAP_CLAUDE" == "true" ]]; then
  bootstrap_claude
fi

print_summary

echo ""
echo "Iniciando backend Go en foreground..."
echo ""

cd "$SERVER_DIR"
export DATABASE_HOST=localhost
export DATABASE_PORT
export DATABASE_USER
export DATABASE_PASSWORD
export DATABASE_NAME
export DATABASE_URL="postgres://${DATABASE_USER}:${DATABASE_PASSWORD}@localhost:${DATABASE_PORT}/${DATABASE_NAME}?sslmode=disable"
export REDIS_HOST=localhost
export REDIS_PORT
export MINIO_ENDPOINT="localhost:${MINIO_API_PORT}"
export MINIO_BASE_URL="http://localhost:${MINIO_API_PORT}"
export MINIO_ACCESS_KEY
export MINIO_SECRET_KEY
export MINIO_BUCKET
export SERVER_PORT
export POCKETBASE_URL="http://127.0.0.1:${POCKETBASE_PORT}"

go run ./cmd/main.go
