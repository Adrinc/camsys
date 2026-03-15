# Guía de Ejecución de Migraciones Multi-Tenant

## 📋 Requisitos Previos

### 1. Instalar golang-migrate

```bash
# macOS con Homebrew
brew install golang-migrate

# Linux (Ubuntu/Debian)
curl -L https://github.com/golang-migrate/migrate/releases/download/v4.15.2/migrate.linux-amd64.tar.gz | tar xvz
sudo mv migrate /usr/local/bin/

# Verificar instalación
migrate -version
```

### 2. PostgreSQL 16 Corriendo

```bash
# Con Docker (recomendado)
docker-compose up -d postgres

# O verificar conexión
psql -h localhost -U postgres -p 5433 -d symtickets
```

### 3. Variables de Entorno

```bash
# .env.local o export variables
export DATABASE_URL="postgres://postgres:joselo1341@localhost:5433/symtickets?sslmode=disable"
export MIGRATE_PATH="./database/migrations"
```

---

## 🚀 Ejecución de Migraciones

### Paso 1: Crear Base de Datos (si no existe)

```bash
# Conectarse a PostgreSQL
psql -h localhost -U postgres -p 5433

# En psql
CREATE DATABASE symtickets OWNER postgres;
\c symtickets
\q
```

### Paso 2: Ejecutar Migraciones

```bash
# Desde la raíz del proyecto
cd /Users/joslop/Documents/CBLUNA/proyectos/symticketscctv

# Ver estado actual
migrate -path database/migrations \
  -database "postgres://postgres:joselo1341@localhost:5433/symtickets?sslmode=disable" \
  version

# Ejecutar migraciones (up)
migrate -path database/migrations \
  -database "postgres://postgres:joselo1341@localhost:5433/symtickets?sslmode=disable" \
  up

# Resultado esperado
# [migrator] applying database migrations
# [migrator] Applying migration: 000002_multi_tenant
# [migrator] Applied migration: 000002_multi_tenant
```

### Paso 3: Verificar Ejecución

```bash
# Conectarse a la BD
psql -h localhost -U postgres -p 5433 -d symtickets

# Listar tablas
\dt

# Resultado esperado:
# public | companies        | table | postgres
# public | company_users    | table | postgres
# public | users            | table | postgres
# public | tickets          | table | postgres
# public | policies         | table | postgres
# public | clients          | table | postgres
# public | equipment        | table | postgres
# public | schema_migrations| table | postgres
```

---

## ✅ Validar Schema Multi-Tenant

### Opción 1: Script SQL de Validación (Recomendado)

```bash
# Ejecutar script de validación
psql -h localhost -U postgres -p 5433 -d symtickets \
  -f database/validate_multitenant_schema.sql

# Este script mostrará:
# ✅ Todas las tablas creadas
# ✅ Todas las columnas company_id
# ✅ Todas las Foreign Keys
# ✅ Todos los índices
# ✅ Todos los triggers
# ✅ Verificación de cascadas
```

### Opción 2: Verificaciones Manuales

```bash
# Conectarse a la BD
psql -h localhost -U postgres -p 5433 -d symtickets

-- 1. Verificar tabla companies
\d companies
-- Debe mostrar:
-- id, name, rfc, email, plan_type, subscription_status, etc.

-- 2. Verificar tabla company_users
\d company_users
-- Debe mostrar:
-- company_id, user_id, role, status, permissions

-- 3. Verificar tabla tickets con company_id
\d tickets
-- Debe mostrar:
-- id, company_id, policy_id, client_id, title, status, priority, etc.

-- 4. Verificar índices en tickets
\di idx_tickets_company_*
-- Debe mostrar:
-- idx_tickets_company_id
-- idx_tickets_company_status
-- idx_tickets_company_priority
-- idx_tickets_company_created_at
-- idx_tickets_company_technician

-- 5. Verificar Foreign Keys
SELECT constraint_name, table_name, referenced_table_name
FROM information_schema.referential_constraints
WHERE constraint_schema = 'public'
ORDER BY table_name;

-- 6. Contar triggers
SELECT trigger_name, event_object_table
FROM information_schema.triggers
WHERE trigger_schema = 'public';

-- 7. Salir
\q
```

---

## 📊 Verificación de Integridad Detallada

### 1. Verificar Tabla companies

```sql
-- Listar todas las compañías
SELECT 
    id, 
    name, 
    rfc, 
    plan_type, 
    subscription_status,
    created_at
FROM companies;

-- Crear una compañía de prueba
INSERT INTO companies (name, rfc, email, plan_type)
VALUES (
    'Test Company A',
    'RFC123456789',
    'info@testcompanya.mx',
    'professional'
) RETURNING id, name, rfc;
```

### 2. Verificar Aislamiento Multi-Tenant

