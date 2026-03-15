# 🔐 Credenciales de Prueba - SyMTickets CCTV

## Información del Tenant
- **Tenant ID**: `550e8400-e29b-41d4-a716-446655440000`
- **Nombre**: Empresa Demo CCTV  
- **Slug**: demo

---

## 👥 Usuarios de Prueba

### 1. Administrador
**Acceso completo al sistema**

```
Email:    admin@demo.com
Password: Password123!
Rol:      Administrador
```

**Permisos**: Todos los permisos del sistema

---

### 2. Operador
**Operador del sistema de tickets**

```
Email:    operador@demo.com
Password: Password123!
Rol:      Operador
```

**Permisos**: 
- ✅ Leer/Escribir tickets
- ✅ Leer/Escribir clientes
- ❌ Gestión de usuarios
- ❌ Gestión de roles

---

### 3. Técnico
**Técnico de campo**

```
Email:    tecnico@demo.com
Password: Password123!
Rol:      Técnico
```

**Permisos**:
- ✅ Leer/Escribir tickets
- ✅ Leer clientes
- ❌ Escribir clientes
- ❌ Gestión de usuarios

---

### 4. Visualizador
**Solo lectura**

```
Email:    viewer@demo.com  
Password: Password123!
Rol:      Visualizador
```

**Permisos**:
- ✅ Leer usuarios
- ✅ Leer tickets
- ✅ Leer clientes
- ✅ Leer roles
- ❌ Ninguna operación de escritura

---

### 5. Usuario Sin Rol
**Para pruebas de acceso sin permisos**

```
Email:    usuario@demo.com
Password: Password123!
Rol:      (ninguno)
```

**Permisos**: Ninguno

---

## 🧪 Pruebas Sugeridas

### Test 1: Login exitoso
1. Usar credenciales de `admin@demo.com`
2. Verificar que se obtiene el token JWT
3. Verificar que se carga la información del usuario

### Test 2: Login fallido
1. Usar email: `admin@demo.com`
2. Usar password incorrecta: `wrongpassword`
3. Verificar mensaje de error apropiado

### Test 3: Validación de roles
1. Login con `viewer@demo.com`
2. Intentar crear un ticket
3. Verificar que se deniegue el acceso

### Test 4: Usuario sin rol
1. Login con `usuario@demo.com`
2. Verificar que no tiene acceso a ningún recurso protegido

---

## 📋 Endpoints para Pruebas

### Login
```http
POST http://localhost:8080/api/v1/auth/login
Content-Type: application/json

{
  "tenant_id": "550e8400-e29b-41d4-a716-446655440000",
  "email": "admin@demo.com",
  "password": "Password123!"
}
```

### Verificar Usuario Actual
```http
GET http://localhost:8080/api/v1/auth/me
Authorization: Bearer {tu_token_aqui}
```

---

## 🔄 Resetear Datos

Para resetear los datos de prueba, ejecuta:

```bash
cd /Users/joslop/Documents/CBLUNA/proyectos/symticketscctv

# Opción 1: Eliminar solo usuarios
docker exec -i symtickets-postgres psql -U symtickets -d symtickets_db -c "
DELETE FROM auth.user_roles WHERE user_id IN (SELECT id FROM auth.users WHERE tenant_id = '550e8400-e29b-41d4-a716-446655440000');
DELETE FROM auth.users WHERE tenant_id = '550e8400-e29b-41d4-a716-446655440000';
"

# Opción 2: Volver a ejecutar el script completo
docker exec -i symtickets-postgres psql -U symtickets -d symtickets_db < cctv_server/scripts/seed_test_data.sql
```

---

## ✅ Verificación de Datos

Para verificar que los usuarios se crearon correctamente:

```bash
docker exec -i symtickets-postgres psql -U symtickets -d symtickets_db -c "
SELECT 
    u.email,
    u.first_name,
    u.last_name,
    COALESCE(string_agg(r.name, ', '), 'Sin rol') as roles
FROM auth.users u
LEFT JOIN auth.user_roles ur ON u.id = ur.user_id
LEFT JOIN auth.roles r ON ur.role_id = r.id
WHERE u.tenant_id = '550e8400-e29b-41d4-a716-446655440000'
GROUP BY u.id, u.email, u.first_name, u.last_name
ORDER BY u.email;
"
```

---

## 🔒 Notas de Seguridad

> [!WARNING]
> Estas credenciales son **SOLO PARA DESARROLLO**. No usar en producción.

> [!IMPORTANT]
> La contraseña `Password123!` está hasheada con bcrypt (cost 10) en la base de datos. El hash es:
> `$2a$10$rqL1pXPnRzYvhzqHcL5XCeqJKp7sYvWxXN0JFQjVxKx5qGKqYvNvK`
