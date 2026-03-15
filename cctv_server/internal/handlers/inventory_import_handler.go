package handlers

import (
	"encoding/json"
	"net/http"

	"github.com/gin-gonic/gin"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/symtickets/cctv_server/internal/database"
	"github.com/symtickets/cctv_server/internal/middleware"
)

type InventoryImportHandler struct {
	db      *pgxpool.Pool
	queries *database.Queries
}

func NewInventoryImportHandler(db *pgxpool.Pool, queries *database.Queries) *InventoryImportHandler {
	return &InventoryImportHandler{
		db:      db,
		queries: queries,
	}
}

// CreateImportBatchRequest represents the request body for creating an import batch
type CreateImportBatchRequest struct {
	BatchName      string                 `json:"batch_name" binding:"required"`
	SourceType     string                 `json:"source_type" binding:"required"` // excel, csv, ocr_image
	SourceFilename string                 `json:"source_filename"`
	TargetTable    string                 `json:"target_table" binding:"required"` // nvr_servers, cameras
	ColumnMapping  map[string]string      `json:"column_mapping" binding:"required"`
	Data           []map[string]interface{} `json:"data" binding:"required"`
}

// ListImportBatches godoc
// @Summary List import batches
// @Description Get a paginated list of import batches for the authenticated tenant
// @Tags inventory-import
// @Accept json
// @Produce json
// @Param limit query int false "Number of items to return" default(20)
// @Param offset query int false "Number of items to skip" default(0)
// @Success 200 {array} ImportBatchResponse
// @Failure 400 {object} ErrorResponse
// @Failure 500 {object} ErrorResponse
// @Router /inventory/import/batches [get]
// @Security BearerAuth
func (h *InventoryImportHandler) ListImportBatches(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	limit := getIntQuery(c, "limit", 20)
	offset := getIntQuery(c, "offset", 0)

	pgTenantID, err := toPgUUID(tenantID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid tenant ID format"})
		return
	}

	batches, err := h.queries.ListImportBatchesByTenant(c.Request.Context(), pgTenantID, int32(limit), int32(offset))
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to fetch import batches"})
		return
	}

	c.JSON(http.StatusOK, batches)
}

// GetImportBatch godoc
// @Summary Get import batch by ID
// @Description Get detailed information about a specific import batch
// @Tags inventory-import
// @Accept json
// @Produce json
// @Param id path string true "Import Batch ID (UUID)"
// @Success 200 {object} ImportBatchDetailResponse
// @Failure 400 {object} ErrorResponse
// @Failure 404 {object} ErrorResponse
// @Router /inventory/import/batches/{id} [get]
// @Security BearerAuth
func (h *InventoryImportHandler) GetImportBatch(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	batchID := c.Param("id")

	pgBatchID, err := toPgUUID(batchID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid batch ID format"})
		return
	}

	pgTenantID, err := toPgUUID(tenantID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid tenant ID format"})
		return
	}

	batch, err := h.queries.GetImportBatchByID(c.Request.Context(), pgBatchID, pgTenantID)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "import batch not found"})
		return
	}

	// Get item counts
	itemCounts, err := h.queries.CountImportBatchItemsByStatus(c.Request.Context(), pgBatchID, pgTenantID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to fetch item counts"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"batch":       batch,
		"item_counts": itemCounts,
	})
}

