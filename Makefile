.PHONY: sqlc-generate sqlc-vet sqlc-verify migrate-up migrate-down migrate-create migrate-version all

# Generar código desde queries SQL
sqlc-generate:
	@echo "🔧 Generando código desde queries SQL..."
	sqlc generate
	@echo "✅ Código generado exitosamente"

# Validar queries sin generar código
sqlc-vet:
	@echo "🔍 Validando queries SQL..."
	sqlc vet

# Verificar configuración
sqlc-verify:
	@echo "🔍 Verificando configuración de sqlc..."
	sqlc compile

# Migraciones de base de datos (requiere golang-migrate)
migrate-up:
	@echo "📦 Ejecutando migraciones..."
	@./scripts/migrate.sh up

migrate-down:
	@echo "📦 Revirtiendo última migración..."
	@./scripts/migrate.sh down

migrate-create:
	@echo "📝 Creando nueva migración..."
	@read -p "Nombre de la migración: " name; \
	./scripts/migrate.sh create $$name

migrate-version:
	@echo "📋 Versión actual:"
	@./scripts/migrate.sh version

# Generar y verificar
all: sqlc-vet sqlc-generate
	@echo "✅ Todo listo!"
