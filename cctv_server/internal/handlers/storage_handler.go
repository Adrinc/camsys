package handlers

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"path/filepath"
	"strconv"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/symtickets/cctv_server/internal/database"
	"github.com/symtickets/cctv_server/internal/middleware"
)

type StorageHandler struct {
	db      *pgxpool.Pool
	queries *database.Queries
}

func NewStorageHandler(db *pgxpool.Pool, queries *database.Queries) *StorageHandler {
	return &StorageHandler{
		db:      db,
		queries: queries,
	}
}

// UploadFile godoc
// @Summary Upload a file
// @Description Upload a file to storage
// @Tags storage
// @Accept multipart/form-data
// @Produce json
// @Param file formData file true "File to upload"
// @Param category formData string false "File category"
// @Param related_entity_type formData string false "Related entity type"
// @Param related_entity_id formData string false "Related entity ID"
// @Success 201 {object} FileResponse
// @Failure 400 {object} ErrorResponse
// @Failure 500 {object} ErrorResponse
// @Router /storage/upload [post]
// @Security BearerAuth
func (h *StorageHandler) UploadFile(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)

	// Get form data
	file, header, err := c.Request.FormFile("file")
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "file is required"})
		return
	}
	defer file.Close()

	category := c.PostForm("category")
	relatedEntityType := c.PostForm("related_entity_type")
	relatedEntityID := c.PostForm("related_entity_id")

	// Generate unique filename
	ext := filepath.Ext(header.Filename)
	filename := fmt.Sprintf("%s%s", uuid.New().String(), ext)

	// Calculate file hash
	hasher := sha256.New()
	fileBytes, err := io.ReadAll(file)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to read file"})
		return
	}
	hasher.Write(fileBytes)
	hash := hex.EncodeToString(hasher.Sum(nil))

	// Storage path (simulated - en producción sería MinIO/S3)
	storagePath := fmt.Sprintf("uploads/%s/%s", tenantID, filename)
	storageURL := fmt.Sprintf("/storage/files/%s", filename)

	// Metadata
	metadata := map[string]interface{}{
		"original_name": header.Filename,
		"size_bytes":    len(fileBytes),
	}
	metadataJSON, _ := json.Marshal(metadata)

	pgTenantID, _ := toPgUUID(tenantID)
	pgUserID, _ := toPgUUID(userID)

	var categoryPtr, relatedEntityTypePtr, relatedEntityIDPtr *string
	if category != "" {
		categoryPtr = &category
	}
	if relatedEntityType != "" {
		relatedEntityTypePtr = &relatedEntityType
	}
	if relatedEntityID != "" {
		relatedEntityIDPtr = &relatedEntityID
	}

	provider := "local"
	bucket := "symtickets"

	// Save to database
	dbFile, err := h.queries.CreateFile(c.Request.Context(), database.CreateFileParams{
		TenantID:          pgTenantID,
		Filename:          filename,
		OriginalFilename:  header.Filename,
		MimeType:          header.Header.Get("Content-Type"),
		FileSize:          int64(len(fileBytes)),
		FileHash:          &hash,
		StorageProvider:   &provider,
		StorageBucket:     &bucket,
		StoragePath:       storagePath,
		StorageUrl:        &storageURL,
		Category:          categoryPtr,
		RelatedEntityType: relatedEntityTypePtr,
		RelatedEntityID:   pgUUIDOrEmpty(relatedEntityIDPtr),
		Metadata:          metadataJSON,
		UploadedBy:        pgUserID,
	})

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to save file metadata"})
		return
	}

	// Parse metadata back
	var metadataMap map[string]interface{}
	json.Unmarshal(dbFile.Metadata, &metadataMap)

	response := FileResponse{
		ID:               pgUUIDToString(dbFile.ID),
		TenantID:         pgUUIDToString(dbFile.TenantID),
		Filename:         dbFile.Filename,
		OriginalFilename: dbFile.OriginalFilename,
		MimeType:         dbFile.MimeType,
		FileSize:         dbFile.FileSize,
		FileHash:         dbFile.FileHash,
		StorageProvider:  dbFile.StorageProvider,
		StorageURL:       dbFile.StorageUrl,
		Category:         dbFile.Category,
		IsProcessed:      boolValue(dbFile.IsProcessed),
		Metadata:         metadataMap,
		CreatedAt:        dbFile.CreatedAt.Time.Format(time.RFC3339),
	}

	c.JSON(http.StatusCreated, response)
}

