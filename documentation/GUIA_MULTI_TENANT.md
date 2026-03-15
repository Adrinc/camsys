# Guía de Implementación Multi-Tenant

## 📋 Resumen

Este documento explica cómo implementar y usar el modelo multi-tenant en SymTickets CCTV.

---

## 🏗️ Arquitectura Multi-Tenant

### Estrategia: Shared Database, Shared Schema

- **Una base de datos** para todos los tenants
- **Un schema** (`cctv`) compartido
- **Aislamiento** mediante `company_id` en cada tabla
- **Seguridad adicional** con Row Level Security (RLS)

---

## 🔐 Implementación de Seguridad

### 1. JWT Token con company_id

El JWT token debe incluir `company_id`:

```go
type JWTClaims struct {
    UserID    string `json:"user_id"`
    Email     string `json:"email"`
    Role      string `json:"role"`
    CompanyID string `json:"company_id"`  // REQUERIDO
    jwt.RegisteredClaims
}
```

### 2. Middleware de Tenant

```go
// internal/middleware/tenant.go
func TenantMiddleware() gin.HandlerFunc {
    return func(c *gin.Context) {
        // Obtener company_id del JWT
        claims, exists := c.Get("claims")
        if !exists {
            c.JSON(http.StatusUnauthorized, gin.H{"error": "Unauthorized"})
            c.Abort()
            return
        }
        
        jwtClaims := claims.(*JWTClaims)
        companyID := jwtClaims.CompanyID
        
        if companyID == "" {
            c.JSON(http.StatusUnauthorized, gin.H{"error": "Company ID required"})
            c.Abort()
            return
        }
        
        // Establecer en contexto de PostgreSQL para RLS
        db := c.MustGet("db").(*sql.DB)
        _, err := db.Exec("SET app.current_company_id = $1", companyID)
        if err != nil {
            c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to set tenant"})
            c.Abort()
            return
        }
        
        // Guardar en contexto de Gin
        c.Set("company_id", companyID)
        c.Next()
    }
}
```

### 3. Uso en Handlers

```go
func (h *PolicyHandler) GetPolicy(c *gin.Context) {
    // Obtener company_id del contexto
    companyID := c.GetString("company_id")
    if companyID == "" {
        c.JSON(http.StatusUnauthorized, gin.H{"error": "Company ID required"})
        return
    }
    
    policyID := c.Param("id")
    
    // Llamar a repository con company_id
    policy, err := h.repo.GetByID(c.Request.Context(), policyID, companyID)
    if err != nil {
        c.JSON(http.StatusNotFound, gin.H{"error": "Policy not found"})
        return
    }
    
    c.JSON(http.StatusOK, policy)
}
```

---

## 📝 Patrón de Queries SQL

### Todas las queries deben incluir company_id

```sql
-- ✅ CORRECTO: Incluye company_id
-- name: GetPolicyByID :one
SELECT * FROM cctv.policies
WHERE policy_id = $1 AND company_id = $2;

-- ❌ INCORRECTO: Sin company_id
-- name: GetPolicyByID :one
SELECT * FROM cctv.policies
WHERE policy_id = $1;
```

### Operaciones CRUD

**CREATE:**
```sql
-- name: CreatePolicy :one
INSERT INTO cctv.policies (policy_number, company_id, ...)
VALUES ($1, $2, ...)
RETURNING *;
```

**READ:**
```sql
-- name: GetPolicyByID :one
SELECT * FROM cctv.policies
WHERE policy_id = $1 AND company_id = $2;
```

**UPDATE:**
```sql
-- name: UpdatePolicy :one
UPDATE cctv.policies
SET ...
WHERE policy_id = $1 AND company_id = $2  -- Validar tenant
RETURNING *;
```

**DELETE:**
```sql
-- name: DeletePolicy :exec
DELETE FROM cctv.policies
WHERE policy_id = $1 AND company_id = $2;  -- Validar tenant
```

---

## 🧪 Testing Multi-Tenant

### Test de Aislamiento

```go
func TestTenantIsolation(t *testing.T) {
    // Crear dos compañías
    company1 := createTestCompany(t, "Company 1")
    company2 := createTestCompany(t, "Company 2")
    
    // Crear policy para company1
    policy1, err := repo.CreatePolicy(ctx, CreatePolicyParams{
        CompanyID: company1.ID,
        PolicyNumber: "POL-001",
        // ...
    })
    require.NoError(t, err)
    
    // Intentar acceder desde company2 (debe fallar)
    _, err = repo.GetByID(ctx, policy1.ID, company2.ID)
    assert.Error(t, err)
    assert.Equal(t, sql.ErrNoRows, err)
    
    // Acceder desde company1 (debe funcionar)
    policy, err := repo.GetByID(ctx, policy1.ID, company1.ID)
    assert.NoError(t, err)
    assert.Equal(t, policy1.ID, policy.ID)
}
```

---

## ✅ Checklist de Implementación

### Base de Datos
- [x] Migración con esquema multi-tenant creada
- [x] RLS habilitado en todas las tablas
- [x] Índices en `company_id` creados
- [x] Constraints y validaciones

### Backend
- [ ] Actualizar JWT para incluir `company_id`
- [ ] Crear middleware de tenant
- [ ] Actualizar todos los handlers
- [ ] Testing de aislamiento

### Queries SQL
- [x] Todas las queries actualizadas con `company_id`
- [ ] Regenerar código con `sqlc generate`

---

## 📚 Documentación Adicional

- **Arquitectura completa**: `ARQUITECTURA_MULTI_TENANT.md`
- **Migraciones**: `migrations/001_create_multi_tenant_schema.sql`

---

*Última actualización: Enero 2026*