// GetImportBatchItems godoc
// @Summary Get items from an import batch
// @Description Get paginated list of items from an import batch
// @Tags inventory-import
// @Accept json
// @Produce json
// @Param id path string true "Import Batch ID (UUID)"
// @Param status query string false "Filter by status" Enums(pending, success, error, skipped)
// @Param limit query int false "Number of items to return" default(50)
// @Param offset query int false "Number of items to skip" default(0)
// @Success 200 {array} ImportBatchItemResponse
// @Failure 400 {object} ErrorResponse
// @Failure 500 {object} ErrorResponse
// @Router /inventory/import/batches/{id}/items [get]
// @Security BearerAuth
func (h *InventoryImportHandler) GetImportBatchItems(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	batchID := c.Param("id")
	status := c.Query("status")
	limit := getIntQuery(c, "limit", 50)
	offset := getIntQuery(c, "offset", 0)

	pgBatchID, err := toPgUUID(batchID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid batch ID format"})
		return
	}

	pgTenantID, err := toPgUUID(tenantID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid tenant ID format"})
		return
	}

	var items interface{}

	if status != "" {
		items, err = h.queries.ListImportBatchItemsByStatus(c.Request.Context(), pgBatchID, pgTenantID, &status, int32(limit), int32(offset))
	} else {
		items, err = h.queries.ListImportBatchItems(c.Request.Context(), pgBatchID, pgTenantID, int32(limit), int32(offset))
	}

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to fetch batch items"})
		return
	}

	c.JSON(http.StatusOK, items)
}

// GetImportBatchErrors godoc
// @Summary Get errors from an import batch
// @Description Get all items with errors from an import batch
// @Tags inventory-import
// @Accept json
// @Produce json
// @Param id path string true "Import Batch ID (UUID)"
// @Success 200 {array} ImportBatchItemResponse
// @Failure 400 {object} ErrorResponse
// @Failure 500 {object} ErrorResponse
// @Router /inventory/import/batches/{id}/errors [get]
// @Security BearerAuth
func (h *InventoryImportHandler) GetImportBatchErrors(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	batchID := c.Param("id")

	pgBatchID, err := toPgUUID(batchID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid batch ID format"})
		return
	}

	pgTenantID, err := toPgUUID(tenantID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid tenant ID format"})
		return
	}

	errors, err := h.queries.GetImportBatchItemErrors(c.Request.Context(), pgBatchID, pgTenantID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to fetch batch errors"})
		return
	}

	c.JSON(http.StatusOK, errors)
}

// CreateImportBatch godoc
// @Summary Create an import batch
// @Description Create a new import batch with data to be processed
// @Tags inventory-import
// @Accept json
// @Produce json
// @Param body body CreateImportBatchRequest true "Import batch data"
// @Success 201 {object} ImportBatchResponse
// @Failure 400 {object} ErrorResponse
// @Failure 500 {object} ErrorResponse
// @Router /inventory/import/batches [post]
// @Security BearerAuth
func (h *InventoryImportHandler) CreateImportBatch(c *gin.Context) {
	var req CreateImportBatchRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// Validate target table
	validTables := map[string]bool{
		"nvr_servers": true,
		"cameras":     true,
	}
	if !validTables[req.TargetTable] {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid target table, must be 'nvr_servers' or 'cameras'"})
		return
	}

	// Validate source type
	validSources := map[string]bool{
		"excel":     true,
		"csv":       true,
		"ocr_image": true,
		"api":       true,
		"manual":    true,
	}
	if !validSources[req.SourceType] {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid source type"})
		return
	}

	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)

	pgTenantID, err := toPgUUID(tenantID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid tenant ID format"})
		return
	}

	pgUserID, _ := toPgUUID(userID)

	// Convert column mapping to JSON
	columnMappingJSON, err := json.Marshal(req.ColumnMapping)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid column mapping"})
		return
	}

	// Create the batch
	var sourceFilename *string
	if req.SourceFilename != "" {
		sourceFilename = &req.SourceFilename
	}
	
	totalRows := int32(len(req.Data))
	
	batch, err := h.queries.CreateImportBatch(
		c.Request.Context(),
		pgTenantID,
		req.BatchName,
		database.InventoryImportSourceType(req.SourceType),
		sourceFilename,
		req.TargetTable,
		columnMappingJSON,
		&totalRows,
		pgtype.UUID{}, // sourceFileID - empty for now
		pgUserID,
	)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to create import batch", "details": err.Error()})
		return
	}

	// Create batch items
	for i, row := range req.Data {
		rowJSON, err := json.Marshal(row)
		if err != nil {
			continue
		}

		pendingStatus := "pending"
		_, err = h.queries.CreateImportBatchItem(
			c.Request.Context(),
			pgTenantID,
			batch.ID,
			int32(i+1),
			rowJSON,
			&pendingStatus,
		)
		if err != nil {
			// Log error but continue
			continue
		}
	}

	c.JSON(http.StatusCreated, batch)
}

