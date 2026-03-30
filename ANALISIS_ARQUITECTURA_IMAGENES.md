# 📐 Análisis de Arquitectura: Almacenamiento y Recuperación de Imágenes

## Resumen Ejecutivo

El sistema **NO** está utilizando colecciones de PocketBase para almacenar
las URLs de imágenes. En su lugar:

- ✅ Las URLs se almacenan directamente en **PostgreSQL**
- ✅ Los archivos físicos se almacenan en **PocketBase**
- ✅ El backend Go actúa como intermediario entre PostgreSQL y PocketBase

---

## 🗄️ Arquitectura Actual

### 1. Almacenamiento de URLs

#### **Avatares de Usuarios**

- **Tabla**: `auth.users`
- **Campo**: `avatar_url` (TEXT, nullable)
- **Ubicación**: PostgreSQL
- **Ejemplo de valor**:

  ```text
  http://127.0.0.1:8090/api/files/COLLECTION_ID/RECORD_ID/filename.png
  ```

#### **Logos de Tenants**

- **Tabla**: `public.tenants`
- **Campo**: `logo_url` (TEXT, nullable)
- **Ubicación**: PostgreSQL
- **Ejemplo de valor**:

  ```text
  http://127.0.0.1:8090/api/files/COLLECTION_ID/RECORD_ID/logo.png
  ```

---

### 2. Flujo de Subida de Imágenes

#### **Avatar de Usuario** (`POST /api/v1/users/{id}/profile-image`)

```text
┌─────────────┐
│   Flutter   │
│   Frontend  │
└──────┬──────┘
       │ 1. POST multipart/form-data
       │    (profile_image file)
       ▼
┌─────────────────────┐
│   Go Backend        │
│   (users.go:518)    │
├─────────────────────┤
│ 2. Validar archivo  │
│    - Tipo: image/*  │
│    - Tamaño: <5MB   │
└──────┬──────────────┘
       │ 3. Buscar usuario en PostgreSQL
       │    (GetUserByID)
       ▼
┌─────────────────────┐
│   PocketBase        │
│   Client            │
├─────────────────────┤
│ 4. Buscar avatar    │
│    existente por    │
│    user_id          │
│    (FindAvatarBy    │
│     UserID)         │
└──────┬──────────────┘
       │
       ├─── Si existe ──► UpdateFile(existingAvatar.ID, ...)
       │
       └─── Si NO existe ──► UploadFile(...)
       │
       ▼
┌─────────────────────┐
│   PocketBase        │
│   (puerto 8090)     │
├─────────────────────┤
│ 5. Almacenar en     │
│    colección:       │
│    "users_avatars"  │
│                     │
│ 6. Retornar:        │
│    - ID del record  │
│    - URL completa   │
└──────┬──────────────┘
       │ 7. URL = http://127.0.0.1:8090/api/files/
       │         COLLECTION_ID/RECORD_ID/filename.png
       ▼
┌─────────────────────┐
│   PostgreSQL        │
│   auth.users        │
├─────────────────────┤
│ 8. UPDATE           │
│    avatar_url = URL │
│    WHERE id = ...   │
│    (UpdateUserAvatar)│
└──────┬──────────────┘
       │ 9. Retornar UserResponse con avatar_url
       ▼
┌─────────────┐
│   Flutter   │
│   Frontend  │
└─────────────┘
```

#### **Logo de Tenant** (`POST /api/v1/tenants/{id}/logo`)

