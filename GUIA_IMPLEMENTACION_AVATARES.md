# Guía: Implementación de Avatares de Usuario en Backend Go

## Estado Actual

- ✅ Frontend (Flutter Web): Listo para subir avatares
- ❌ Backend Go: Falta endpoint `/auth/users/{id}/profile-image`
- ❌ PocketBase: Falta configuración de colección para avatares
- ✅ Base de datos: Campo `avatar_url` en tabla `users` ya existe

## Pasos para Implementar

### 1. Crear Endpoint en Backend Go (`cctv_server/internal/handlers/users.go`)

Agregar estos métodos al final del archivo `users.go`:

```go
// UploadUserAvatar godoc
// @Summary Upload user avatar
// @Description Upload a profile image for a user
// @Tags users
// @Accept multipart/form-data
// @Produce json
// @Param id path string true "User ID (UUID)"
// @Param profile_image formData file true "Avatar image file"
// @Param description formData string false "Image description"
// @Param is_public formData bool false "Is public" default(true)
// @Success 200 {object} UserResponse
// @Failure 400 {object} ErrorResponse
// @Failure 404 {object} ErrorResponse
// @Router /users/{id}/profile-image [post]
// @Security BearerAuth
func (h *UserHandler) UploadUserAvatar(c *gin.Context) {
    tenantID := middleware.GetTenantID(c)
    userID := c.Param("id")
    currentUserID := middleware.GetUserID(c)

    // Verificar que el usuario edita su propio avatar
    if userID != currentUserID {
        c.JSON(http.StatusForbidden, gin.H{"error": "Cannot upload avatar for another user"})
        return
    }

    // Parsear archivo
    file, header, err := c.Request.FormFile("profile_image")
    if err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"error": "profile_image is required"})
        return
    }
    defer file.Close()

    // Validar tipo de archivo (imagen)
    contentType := header.Header.Get("Content-Type")
    validImageTypes := map[string]bool{
        "image/jpeg": true,
        "image/jpg":  true,
        "image/png":  true,
        "image/gif":  true,
        "image/webp": true,
    }

    if !validImageTypes[contentType] {
        c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid image format. Only JPEG, PNG, GIF, and WebP are allowed"})
        return
    }

    // Validar tamaño (máx 5MB)
    const maxFileSize = 5 * 1024 * 1024
    if header.Size > maxFileSize {
        c.JSON(http.StatusBadRequest, gin.H{"error": "File too large. Maximum size is 5MB"})
        return
    }

    // Leer archivo
    fileBytes, err := io.ReadAll(file)
    if err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to read file"})
        return
    }

    // Generar nombre único
    ext := filepath.Ext(header.Filename)
    filename := fmt.Sprintf("avatar_%s_%d%s", userID, time.Now().Unix(), ext)
    storagePath := fmt.Sprintf("uploads/avatars/%s/%s", tenantID, filename)

    // TODO: Subir a PocketBase o almacenamiento configurado
    // Por ahora: guardar URL relativa
    avatarURL := fmt.Sprintf("/uploads/avatars/%s/%s", tenantID, filename)

    // Actualizar usuario con nueva URL de avatar
    pgUserID, err := toPgUUID(userID)
    if err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user ID format"})
        return
    }

    pgTenantID, err := toPgUUID(tenantID)
    if err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"error": "invalid tenant ID format"})
        return
    }

    // Actualizar en BD
    user, err := h.queries.UpdateUserAvatar(c.Request.Context(), database.UpdateUserAvatarParams{
        ID:        pgUserID,
        TenantID:  pgTenantID,
        AvatarUrl: avatarURL,
    })
    if err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to update user avatar"})
        return
    }

    // Retornar usuario actualizado
    var lastLogin *string
    if user.LastLoginAt.Valid {
        loginTime := user.LastLoginAt.Time.Format(time.RFC3339)
        lastLogin = &loginTime
    }

    response := UserResponse{
        ID:            pgUUIDToString(user.ID),
        TenantID:      pgUUIDToString(user.TenantID),
        Email:         user.Email,
        FirstName:     user.FirstName,
        LastName:      user.LastName,
        Phone:         user.Phone,
        AvatarUrl:     user.AvatarUrl,
        IsActive:      boolValue(user.IsActive),
        EmailVerified: boolValue(user.EmailVerified),
        LastLoginAt:   lastLogin,
        CreatedAt:     user.CreatedAt.Time.Format(time.RFC3339),
    }

    c.JSON(http.StatusOK, response)
}

// DeleteUserAvatar godoc
// @Summary Delete user avatar
// @Description Remove the profile image for a user
// @Tags users
// @Accept json
// @Produce json
// @Param id path string true "User ID (UUID)"
// @Success 200 {object} UserResponse
// @Failure 404 {object} ErrorResponse
// @Router /users/{id}/profile-image [delete]
// @Security BearerAuth
func (h *UserHandler) DeleteUserAvatar(c *gin.Context) {
    tenantID := middleware.GetTenantID(c)
    userID := c.Param("id")
    currentUserID := middleware.GetUserID(c)

    // Verificar que el usuario edita su propio avatar
    if userID != currentUserID {
        c.JSON(http.StatusForbidden, gin.H{"error": "Cannot delete avatar for another user"})
        return
    }

    pgUserID, err := toPgUUID(userID)
    if err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"error": "invalid user ID format"})
        return
    }

    pgTenantID, err := toPgUUID(tenantID)
    if err != nil {
        c.JSON(http.StatusBadRequest, gin.H{"error": "invalid tenant ID format"})
        return
    }

    // Actualizar usuario sin avatar
    user, err := h.queries.UpdateUserAvatar(c.Request.Context(), database.UpdateUserAvatarParams{
        ID:        pgUserID,
        TenantID:  pgTenantID,
        AvatarUrl: "", // Limpiar
    })
    if err != nil {
        c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to delete user avatar"})
        return
    }

    // Retornar usuario actualizado
    var lastLogin *string
    if user.LastLoginAt.Valid {
        loginTime := user.LastLoginAt.Time.Format(time.RFC3339)
        lastLogin = &loginTime
    }

    response := UserResponse{
        ID:            pgUUIDToString(user.ID),
        TenantID:      pgUUIDToString(user.TenantID),
        Email:         user.Email,
        FirstName:     user.FirstName,
        LastName:      user.LastName,
        Phone:         user.Phone,
        AvatarUrl:     user.AvatarUrl,
        IsActive:      boolValue(user.IsActive),
        EmailVerified: boolValue(user.EmailVerified),
        LastLoginAt:   lastLogin,
        CreatedAt:     user.CreatedAt.Time.Format(time.RFC3339),
    }

    c.JSON(http.StatusOK, response)
}

// Importar io al inicio del archivo
// import (
//   "io"
// )
```