```sql
-- Crear dos compañías
INSERT INTO companies (name, rfc, email)
VALUES ('Company A', 'RFC111111111', 'a@test.mx'),
       ('Company B', 'RFC222222222', 'b@test.mx')
RETURNING id, name;

-- Crear usuarios (tomar IDs de arriba como $1, $2)
INSERT INTO users (email, password_hash, name)
VALUES ('user_a@test.mx', 'hash_a', 'User A'),
       ('user_b@test.mx', 'hash_b', 'User B')
RETURNING id, email;

-- Asignar usuarios a compañías (usar IDs de arriba)
INSERT INTO company_users (company_id, user_id, role)
VALUES ('$company_a_id', '$user_a_id', 'admin'),
       ('$company_b_id', '$user_b_id', 'admin');

-- Crear clientes en cada compañía
INSERT INTO clients (company_id, name, email)
VALUES ('$company_a_id', 'Client A1', 'c1@test.mx'),
       ('$company_b_id', 'Client B1', 'c2@test.mx');

-- Crear pólizas
INSERT INTO policies (company_id, policy_number, client_id, start_date, end_date)
VALUES ('$company_a_id', 'POL-A-001', '$client_a1_id', NOW()::date, (NOW() + interval '1 year')::date),
       ('$company_b_id', 'POL-B-001', '$client_b1_id', NOW()::date, (NOW() + interval '1 year')::date);

-- Crear equipos
INSERT INTO equipment (company_id, policy_id, equipment_type, brand, serial_number, location_name)
VALUES ('$company_a_id', '$policy_a_id', 'camera', 'Hikvision', 'SN-A-001', 'Oficina A'),
       ('$company_b_id', '$policy_b_id', 'camera', 'Dahua', 'SN-B-001', 'Oficina B');

-- ✅ VALIDACIÓN: Consultas filtradas por company_id
-- Usuario de Company A solo ve sus datos
SELECT * FROM tickets WHERE company_id = '$company_a_id';  -- Solo tickets de A
SELECT * FROM equipment WHERE company_id = '$company_a_id';  -- Solo equipos de A

-- ❌ VALIDACIÓN: Consulta sin company_id (NUNCA USAR EN PRODUCCIÓN)
SELECT * FROM tickets;  -- ⚠️ Expone datos de todas las compañías
```

### 3. Verificar Índices y Rendimiento

```sql
-- Listar todos los índices
\d+ tickets
-- Debe mostrar:
-- "idx_tickets_company_id" btree (company_id)
-- "idx_tickets_company_status" btree (company_id, status)
-- "idx_tickets_company_priority" btree (company_id, priority DESC)
-- "idx_tickets_company_created_at" btree (company_id, created_at DESC)
-- "idx_tickets_company_technician" btree (company_id, technician_id)

-- Explicar query con índices
EXPLAIN ANALYZE
SELECT * FROM tickets
WHERE company_id = '123e4567-e89b-12d3-a456-426614174000'
  AND status = 'pending'
ORDER BY priority DESC, created_at ASC;

-- Debe mostrar "Seq Scan" → "Index Scan" en plan de ejecución
```

### 4. Verificar Triggers y Auditoría

```sql
-- Crear un ticket e insertar
INSERT INTO tickets (company_id, policy_id, client_id, title, status)
VALUES ('$company_id', '$policy_id', '$client_id', 'Test Ticket', 'pending')
RETURNING id, created_at, updated_at;

-- Actualizar el ticket
UPDATE tickets
SET title = 'Updated Title'
WHERE id = '$ticket_id';

-- Verificar que updated_at cambió automáticamente
SELECT id, title, created_at, updated_at FROM tickets WHERE id = '$ticket_id';
-- ✅ updated_at debe ser más reciente que created_at
```

### 5. Verificar Cascadas

```sql
-- Crear compañía con datos relacionados
INSERT INTO companies (name) VALUES ('Test Cascade') RETURNING id;
-- (usar $company_id)

INSERT INTO users (email, password_hash, name) VALUES 
  ('user@cascade.test', 'hash', 'Test User') RETURNING id;
-- (usar $user_id)

INSERT INTO company_users (company_id, user_id, role)
VALUES ('$company_id', '$user_id', 'admin');

INSERT INTO clients (company_id, name, email)
VALUES ('$company_id', 'Cascade Client', 'client@cascade.test') RETURNING id;
-- (usar $client_id)

INSERT INTO policies (company_id, policy_number, client_id, start_date, end_date)
VALUES ('$company_id', 'CASCADE-POL-001', '$client_id', NOW()::date, (NOW() + interval '1 year')::date) RETURNING id;
-- (usar $policy_id)

INSERT INTO equipment (company_id, policy_id, equipment_type, serial_number)
VALUES ('$company_id', '$policy_id', 'camera', 'SN-CASCADE-001');

-- Eliminar la compañía (ON DELETE CASCADE)
DELETE FROM companies WHERE id = '$company_id';

-- ✅ VALIDACIÓN: Verificar que todos los datos relacionados fueron eliminados
SELECT COUNT(*) FROM company_users WHERE company_id = '$company_id';  -- 0
SELECT COUNT(*) FROM policies WHERE company_id = '$company_id';  -- 0
SELECT COUNT(*) FROM clients WHERE company_id = '$company_id';  -- 0
SELECT COUNT(*) FROM equipment WHERE company_id = '$company_id';  -- 0
```