```text
┌─────────────┐
│   Flutter   │
│   Frontend  │
└──────┬──────┘
       │ 1. POST multipart/form-data
       │    (logo file)
       ▼
┌─────────────────────┐
│   Go Backend        │
│   (tenants.go:488)  │
├─────────────────────┤
│ 2. Validar archivo  │
│    - Tipo: image/*  │
│    - Tamaño: <10MB  │
└──────┬──────────────┘
       │ 3. Buscar tenant en PostgreSQL
       │    (GetTenantByID)
       ▼
┌─────────────────────┐
│   PocketBase        │
│   Client            │
├─────────────────────┤
│ 4. SetCollectionName│
│    ("tenant_logos") │
│                     │
│ 5. Buscar logo      │
│    existente por    │
│    tenant_id        │
│    (FindLogoBy      │
│     TenantID)       │
└──────┬──────────────┘
       │
       ├─── Si existe ──► UpdateFile(existingLogo.ID, ...)
       │
       └─── Si NO existe ──► UploadFile(...)
       │
       ▼
┌─────────────────────┐
│   PocketBase        │
│   (puerto 8090)     │
├─────────────────────┤
│ 6. Almacenar en     │
│    colección:       │
│    "tenant_logos"   │
│                     │
│ 7. Retornar URL     │
└──────┬──────────────┘
       │ 8. URL = http://127.0.0.1:8090/api/files/...
       ▼
┌─────────────────────┐
│   PostgreSQL        │
│   public.tenants    │
├─────────────────────┤
│ 9. UPDATE           │
│    logo_url = URL   │
│    (UpdateTenantTheme)│
└──────┬──────────────┘
       │ 10. Retornar TenantResponse con logo_url
       ▼
┌─────────────┐
│   Flutter   │
│   Frontend  │
└─────────────┘
```

---

### 3. Flujo de Recuperación de Imágenes

#### **Al hacer Login** (`POST /api/v1/auth/login`)

```text
┌─────────────┐
│   Flutter   │
│   Frontend  │
└──────┬──────┘
       │ 1. POST /auth/login
       │    { email, password }
       ▼
┌─────────────────────┐
│   Go Backend        │
│   (auth.go)         │
├─────────────────────┤
│ 2. Validar credenciales
│    (GetUserByEmail) │
└──────┬──────────────┘
       │ 3. Query a PostgreSQL:
       │    SELECT u.*, t.name, t.logo_url, ...
       │    FROM auth.users u
       │    JOIN public.tenants t ON u.tenant_id = t.id
       ▼
┌─────────────────────┐
│   PostgreSQL        │
├─────────────────────┤
│ Retorna:            │
│ - user.avatar_url   │
│ - tenant.logo_url   │
│ - tenant.name       │
│ - etc.              │
└──────┬──────────────┘
       │ 4. Construir LoginResponse con:
       │    - user.avatar_url (de auth.users)
       │    - companies[].logo_url (de public.tenants)
       ▼
┌─────────────┐
│   Flutter   │
│   Frontend  │
├─────────────┤
│ 5. Guardar  │
│    AuthState│
│    con URLs │
└──────┬──────┘
       │ 6. Renderizar UI
       │    Image.network(avatar_url)
       │    Image.network(logo_url)
       ▼
┌─────────────────────┐
│   Navegador Web     │
├─────────────────────┤
│ 7. Intentar cargar: │
│    http://127.0.0.1:8090/api/files/...
│                     │
│ ❌ CORS ERROR       │
│    (origen diferente)│
└─────────────────────┘
```

---

## 🔍 Colecciones de PocketBase

### Colección: `users_avatars`

**Campos almacenados** (según `pocketbase_client.go`):

- `id` - ID del registro (UUID generado por PocketBase)
- `File` - Nombre del archivo físico
- `user_id` - ID del usuario (metadata)
- `description` - Nombre completo del usuario
- `first_name` - Nombre (metadata)
- `last_name` - Apellido (metadata)
- `created` - Timestamp de creación
- `updated` - Timestamp de actualización

**Búsqueda**:

```go
filter := fmt.Sprintf("user_id='%s'", userID)
```

### Colección: `tenant_logos`

**Campos almacenados**:

- `id` - ID del registro (UUID generado por PocketBase)
- `File` - Nombre del archivo físico
- `tenant_id` - ID del tenant (metadata)
- `description` - Descripción del logo
- `created` - Timestamp de creación
- `updated` - Timestamp de actualización

**Búsqueda**:

```go
filter := fmt.Sprintf("tenant_id='%s'", tenantID)
```

---

## 🎯 Construcción de URLs

### En `pocketbase_client.go` (línea 230)

```go
pocketbaseResp.URL = p.baseURL + "/api/files/" + collectionId +
    "/" + pocketbaseResp.ID + "/" + fileName
```

**Ejemplo de URL generada**:

```text
http://127.0.0.1:8090/api/files/abc123xyz/record-uuid-here/avatar_1234.png
```

Donde:

- `baseURL` = `http://127.0.0.1:8090` (de `.env`)
- `collectionId` = ID de la colección en PocketBase
- `pocketbaseResp.ID` = ID del registro
- `fileName` = Nombre del archivo almacenado

---