// ListFiles godoc
// @Summary List files
// @Description Get paginated list of files
// @Tags storage
// @Produce json
// @Param limit query int false "Limit" default(20)
// @Param offset query int false "Offset" default(0)
// @Success 200 {array} FileResponse
// @Failure 500 {object} ErrorResponse
// @Router /storage/files [get]
// @Security BearerAuth
func (h *StorageHandler) ListFiles(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	limit, _ := strconv.Atoi(c.DefaultQuery("limit", "20"))
	offset, _ := strconv.Atoi(c.DefaultQuery("offset", "0"))

	pgTenantID, _ := toPgUUID(tenantID)

	files, err := h.queries.ListFilesByTenant(
		c.Request.Context(),
		pgTenantID,
		int32(limit),
		int32(offset),
	)

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to list files"})
		return
	}

	responses := make([]FileResponse, len(files))
	for i, file := range files {
		var metadataMap map[string]interface{}
		json.Unmarshal(file.Metadata, &metadataMap)

		responses[i] = FileResponse{
			ID:               pgUUIDToString(file.ID),
			TenantID:         pgUUIDToString(file.TenantID),
			Filename:         file.Filename,
			OriginalFilename: file.OriginalFilename,
			MimeType:         file.MimeType,
			FileSize:         file.FileSize,
			FileHash:         file.FileHash,
			StorageURL:       file.StorageUrl,
			Category:         file.Category,
			IsProcessed:      boolValue(file.IsProcessed),
			Metadata:         metadataMap,
			CreatedAt:        file.CreatedAt.Time.Format(time.RFC3339),
		}
	}

	c.JSON(http.StatusOK, responses)
}

// GetFileStats godoc
// @Summary Get file statistics
// @Description Get storage statistics for tenant
// @Tags storage
// @Produce json
// @Success 200 {object} FileStatsResponse
// @Failure 500 {object} ErrorResponse
// @Router /storage/stats [get]
// @Security BearerAuth
func (h *StorageHandler) GetFileStats(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	pgTenantID, _ := toPgUUID(tenantID)

	count, err := h.queries.CountFilesByTenant(c.Request.Context(), pgTenantID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to count files"})
		return
	}

	totalSize, err := h.queries.GetTotalStorageSize(c.Request.Context(), pgTenantID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to get total size"})
		return
	}

	response := FileStatsResponse{
		TotalFiles:       count,
		TotalStorageSize: totalSize,
	}

	c.JSON(http.StatusOK, response)
}

// ProxyImage godoc
// @Summary Proxy image from PocketBase
// @Description Proxy an image from PocketBase to avoid CORS issues
// @Tags storage
// @Produce image/jpeg,image/png,image/gif,image/webp,image/svg+xml
// @Param url query string true "PocketBase image URL"
// @Success 200 {file} binary
// @Failure 400 {object} ErrorResponse
// @Failure 500 {object} ErrorResponse
// @Router /storage/proxy [get]
func (h *StorageHandler) ProxyImage(c *gin.Context) {
	imageURL := c.Query("url")

	if imageURL == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "url parameter is required"})
		return
	}

	// Validar que la URL sea de PocketBase (seguridad)
	// Esto evita que el proxy sea usado para acceder a URLs arbitrarias
	if !isValidPocketBaseURL(imageURL) {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid PocketBase URL"})
		return
	}

	// Hacer request a PocketBase
	client := &http.Client{
		Timeout: 30 * time.Second,
	}

	resp, err := client.Get(imageURL)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to fetch image from PocketBase"})
		return
	}
	defer resp.Body.Close()

	// Verificar que la respuesta sea exitosa
	if resp.StatusCode != http.StatusOK {
		c.JSON(http.StatusNotFound, gin.H{"error": "image not found in PocketBase"})
		return
	}

	// Copiar headers importantes
	contentType := resp.Header.Get("Content-Type")
	if contentType == "" {
		contentType = "application/octet-stream"
	}

	c.Header("Content-Type", contentType)
	c.Header("Content-Length", resp.Header.Get("Content-Length"))
	c.Header("Cache-Control", "public, max-age=31536000") // Cache por 1 año
	c.Header("Access-Control-Allow-Origin", "*")          // Permitir CORS

	// Copiar el contenido de la imagen
	_, err = io.Copy(c.Writer, resp.Body)
	if err != nil {
		// Si falla al copiar, no podemos enviar JSON porque ya empezamos a escribir la respuesta
		c.Abort()
		return
	}
}

// isValidPocketBaseURL valida que la URL sea de PocketBase
func isValidPocketBaseURL(url string) bool {
	// Verificar que la URL contenga /api/files/ que es el patrón de PocketBase
	// También verificar que sea localhost o 127.0.0.1 para seguridad
	if len(url) < 10 {
		return false
	}

	// Debe contener /api/files/ (patrón de PocketBase)
	if !contains(url, "/api/files/") {
		return false
	}

	// Debe ser localhost o 127.0.0.1 (seguridad)
	if !contains(url, "localhost") && !contains(url, "127.0.0.1") {
		return false
	}

	return true
}

// contains verifica si una cadena contiene una subcadena
func contains(s, substr string) bool {
	return len(s) >= len(substr) && (s == substr || len(s) > len(substr) &&
		(s[:len(substr)] == substr || s[len(s)-len(substr):] == substr ||
			findSubstring(s, substr)))
}

// findSubstring busca una subcadena en una cadena
func findSubstring(s, substr string) bool {
	for i := 0; i <= len(s)-len(substr); i++ {
		if s[i:i+len(substr)] == substr {
			return true
		}
	}
	return false
}

// Helper para convertir *string a pgtype.UUID (empty si nil)
func pgUUIDOrEmpty(s *string) pgtype.UUID {
	if s == nil || *s == "" {
		return pgtype.UUID{}
	}
	uuid, err := toPgUUID(*s)
	if err != nil {
		return pgtype.UUID{}
	}
	return uuid
}
