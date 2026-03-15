# ⚠️ Análisis de Conflictos de Migraciones

## 🔴 Conflicto Detectado

Se encontraron **dos estrategias de multi-tenancy conflictivas** en las migraciones:

### Estrategia 1: Shared Schema + company_id (RECOMENDADA)

**Archivos**:

- `000002_multi_tenant.up/down.sql` (Nueva - Creada en esta iteración)

**Características**:

- Una sola base de datos, un solo schema `public`
- Columna `company_id` en tablas de negocio
- Aislamiento por query: `WHERE company_id = $1`
- Índices compuestos: `(company_id, status)`
- **Pros**: Eficiente, escalable, mantenimiento simple
- **Contras**: Requiere disciplina en queries

### Estrategia 2: Schema por Tenant + Nomenclatura

**Archivos**:

- `000001_init_schemas.up.sql` (Anterior)
- `000002_tenants.up.sql` (Anterior)
- `000003_auth_schema.up.sql` (Anterior)
- `000004_cctv_clients.up.sql` (Anterior)
- ... etc hasta 000010

**Características**:

- Múltiples esquemas: `auth`, `cctv`, etc.
- Tabla `tenants` como raíz
- Aislamiento por schema
- **Pros**: Aislamiento total, RLS nativo
- **Contras**: Mantenimiento complejo, límites de schemas

---

## 🎯 Recomendación Final

### ✅ Adoptar Estrategia 1 - Shared Schema + company_id

### Razones

1. **Eficiencia de Recursos**:
   - Una sola base de datos vs múltiples esquemas
   - Menos overhead de conexión
   - Mejor rendimiento en operaciones cross-tenant

2. **Mantenimiento Simplificado**:
   - Una sola migración vs múltiples
   - Backups más simples
   - Restore más rápido

3. **Escalabilidad**:
   - Agregar nuevas compañías sin provisionar infraestructura
   - Sin límites de schemas

4. **Flexibilidad**:
   - Fácil generar reportes cross-tenant
   - Análisis consolidados
   - APIs multi-tenant simples

5. **Alineación con Documentación**:
   - Coincide con ARQUITECTURA_TECNICA.md
   - Coincide con MULTI_TENANT_GUIDE.md
   - Coincide con GUIA_SQLC.md

---

## 📋 Acción a Tomar

### Opción A: Usar Migraciones Nuevas (RECOMENDADO)

```bash
# 1. Limpiar migraciones anteriores
rm database/migrations/000001_init_schemas.up.sql
rm database/migrations/000001_init_*.down.sql
rm database/migrations/000002_tenants.up.sql
rm database/migrations/000003_auth_schema.up.sql
rm database/migrations/000004_*.up.sql
rm database/migrations/000005_*.up.sql
# ... eliminar todas las 000002-000010

# 2. Renumerar migraciones
# 000001_init_tickets.up.sql     → Mantener como está
# 000001_init_tickets.down.sql   → Mantener como está
# 000002_multi_tenant.up.sql     → Mantener como está
# 000002_multi_tenant.down.sql   → Mantener como está

# 3. Ejecutar nuevas migraciones
migrate -path database/migrations \
  -database "postgres://postgres:joselo1341@localhost:5433/symtickets?sslmode=disable" \
  up
```

### Opción B: Combinar Ambas Estrategias (No Recomendado)

Si se requiere mantener ambas:

- Renumerar `000002_multi_tenant.up/down.sql` → `000011_multi_tenant.up/down.sql`
- Documentar conflictos potenciales
- ⚠️ Mayor complejidad

---

## 📊 Tabla Comparativa

| Aspecto | Schema por Tenant | Shared Schema + company_id |
| --- | --- | --- |
| Bases de Datos | 1 | 1 |
| Esquemas | Múltiples (auth, cctv, etc) | 1 (public) |
| Aislamiento | Schema level | Row level |
| Índices Compuestos | No necesarios | Críticos |
| Escalabilidad | Limitada por schemas | Ilimitada |
| Migraciones | 10+ archivos | 2 archivos |
| Reportes Cross-Tenant | Complejo (UNION schemas) | Simple (WHERE company_id) |
| RLS Native | Sí | Opcional |
| Complejidad Aplicación | Media | Baja |
| Recomendación | Para proveedores separados | ✅ Para SyMTickets |

---

## 🔄 Migración de Datos (si hay datos existentes)

Si hay datos en las migraciones antiguas:

```bash
# 1. Exportar datos de migraciones antiguas
pg_dump -h localhost -U postgres -p 5433 symtickets \
  --schema=cctv --schema=auth > backup_old_schema.sql

# 2. Limpiar BD
psql -h localhost -U postgres -p 5433 -d symtickets \
  -c "DROP SCHEMA IF EXISTS cctv CASCADE; DROP SCHEMA IF EXISTS auth CASCADE;"

# 3. Aplicar nuevas migraciones
migrate -path database/migrations \
  -database "postgres://..." up

# 4. Migrar datos manualmente (si es necesario)
# Script customizado según mapeo de tablas
```

---

## 📋 Validación de Consistencia

Después de elegir la estrategia, ejecutar:

```bash
# 1. Validar schema actual
psql -h localhost -U postgres -p 5433 -d symtickets \
  -f database/validate_multitenant_schema.sql

# 2. Verificar que NO hay tablas en esquemas adicionales
psql -h localhost -U postgres -p 5433 -d symtickets \
  -c "SELECT schema_name FROM information_schema.schemata WHERE schema_name NOT IN ('pg_catalog', 'information_schema', 'public');"

# 3. Listar todas las tablas (deben estar en public)
psql -h localhost -U postgres -p 5433 -d symtickets \
  -c "SELECT table_schema, table_name FROM information_schema.tables WHERE table_schema = 'public' ORDER BY table_name;"
```

---

## 📝 Próximos Pasos

### Inmediatos

1. ✅ Decidir estrategia (Recomendado: Shared Schema + company_id)
2. ✅ Documentar decisión en ARCHITECTURE.md
3. ✅ Eliminar/archivar migraciones conflictivas
4. ✅ Ejecutar migraciones limpias
5. ✅ Validar schema

### Mediano Plazo

1. ✅ Ejecutar `sqlc generate` con nueva estructura
2. ✅ Actualizar código Go (handlers, repositories)
3. ✅ Testing exhaustivo de aislamiento
4. ✅ Deploy a staging
5. ✅ Performance testing

---

## 🆘 Contacto / Decisión Requerida

**Para continuar, se requiere confirmar**:

- [ ] ¿Usar Shared Schema + company_id (RECOMENDADO)?

- [ ] ¿Limpiar migraciones antiguas?
- [ ] ¿Proceder con ejecución de migraciones limpias?

**Si hay datos existentes que preservar**:

- [ ] Proporcionar lista de tablas y datos a migrar
- [ ] Proporcionar mapeo de schemas antiguo → nuevo

---

Última actualización: Enero 2026