## ⚠️ Problema Identificado: CORS

### Causa Raíz

Cuando Flutter Web intenta cargar una imagen:

```dart
Image.network('http://127.0.0.1:8090/api/files/...')
```

El navegador hace una solicitud **cross-origin** porque:

- **Origen de Flutter Web**: `http://localhost:XXXX`
- **Origen de PocketBase**: `http://127.0.0.1:8090`

Aunque ambos están en localhost, el navegador los considera
**orígenes diferentes** por:

1. Hostname diferente (`localhost` vs `127.0.0.1`)
2. Puerto diferente

### Error en Consola del Navegador

```text
Access to image at 'http://127.0.0.1:8090/api/files/...' from origin
'http://localhost:XXXX' has been blocked by CORS policy: No
'Access-Control-Allow-Origin' header is present on the requested resource.
```

---

## ✅ Soluciones

### Solución 1: Configurar CORS en PocketBase (Recomendada para Desarrollo)

1. Acceder al Admin UI: `http://127.0.0.1:8090/_/`
2. Login: `admin@symtickets.com` / `symtickets2026`
3. Settings → Application → CORS
4. Agregar orígenes permitidos:

   ```text
   http://localhost:*
   http://127.0.0.1:*
   ```

5. Guardar y reiniciar PocketBase

### Solución 2: Proxy de Imágenes en Go Backend

Crear un endpoint que actúe como proxy:

```go
// En internal/handlers/storage.go
func (h *StorageHandler) ProxyImage(c *gin.Context) {
    imageURL := c.Query("url")
    
    resp, err := http.Get(imageURL)
    if err != nil {
        c.JSON(500, gin.H{"error": "failed to fetch image"})
        return
    }
    defer resp.Body.Close()
    
    c.Header("Content-Type", resp.Header.Get("Content-Type"))
    c.Header("Cache-Control", "public, max-age=31536000")
    
    io.Copy(c.Writer, resp.Body)
}
```

Luego en Flutter:

```dart
Image.network(
  '${AppConfig.baseUrl}/images/proxy?url=${Uri.encodeComponent(logoUrl)}'
)
```

### Solución 3: Cambiar baseURL en PocketBase Client

Modificar el backend Go para que las URLs generadas apunten al mismo
origen que Flutter Web:

```go
// En lugar de usar http://127.0.0.1:8090
// Usar http://localhost:8090
```

Pero esto requiere que PocketBase también escuche en `localhost` y no solo en `127.0.0.1`.

---

## 📊 Verificación del Estado Actual

### 1. Verificar que las URLs están en PostgreSQL

```sql
-- Avatares de usuarios
SELECT id, email, avatar_url 
FROM auth.users 
WHERE avatar_url IS NOT NULL;

-- Logos de tenants
SELECT id, name, logo_url 
FROM public.tenants 
WHERE logo_url IS NOT NULL;
```

### 2. Verificar registros en PocketBase

```bash
# Listar avatares
curl -H "Authorization: Bearer TOKEN" \
  http://127.0.0.1:8090/api/collections/users_avatars/records

# Listar logos
curl -H "Authorization: Bearer TOKEN" \
  http://127.0.0.1:8090/api/collections/tenant_logos/records
```

### 3. Verificar acceso directo a imagen

```bash
# Copiar una URL de logo_url o avatar_url y probarla
curl -I http://127.0.0.1:8090/api/files/COLLECTION_ID/RECORD_ID/filename.png
```

---

## 🎓 Conclusiones

1. ✅ **La arquitectura es correcta**: PostgreSQL almacena las URLs, PocketBase
   almacena los archivos
2. ✅ **El backend Go funciona correctamente**: Sube archivos y actualiza URLs
3. ❌ **El problema es CORS**: Flutter Web no puede cargar imágenes de PocketBase
4. ✅ **La solución es simple**: Configurar CORS en PocketBase o implementar un proxy

---

## 🚀 Acción Recomendada

**Para resolver inmediatamente**:

1. Abrir `http://127.0.0.1:8090/_/`
2. Login con `admin@symtickets.com` / `symtickets2026`
3. Settings → Application → CORS
4. Agregar: `http://localhost:*` y `http://127.0.0.1:*`
5. Guardar y reiniciar PocketBase
6. Recargar la aplicación Flutter Web

Las imágenes deberían cargarse correctamente después de esto.