---

## 🔄 Rollback de Migraciones (si es necesario)

```bash
# Ver versión actual
migrate -path database/migrations \
  -database "postgres://postgres:joselo1341@localhost:5433/symtickets?sslmode=disable" \
  version

# Revertir última migración
migrate -path database/migrations \
  -database "postgres://postgres:joselo1341@localhost:5433/symtickets?sslmode=disable" \
  down 1

# Revertir todas
migrate -path database/migrations \
  -database "postgres://postgres:joselo1341@localhost:5433/symtickets?sslmode=disable" \
  down

# Volver a ejecutar
migrate -path database/migrations \
  -database "postgres://postgres:joselo1341@localhost:5433/symtickets?sslmode=disable" \
  up
```

---

## 🧪 Testing de Multi-Tenancy

### Test: Aislamiento de Datos

```sql
-- Conectarse como usuario de Company A
-- (en aplicación, esto sería a través del JWT)

-- Usuario A solo ve sus datos
SELECT * FROM tickets WHERE company_id = 'company-a-id';
-- ✅ Solo tickets de A

-- Usuario A NO puede ver datos de Company B (validado en aplicación)
SELECT * FROM tickets WHERE company_id = 'company-b-id';
-- ❌ Debe ser rechazado por middleware
```

### Test: Integridad Referencial

```sql
-- Intentar crear ticket sin política válida (debe fallar)
INSERT INTO tickets (company_id, policy_id, client_id, title)
VALUES ('company-a-id', 'policy-from-company-b-id', 'client-a', 'Invalid');
-- ❌ Error: FK constraint violation (si policy es de otra compañía)
```

### Test: Soft Deletes

```sql
-- Soft delete de compañía
UPDATE companies
SET deleted_at = NOW()
WHERE id = 'company-id';

-- Verificar que aparece en lista general (con deleted_at)
SELECT * FROM companies WHERE id = 'company-id';

-- Verificar que lista de activas no lo incluye
SELECT * FROM companies WHERE deleted_at IS NULL;
```

---

## 📝 Checklist de Validación

- [ ] Base de datos `symtickets` creada
- [ ] Migraciones ejecutadas (`migrate up`)
- [ ] 7 tablas principales creadas:
  - [ ] companies
  - [ ] users
  - [ ] company_users
  - [ ] tickets
  - [ ] policies
  - [ ] clients
  - [ ] equipment
- [ ] Todas las tablas de negocio tienen `company_id`
- [ ] Índices compuestos con `company_id` creados
- [ ] Foreign Keys configurados con ON DELETE CASCADE
- [ ] Triggers para `updated_at` funcionando
- [ ] Soft deletes en `companies` funcionando
- [ ] Script de validación ejecutado sin errores
- [ ] Pruebas de aislamiento multi-tenant pasadas
- [ ] `sqlc generate` ejecutado y código generado

---

## 🆘 Troubleshooting

### Error: "Database does not exist"

```bash
# Solución: Crear la base de datos
psql -h localhost -U postgres -p 5433 -c "CREATE DATABASE symtickets;"
```

### Error: "Permission denied for schema public"

```bash
# Solución: Cambiar propietario
psql -h localhost -U postgres -p 5433 -d symtickets \
  -c "ALTER SCHEMA public OWNER TO postgres;"
```

### Error: "Table already exists"

```bash
# Solución: Rollback y retry
migrate -path database/migrations \
  -database "postgres://..." down 1
migrate -path database/migrations \
  -database "postgres://..." up
```

### Índices no funcionando

```sql
-- Rebuilder índices
REINDEX TABLE tickets;
REINDEX TABLE policies;
REINDEX TABLE equipment;
REINDEX TABLE clients;
```

---

## 🎯 Próximos Pasos

1. ✅ Ejecutar migraciones
2. ✅ Validar schema
3. ➡️ **Ejecutar `sqlc generate`** para generar código Go
4. ➡️ Implementar middleware de tenant
5. ➡️ Crear tests de aislamiento
6. ➡️ Desplegar a staging

---

Última actualización: Enero 2026