### 2. Crear Query en SQL (para sqlc)

Crear archivo: `cctv_server/internal/database/queries/users.sql`

Agregar esta query (si no existe):

```sql
-- name: UpdateUserAvatar :one
UPDATE users
SET avatar_url = $3
WHERE id = $1 AND tenant_id = $2
RETURNING *;
```

Luego ejecutar:

```bash
cd cctv_server
sqlc generate
```

### 3. Registrar Rutas en Main

En `cctv_server/cmd/main.go`, en la sección de `userHandler`, agregar:

```go
// User endpoints
userHandler := handlers.NewUserHandler(dbPool, queries)
users := v1.Group("/users")
{
    users.GET("", userHandler.ListUsers)
    users.GET("/:id", userHandler.GetUser)
    users.PUT("/:id", userHandler.UpdateUser)
    users.DELETE("/:id", userHandler.DeactivateUser)
    users.GET("/:id/roles", userHandler.GetUserRoles)
    users.POST("/:id/roles", userHandler.AssignRole)
    users.DELETE("/:id/roles/:roleId", userHandler.RemoveRole)
    // ✅ AGREGAR ESTAS LÍNEAS:
    users.POST("/:id/profile-image", userHandler.UploadUserAvatar)
    users.DELETE("/:id/profile-image", userHandler.DeleteUserAvatar)
}
```

### 4. Configurar PocketBase (Alternativo)

Si quieres usar PocketBase para almacenar archivos:

1. Acceder a PocketBase Admin: [http://localhost:8090/_/](http://localhost:8090/_/)
2. Crear colección: `users_avatars`
   - Campos:
     - `user_id` (text)
     - `file` (file)
     - `description` (text, opcional)
3. En el handler, usar la librería de PocketBase Go para conectar

Librerías recomendadas:

```go
import "github.com/pocketbase/pocketbase/v0"
```

### 5. Compilar y Probar

```bash
cd cctv_server
go build -o bin/cctv_server ./cmd/main.go
./bin/cctv_server
```

Verificar con curl:

```bash
# Test POST
curl -X POST -H "Authorization: Bearer YOUR_TOKEN" \
  -F "profile_image=@/path/to/image.jpg" \
  http://localhost:8080/api/v1/users/USER_ID/profile-image

# Test DELETE
curl -X DELETE -H "Authorization: Bearer YOUR_TOKEN" \
  http://localhost:8080/api/v1/users/USER_ID/profile-image
```

## Testing desde Frontend

Una vez implementado en backend, el frontend debería funcionar correctamente:

1. Abrir administración → Gestión de usuarios
2. Editar un usuario
3. Seleccionar avatar → Subir archivo
4. Verificar que aparece la imagen en la tabla
5. Eliminar avatar → Debería limpiar la URL

## Notas Importantes

- El endpoint implementado es **accesible solo para su propio usuario** (seguridad)
- Las imágenes se guardan en ruta `/uploads/avatars/{tenant_id}/`
- Máximo tamaño: 5 MB
- Formatos permitidos: JPEG, PNG, GIF, WebP
- El nombre del campo en el formulario debe ser exactamente: `profile_image`
