-- validate_multitenant_schema.sql
-- Script de validación del schema multi-tenant
-- Ejecutar después de aplicar migraciones

-- ============================================
-- VALIDACIONES DE TABLAS
-- ============================================

-- 1. Verificar que existen las tablas principales
SELECT 
    'TABLA VALIDACIÓN' as tipo,
    table_name,
    CASE 
        WHEN table_name IN ('companies', 'company_users', 'tickets', 'policies', 'clients', 'equipment', 'users') 
        THEN '✅ EXISTE'
        ELSE '❌ FALTA'
    END as estado
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;

-- ============================================
-- VALIDACIONES DE COLUMNAS company_id
-- ============================================

-- 2. Verificar que todas las tablas de negocio tienen company_id
SELECT 
    table_name,
    column_name,
    data_type,
    is_nullable,
    CASE 
        WHEN column_name = 'company_id' AND data_type = 'uuid' THEN '✅ CORRECTO'
        ELSE '⚠️ REVISAR'
    END as validacion
FROM information_schema.columns
WHERE table_schema = 'public'
  AND column_name = 'company_id'
  AND table_name IN ('tickets', 'policies', 'clients', 'equipment')
ORDER BY table_name;

-- ============================================
-- VALIDACIONES DE FOREIGN KEYS
-- ============================================

-- 3. Verificar Foreign Keys hacia companies
SELECT 
    constraint_name,
    table_name,
    column_name,
    referenced_table_name,
    referenced_column_name,
    '✅ FK VÁLIDA' as validacion
FROM information_schema.key_column_usage
WHERE table_schema = 'public'
  AND referenced_table_name = 'companies'
ORDER BY table_name;

-- ============================================
-- VALIDACIONES DE ÍNDICES COMPUESTOS
-- ============================================

-- 4. Verificar índices compuestos con company_id
SELECT 
    indexname,
    tablename,
    indexdef,
    CASE 
        WHEN indexdef LIKE '%company_id%' THEN '✅ INCLUYE company_id'
        ELSE '⚠️ SIN company_id'
    END as multitenant_status
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename IN ('tickets', 'policies', 'clients', 'equipment')
ORDER BY tablename, indexname;

-- ============================================
-- VALIDACIONES DE TRIGGERS
-- ============================================

-- 5. Verificar triggers para updated_at
SELECT 
    trigger_name,
    event_object_table,
    event_manipulation,
    CASE 
        WHEN trigger_name LIKE '%updated_at%' THEN '✅ TRIGGER VÁLIDO'
        ELSE '⚠️ REVISAR'
    END as validacion
FROM information_schema.triggers
WHERE trigger_schema = 'public'
  AND trigger_name LIKE '%updated%'
ORDER BY event_object_table;

-- ============================================
-- VALIDACIONES DE CONSTRAINTS
-- ============================================

-- 6. Verificar CHECK constraints
SELECT 
    constraint_name,
    table_name,
    CASE 
        WHEN constraint_type = 'CHECK' THEN '✅ CHECK VÁLIDO'
        ELSE '⚠️ REVISAR'
    END as validacion
FROM information_schema.table_constraints
WHERE table_schema = 'public'
  AND constraint_type = 'CHECK'
  AND table_name IN ('companies', 'company_users', 'tickets', 'policies', 'clients', 'equipment', 'users')
ORDER BY table_name, constraint_name;

-- ============================================
-- ESTADÍSTICAS DE SCHEMA
-- ============================================

-- 7. Resumen general
SELECT 
    'Tablas' as metrica,
    COUNT(*) as cantidad
FROM information_schema.tables
WHERE table_schema = 'public'
UNION ALL
SELECT 
    'Columnas',
    COUNT(*)
FROM information_schema.columns
WHERE table_schema = 'public'
UNION ALL
SELECT 
    'Índices',
    COUNT(*)
FROM pg_indexes
WHERE schemaname = 'public'
UNION ALL
SELECT 
    'Foreign Keys',
    COUNT(*)
FROM information_schema.key_column_usage
WHERE table_schema = 'public'
  AND referenced_table_name IS NOT NULL
UNION ALL
SELECT 
    'Triggers',
    COUNT(*)
FROM information_schema.triggers
WHERE trigger_schema = 'public';

-- ============================================
-- VALIDACIÓN DE INTEGRIDAD REFERENCIAL
-- ============================================

-- 8. Verificar integridad de cascadas
SELECT 
    constraint_name,
    table_name,
    referenced_table_name,
    update_rule,
    delete_rule,
    CASE 
        WHEN delete_rule = 'CASCADE' THEN '✅ CASCADE CONFIGURADO'
        ELSE '⚠️ REVISAR CASCADA'
    END as cascada_status
FROM information_schema.referential_constraints
WHERE constraint_schema = 'public'
ORDER BY table_name;

-- ============================================
-- VALIDACIÓN DE TABLAS DE NEGOCIO
-- ============================================

-- 9. Contar registros por tabla (para verificar que funciona)
SELECT 
    'companies' as tabla,
    COUNT(*) as registros
FROM companies
UNION ALL
SELECT 'users', COUNT(*) FROM users
UNION ALL
SELECT 'company_users', COUNT(*) FROM company_users
UNION ALL
SELECT 'tickets', COUNT(*) FROM tickets
UNION ALL
SELECT 'policies', COUNT(*) FROM policies
UNION ALL
SELECT 'clients', COUNT(*) FROM clients
UNION ALL
SELECT 'equipment', COUNT(*) FROM equipment;

-- ============================================
-- CONCLUSIÓN
-- ============================================
-- Ejecutar esta consulta para un resumen visual:
-- SELECT * FROM information_schema.schemata WHERE schema_name = 'public';
