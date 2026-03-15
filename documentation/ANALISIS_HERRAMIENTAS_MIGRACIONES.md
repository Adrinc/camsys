# Análisis de Herramientas de Migraciones - Go

## 📋 Opciones Disponibles

### 1. goose ⭐⭐ **RECOMENDADO**

#### Ventajas ✅
- ✅ **Simple y fácil de usar**
- ✅ **CLI intuitivo**
- ✅ **Soporte para múltiples bases de datos** (PostgreSQL, MySQL, SQLite)
- ✅ **Migraciones up/down**
- ✅ **Versionado automático**
- ✅ **Integración con Go** (puede ejecutarse desde código)
- ✅ **Bueno para proyectos medianos**

#### Desventajas ⚠️
- ⚠️ Menos features avanzadas que golang-migrate
- ⚠️ Comunidad más pequeña

#### Sintaxis
```bash
# Crear migración
goose -dir migrations create nombre_migracion sql

# Aplicar migraciones
goose -dir migrations postgres "user=postgres dbname=symticketscctv sslmode=disable" up

# Revertir
goose -dir migrations postgres "..." down
```

#### Estructura de Archivos
```
migrations/
├── 00001_create_companies.sql
├── 00002_create_policies.sql
└── 00003_create_tickets.sql
```

---

### 2. golang-migrate ⭐⭐⭐ **ALTAMENTE RECOMENDADO**

#### Ventajas ✅✅
- ✅✅ **Más popular y maduro** (más stars en GitHub)
- ✅✅ **Muy robusto y confiable**
- ✅✅ **Excelente documentación**
- ✅✅ **Soporte para múltiples bases de datos**
- ✅✅ **Migraciones up/down separadas**
- ✅✅ **API para usar desde código Go**
- ✅✅ **Integración con CI/CD**
- ✅✅ **Soporte para versionado semántico**
- ✅✅ **Compatible con sqlc** (mencionado en documentación)

#### Desventajas ⚠️
- ⚠️ Sintaxis ligeramente más verbosa que goose
- ⚠️ Requiere archivos separados para up/down

#### Sintaxis
```bash
# Crear migración
migrate create -ext sql -dir migrations -seq create_companies

# Aplicar migraciones
migrate -path migrations -database "postgres://user:pass@localhost:5432/dbname?sslmode=disable" up

# Revertir
migrate -path migrations -database "..." down 1
```

#### Estructura de Archivos
```
migrations/
├── 000001_create_companies.up.sql
├── 000001_create_companies.down.sql
├── 000002_create_policies.up.sql
└── 000002_create_policies.down.sql
```

---

### 3. atlas ⚠️ **NO RECOMENDADO para este proyecto**

#### Ventajas ✅
- ✅ Moderno y type-safe
- ✅ Migraciones desde código Go
- ✅ Integración con ORMs

#### Desventajas ❌
- ❌ Más complejo de configurar
- ❌ Curva de aprendizaje más alta
- ❌ Overkill para este proyecto
- ❌ Menos maduro

---

### 4. Scripts SQL Manuales (Actual en SystemCattle) ⚠️

#### Ventajas ✅
- ✅ Control total
- ✅ Sin dependencias adicionales

#### Desventajas ❌
- ❌ No hay versionado automático
- ❌ No hay rollback fácil
- ❌ Difícil de mantener
- ❌ No hay tracking de migraciones aplicadas
- ❌ Propenso a errores

---

## 📊 Comparativa Directa

| Característica | goose | golang-migrate | atlas | Scripts Manuales |
|---------------|-------|----------------|-------|------------------|
| **Facilidad de uso** | ✅✅ Muy fácil | ✅ Fácil | ⚠️ Media | ❌ Difícil |
| **Popularidad** | ⚠️ Media | ✅✅ Alta | ⚠️ Baja | N/A |
| **Documentación** | ✅ Buena | ✅✅ Excelente | ✅ Buena | N/A |
| **Versionado** | ✅✅ Automático | ✅✅ Automático | ✅✅ Automático | ❌ Manual |
| **Rollback** | ✅✅ Fácil | ✅✅ Fácil | ✅✅ Fácil | ❌ Difícil |
| **Integración Go** | ✅✅ Sí | ✅✅ Sí | ✅✅ Sí | ❌ No |
| **CI/CD** | ✅✅ Fácil | ✅✅ Fácil | ⚠️ Fácil | ⚠️ Manual |
| **Tracking** | ✅✅ Sí | ✅✅ Sí | ✅✅ Sí | ❌ No |
| **Compatibilidad sqlc** | ✅✅ Sí | ✅✅ Sí | ✅ Sí | ✅ Sí |