// ProcessImportBatch godoc
// @Summary Process an import batch
// @Description Start processing an import batch (async operation)
// @Tags inventory-import
// @Accept json
// @Produce json
// @Param id path string true "Import Batch ID (UUID)"
// @Success 202 {object} gin.H
// @Failure 400 {object} ErrorResponse
// @Failure 404 {object} ErrorResponse
// @Router /inventory/import/batches/{id}/process [post]
// @Security BearerAuth
func (h *InventoryImportHandler) ProcessImportBatch(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	batchID := c.Param("id")

	pgBatchID, err := toPgUUID(batchID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid batch ID format"})
		return
	}

	pgTenantID, err := toPgUUID(tenantID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid tenant ID format"})
		return
	}

	// Get the batch
	batch, err := h.queries.GetImportBatchByID(c.Request.Context(), pgBatchID, pgTenantID)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "import batch not found"})
		return
	}

	// Check if batch can be processed
	if batch.Status.InventoryImportStatus != database.InventoryImportStatusPending {
		c.JSON(http.StatusBadRequest, gin.H{"error": "batch is already being processed or completed"})
		return
	}

	// Update status to processing
	err = h.queries.UpdateImportBatchStatus(c.Request.Context(), pgBatchID, pgTenantID, database.NullInventoryImportStatus{
		InventoryImportStatus: database.InventoryImportStatusProcessing,
		Valid:                 true,
	}, nil)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to update batch status"})
		return
	}

	// TODO: Trigger async processing
	// For now, we'll return accepted and process synchronously would be done in background

	c.JSON(http.StatusAccepted, gin.H{
		"message":  "import batch processing started",
		"batch_id": batchID,
	})
}

// CancelImportBatch godoc
// @Summary Cancel an import batch
// @Description Cancel a pending import batch
// @Tags inventory-import
// @Accept json
// @Produce json
// @Param id path string true "Import Batch ID (UUID)"
// @Success 200 {object} gin.H
// @Failure 400 {object} ErrorResponse
// @Failure 404 {object} ErrorResponse
// @Router /inventory/import/batches/{id}/cancel [post]
// @Security BearerAuth
func (h *InventoryImportHandler) CancelImportBatch(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	batchID := c.Param("id")

	pgBatchID, err := toPgUUID(batchID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid batch ID format"})
		return
	}

	pgTenantID, err := toPgUUID(tenantID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid tenant ID format"})
		return
	}

	err = h.queries.UpdateImportBatchStatus(c.Request.Context(), pgBatchID, pgTenantID, database.NullInventoryImportStatus{
		InventoryImportStatus: database.InventoryImportStatusCancelled,
		Valid:                 true,
	}, nil)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to cancel batch"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "import batch cancelled"})
}

// DeleteImportBatch godoc
// @Summary Delete an import batch
// @Description Delete an import batch and all its items
// @Tags inventory-import
// @Accept json
// @Produce json
// @Param id path string true "Import Batch ID (UUID)"
// @Success 204 "No Content"
// @Failure 400 {object} ErrorResponse
// @Failure 404 {object} ErrorResponse
// @Router /inventory/import/batches/{id} [delete]
// @Security BearerAuth
func (h *InventoryImportHandler) DeleteImportBatch(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	batchID := c.Param("id")

	pgBatchID, err := toPgUUID(batchID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid batch ID format"})
		return
	}

	pgTenantID, err := toPgUUID(tenantID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid tenant ID format"})
		return
	}

	// Delete items first
	err = h.queries.DeleteImportBatchItems(c.Request.Context(), pgBatchID, pgTenantID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to delete batch items"})
		return
	}

	// Delete batch
	err = h.queries.DeleteImportBatch(c.Request.Context(), pgBatchID, pgTenantID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to delete batch"})
		return
	}

	c.Status(http.StatusNoContent)
}

