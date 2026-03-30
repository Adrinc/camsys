# 🔍 Diagnóstico: Imágenes no se cargan desde PocketBase

## Problema

Las imágenes de logos de tenants y avatares de usuarios no se están mostrando
en la aplicación Flutter web.

## Causa Raíz

Las URLs de las imágenes apuntan correctamente a PocketBase
(`http://127.0.0.1:8090/api/files/...`), pero hay un problema de
**CORS (Cross-Origin Resource Sharing)** cuando Flutter Web intenta cargar las
imágenes desde PocketBase.

## Arquitectura Actual

```text
Flutter Web (puerto variable)
    ↓ (solicita imágenes)
PocketBase (puerto 8090)
    ↓ (bloquea por CORS)
❌ Error de carga de imagen
```

## Soluciones

### Solución 1: Configurar CORS en PocketBase (Recomendada)

PocketBase necesita permitir solicitudes desde el origen de Flutter Web.

#### Pasos

1. **Acceder al Admin UI de PocketBase**:

   ```text
   http://127.0.0.1:8090/_/
   ```

2. **Ir a Settings → Application**

3. **En la sección "CORS"**, agregar los siguientes orígenes permitidos:

   ```text
   http://localhost:*
   http://127.0.0.1:*
   ```

4. **Guardar cambios y reiniciar PocketBase**

---

### Solución 2: Proxy de Imágenes a través del Backend Go

Crear un endpoint en el servidor Go que actúe como proxy para las imágenes de PocketBase.

#### Ventajas

- ✅ No requiere configuración de CORS en PocketBase
- ✅ Centraliza el acceso a imágenes
- ✅ Permite agregar autenticación/autorización

#### Desventajas

- ❌ Más carga en el servidor Go
- ❌ Latencia adicional

#### Implementación

**Backend (Go)**:

```go
// En internal/handlers/storage.go o similar

func (h *StorageHandler) ProxyImage(c *gin.Context) {
    // Obtener la URL completa de PocketBase desde el query param
    imageURL := c.Query("url")
    
    if imageURL == "" {
        c.JSON(http.StatusBadRequest, gin.H{"error": "url parameter required"})
        return
    }
    
    // Hacer request a PocketBase
    resp, err := http.Get(imageURL)
    if err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to fetch image"})
        return
    }
    defer resp.Body.Close()
    
    // Copiar headers de contenido
    c.Header("Content-Type", resp.Header.Get("Content-Type"))
    c.Header("Content-Length", resp.Header.Get("Content-Length"))
    c.Header("Cache-Control", "public, max-age=31536000")
    
    // Copiar el contenido de la imagen
    io.Copy(c.Writer, resp.Body)
}
```

**Registrar ruta**:

```go
// En cmd/main.go
v1.GET("/images/proxy", storageHandler.ProxyImage)
```

**Frontend (Flutter)**:

```dart
// En lugar de usar directamente la URL de PocketBase:
// Image.network(logoUrl)

// Usar el proxy:
Image.network(
  '${AppConfig.baseUrl}/images/proxy?url=${Uri.encodeComponent(logoUrl)}'
)
```

---

### Solución 3: Servir PocketBase detrás del mismo servidor (Avanzado)

Configurar un reverse proxy (nginx o Caddy) que sirva tanto el backend Go
como PocketBase bajo el mismo dominio.

```text
nginx (puerto 80)
  ├── /api/v1/* → Go Server (puerto 8081)
  └── /pb/* → PocketBase (puerto 8090)
```

---

## Verificación del Problema

### 1. Verificar que PocketBase está corriendo

```bash
curl http://127.0.0.1:8090/api/health
lsof -i :8090
```

### 2. Verificar que las URLs se están generando correctamente

```bash
# Obtener un tenant con logo
curl -H "Authorization: Bearer YOUR_TOKEN" \
  http://127.0.0.1:8081/api/v1/tenants/TENANT_ID
```

Debería devolver algo como:

```json
{
  "logo_url": "http://127.0.0.1:8090/api/files/COLLECTION_ID/RECORD_ID/filename.png"
}
```

### 3. Verificar acceso directo a la imagen

```bash
# Copiar la URL del logo_url y probarla en el navegador
# O con curl:
curl http://127.0.0.1:8090/api/files/COLLECTION_ID/RECORD_ID/filename.png -I
```

### 4. Revisar consola del navegador

Abrir DevTools en Chrome y buscar errores de CORS:

```text
Access to image at 'http://127.0.0.1:8090/api/files/...' from origin
'http://localhost:XXXX' has been blocked by CORS policy
```

---

## Recomendación Final

**Para desarrollo**: Usar **Solución 1** (configurar CORS en PocketBase)

**Para producción**: Usar **Solución 3** (reverse proxy) o
**Solución 2** (proxy en Go)

---

## Checklist de Verificación

- [ ] PocketBase está corriendo en puerto 8090
- [ ] Backend Go está corriendo en puerto 8081
- [ ] Las URLs de imágenes se generan correctamente
- [ ] CORS está configurado en PocketBase
- [ ] Las imágenes se cargan en el navegador
- [ ] Los avatares de usuarios se muestran
- [ ] Los logos de tenants se muestran