---

## 🎯 Recomendación Final

### Opción 1: golang-migrate ⭐⭐⭐ **MEJOR OPCIÓN**

**Por qué:**
1. ✅ **Más popular y maduro** - Más recursos y ejemplos
2. ✅ **Mejor documentación** - Más fácil de aprender
3. ✅ **Más robusto** - Mejor para producción
4. ✅ **Compatible con sqlc** - Mencionado en su documentación
5. ✅ **Migraciones up/down separadas** - Más claro y organizado
6. ✅ **API desde Go** - Puedes ejecutar desde código
7. ✅ **Mejor para CI/CD** - Integración más fácil

**Cuándo elegir golang-migrate:**
- Proyectos que necesitan robustez
- Equipos que valoran documentación
- Integración con CI/CD
- Proyectos a largo plazo

---

### Opción 2: goose ⭐⭐ **BUENA ALTERNATIVA**

**Por qué:**
1. ✅ **Más simple** - Sintaxis más corta
2. ✅ **Un solo archivo por migración** - Menos archivos
3. ✅ **Fácil de usar** - Curva de aprendizaje menor

**Cuándo elegir goose:**
- Proyectos más pequeños
- Equipos que prefieren simplicidad
- Migraciones más simples

---

## 💡 Recomendación Específica para SymTickets CCTV

### ✅ **golang-migrate es la mejor opción**

**Razones:**
1. ✅ Proyecto a largo plazo (necesita robustez)
2. ✅ Compatible con sqlc (ya lo estás usando)
3. ✅ Mejor para CI/CD (ya tienes Docker configurado)
4. ✅ Migraciones up/down separadas (más claro)
5. ✅ Mejor documentación y comunidad
6. ✅ Ya mencionado en tu documentación de sqlc

---

## 🚀 Implementación con golang-migrate

### 1. Instalación

```bash
go install -tags 'postgres' github.com/golang-migrate/migrate/v4/cmd/migrate@latest
```

### 2. Crear Migración

```bash
migrate create -ext sql -dir migrations -seq create_multi_tenant_schema
```

Esto crea:
- `migrations/000001_create_multi_tenant_schema.up.sql`
- `migrations/000001_create_multi_tenant_schema.down.sql`

### 3. Ejecutar Migraciones

```bash
# Aplicar todas
migrate -path migrations \
  -database "postgres://user:pass@localhost:5432/symticketscctv?sslmode=disable" \
  up

# Ver versión actual
migrate -path migrations -database "..." version

# Revertir última migración
migrate -path migrations -database "..." down 1

# Ir a versión específica
migrate -path migrations -database "..." goto 5
```

### 4. Integración con Docker

```yaml
# docker-compose.yml
services:
  migrate:
    image: migrate/migrate:latest
    command:
      - "-path=/migrations"
      - "-database=postgresql://${DB_USER}:${DB_PASSWORD}@postgres:5432/${DB_NAME}?sslmode=disable"
      - "up"
    volumes:
      - ./migrations:/migrations
    depends_on:
      postgres:
        condition: service_healthy
```

---

## 📝 Estructura Recomendada

```
symtickets-backend/
├── migrations/
│   ├── 000001_create_multi_tenant_schema.up.sql
│   ├── 000001_create_multi_tenant_schema.down.sql
│   ├── 000002_add_indexes.up.sql
│   ├── 000002_add_indexes.down.sql
│   └── ...
├── internal/
│   └── db/
│       ├── queries/          # sqlc queries
│       └── generated/        # sqlc código generado
└── sqlc.yaml
```

---

## ✅ Conclusión

### Recomendación: **golang-migrate** ⭐⭐⭐

**Para SymTickets CCTV:**
- ✅ Más robusto y maduro
- ✅ Mejor documentación
- ✅ Compatible con sqlc
- ✅ Ideal para proyectos a largo plazo
- ✅ Mejor para CI/CD

**goose es una buena alternativa** si prefieres simplicidad, pero golang-migrate es la mejor opción para este proyecto.

---

*Documento creado: Enero 2026*  
*Versión: 1.0*