// GetImportStats godoc
// @Summary Get import statistics
// @Description Get statistics about import batches for the authenticated tenant
// @Tags inventory-import
// @Accept json
// @Produce json
// @Success 200 {object} ImportStatsResponse
// @Failure 400 {object} ErrorResponse
// @Failure 500 {object} ErrorResponse
// @Router /inventory/import/stats [get]
// @Security BearerAuth
func (h *InventoryImportHandler) GetImportStats(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)

	pgTenantID, err := toPgUUID(tenantID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid tenant ID format"})
		return
	}

	stats, err := h.queries.GetImportBatchStats(c.Request.Context(), pgTenantID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to fetch import stats"})
		return
	}

	c.JSON(http.StatusOK, stats)
}

// ValidateImportDataRequest represents a validation request
type ValidateImportDataRequest struct {
	TargetTable   string                   `json:"target_table" binding:"required"`
	ColumnMapping map[string]string        `json:"column_mapping" binding:"required"`
	SampleData    []map[string]interface{} `json:"sample_data" binding:"required"`
}

// ValidateImportData godoc
// @Summary Validate import data
// @Description Validate import data before creating a batch
// @Tags inventory-import
// @Accept json
// @Produce json
// @Param body body ValidateImportDataRequest true "Data to validate"
// @Success 200 {object} ValidationResultResponse
// @Failure 400 {object} ErrorResponse
// @Router /inventory/import/validate [post]
// @Security BearerAuth
func (h *InventoryImportHandler) ValidateImportData(c *gin.Context) {
	var req ValidateImportDataRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	errors := []map[string]interface{}{}
	warnings := []map[string]interface{}{}

	// Validate column mapping
	requiredColumns := getRequiredColumns(req.TargetTable)
	for _, col := range requiredColumns {
		found := false
		for _, mappedCol := range req.ColumnMapping {
			if mappedCol == col {
				found = true
				break
			}
		}
		if !found {
			errors = append(errors, map[string]interface{}{
				"type":    "missing_required_column",
				"column":  col,
				"message": "Required column is not mapped",
			})
		}
	}

	// Validate sample data
	for i, row := range req.SampleData {
		rowErrors := validateRow(row, req.ColumnMapping, req.TargetTable)
		for _, err := range rowErrors {
			err["row"] = i + 1
			if err["severity"] == "error" {
				errors = append(errors, err)
			} else {
				warnings = append(warnings, err)
			}
		}
	}

	isValid := len(errors) == 0

	c.JSON(http.StatusOK, gin.H{
		"valid":    isValid,
		"errors":   errors,
		"warnings": warnings,
	})
}

// Helper functions

func getRequiredColumns(targetTable string) []string {
	switch targetTable {
	case "nvr_servers":
		return []string{"name"}
	case "cameras":
		return []string{"name"}
	default:
		return []string{}
	}
}

func validateRow(row map[string]interface{}, columnMapping map[string]string, targetTable string) []map[string]interface{} {
	var issues []map[string]interface{}

	// Check for required fields
	requiredColumns := getRequiredColumns(targetTable)
	for _, reqCol := range requiredColumns {
		for sourceCol, targetCol := range columnMapping {
			if targetCol == reqCol {
				if val, ok := row[sourceCol]; !ok || val == nil || val == "" {
					issues = append(issues, map[string]interface{}{
						"severity": "error",
						"column":   sourceCol,
						"message":  "Required field is empty",
					})
				}
			}
		}
	}

	// Validate IP addresses if present
	for sourceCol, targetCol := range columnMapping {
		if targetCol == "ip_address" {
			if val, ok := row[sourceCol]; ok && val != nil && val != "" {
				// Basic IP validation (could be more sophisticated)
				ipStr, ok := val.(string)
				if ok && ipStr != "" {
					// Simple check - real validation would be more complex
					if len(ipStr) < 7 {
						issues = append(issues, map[string]interface{}{
							"severity": "warning",
							"column":   sourceCol,
							"message":  "IP address format may be invalid",
						})
					}
				}
			}
		}
	}

	return issues
}
