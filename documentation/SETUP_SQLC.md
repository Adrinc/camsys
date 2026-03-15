# Setup Inicial de sqlc - SymTickets CCTV

## ✅ Configuración Completada

He configurado sqlc en el proyecto. Aquí está lo que se ha creado:

---

## 📁 Estructura Creada

```
symticketscctv/
├── sqlc.yaml                    # ✅ Configuración de sqlc
├── Makefile                     # ✅ Comandos útiles
├── .gitignore                   # ✅ Actualizado (ignora generated/)
├── internal/
│   └── db/
│       ├── queries/            # ✅ Queries SQL
│       │   ├── policies.sql    # ✅ Queries de pólizas
│       │   ├── tickets.sql     # ✅ Queries de tickets
│       │   ├── equipment.sql   # ✅ Queries de equipos
│       │   └── invoices.sql    # ✅ Queries de facturas
│       └── generated/          # ⚠️ Código generado (se crea con sqlc generate)
└── migrations/                  # 📝 Aquí van las migraciones SQL
```

---

## 🚀 Próximos Pasos

### 1. Instalar sqlc

```bash
go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest
```

### 2. Verificar instalación

```bash
sqlc version
```

### 3. Crear migraciones SQL

Necesitas crear las migraciones SQL que definen el esquema de la base de datos. Las queries de sqlc necesitan el esquema para generar código type-safe.

**Ejemplo de migración inicial:**

```sql
-- migrations/001_initial.up.sql
CREATE SCHEMA IF NOT EXISTS cctv;

CREATE TABLE cctv.companies (
    company_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    rfc VARCHAR(20) UNIQUE,
    email VARCHAR(255),
    phone VARCHAR(20),
    address TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE cctv.policies (
    policy_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    policy_number VARCHAR(50) UNIQUE NOT NULL,
    company_id UUID NOT NULL REFERENCES cctv.companies(company_id),
    plan_id UUID,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'active',
    annual_cost DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ... más tablas
```

### 4. Generar código

Una vez que tengas las migraciones:

```bash
# Validar queries
sqlc vet

# Generar código
sqlc generate

# O usar el Makefile
make sqlc-generate
```

Esto generará código type-safe en `internal/db/generated/`

### 5. Instalar dependencias necesarias

```bash
go get github.com/jackc/pgx/v5
go get github.com/jackc/pgx/v5/stdlib
```

---

## 📝 Queries Incluidas

### Policies (Pólizas)
- ✅ GetPolicyByID
- ✅ GetPolicyByNumber
- ✅ GetPoliciesByCompany
- ✅ GetPoliciesWithFilters
- ✅ GetExpiringPolicies
- ✅ CreatePolicy
- ✅ UpdatePolicy
- ✅ DeletePolicy
- ✅ CountPoliciesByStatus
- ✅ GetPolicyStats

### Tickets
- ✅ GetTicketByID
- ✅ GetTicketsByCompany
- ✅ GetTicketsByStatus
- ✅ GetTicketsByAssignedUser
- ✅ CreateTicket
- ✅ UpdateTicketStatus
- ✅ AssignTicket
- ✅ AddResolutionNotes
- ✅ GetTicketStats
- ✅ GetTicketsByEquipment

### Equipment (Equipos)
- ✅ GetEquipmentByID
- ✅ GetEquipmentByCompany
- ✅ GetEquipmentBySerial
- ✅ GetEquipmentByPolicy
- ✅ CreateEquipment
- ✅ UpdateEquipment
- ✅ DeleteEquipment
- ✅ GetEquipmentStats
- ✅ GetEquipmentByType

### Invoices (Facturas)
- ✅ GetInvoiceByID
- ✅ GetInvoiceByNumber
- ✅ GetInvoicesByCompany
- ✅ GetPendingInvoices
- ✅ CreateInvoice
- ✅ UpdateInvoiceStatus
- ✅ GetInvoiceStats

---

## 🔧 Comandos Útiles

### Usando Makefile

```bash
# Generar código
make sqlc-generate

# Validar queries
make sqlc-vet

# Verificar configuración
make sqlc-verify

# Todo (validar + generar)
make all
```

### Comandos directos

```bash
# Generar código
sqlc generate

# Validar queries
sqlc vet

# Verificar configuración
sqlc compile
```

---

## 📚 Documentación

- **Guía completa**: [GUIA_SQLC.md](./GUIA_SQLC.md)
- **Documentación oficial**: https://docs.sqlc.dev/

---

## ⚠️ Notas Importantes

1. **Migraciones primero**: Necesitas crear las migraciones SQL antes de generar código
2. **No editar generated/**: El código en `internal/db/generated/` es generado automáticamente
3. **Regenerar después de cambios**: Si cambias queries o esquema, ejecuta `sqlc generate`
4. **Gitignore**: El directorio `generated/` está en `.gitignore` (no commitees código generado)

---

## 🎯 Siguiente Paso

1. Crear migraciones SQL iniciales en `migrations/`
2. Ejecutar `sqlc generate`
3. Integrar el código generado en tus repositories

---

*Configuración completada: Enero 2026*
