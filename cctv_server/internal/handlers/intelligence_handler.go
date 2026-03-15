package handlers

import (
	"encoding/json"
	"net/http"
	"strconv"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/symtickets/cctv_server/internal/database"
	"github.com/symtickets/cctv_server/internal/middleware"
)

type IntelligenceHandler struct {
	db      *pgxpool.Pool
	queries *database.Queries
}

func NewIntelligenceHandler(db *pgxpool.Pool, queries *database.Queries) *IntelligenceHandler {
	return &IntelligenceHandler{
		db:      db,
		queries: queries,
	}
}

// ListModelConfigs godoc
// @Summary List AI model configurations
// @Description Get list of AI model configurations for tenant
// @Tags intelligence
// @Produce json
// @Success 200 {array} ModelConfigResponse
// @Failure 500 {object} ErrorResponse
// @Router /intelligence/models [get]
// @Security BearerAuth
func (h *IntelligenceHandler) ListModelConfigs(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	pgTenantID, _ := toPgUUID(tenantID)

	configs, err := h.queries.ListModelConfigs(c.Request.Context(), pgTenantID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to list model configs"})
		return
	}

	responses := make([]ModelConfigResponse, len(configs))
	for i, config := range configs {
		var capabilities map[string]interface{}
		json.Unmarshal(config.Capabilities, &capabilities)

		responses[i] = ModelConfigResponse{
			ID:                  pgUUIDToString(config.ID),
			TenantID:            pgUUIDToString(config.TenantID),
			Name:                config.Name,
			Provider:            config.Provider,
			ModelName:           config.ModelName,
			DefaultMaxTokens:    config.DefaultMaxTokens,
			MaxTokensPerRequest: config.MaxTokensPerRequest,
			MaxRequestsPerDay:   config.MaxRequestsPerDay,
			IsActive:            boolValue(config.IsActive),
			IsDefault:           boolValue(config.IsDefault),
			Description:         config.Description,
			Capabilities:        capabilities,
			CreatedAt:           config.CreatedAt.Time.Format(time.RFC3339),
		}
	}

	c.JSON(http.StatusOK, responses)
}

// ListPromptTemplates godoc
// @Summary List prompt templates
// @Description Get list of available prompt templates
// @Tags intelligence
// @Produce json
// @Param category query string false "Filter by category"
// @Success 200 {array} PromptTemplateResponse
// @Failure 500 {object} ErrorResponse
// @Router /intelligence/templates [get]
// @Security BearerAuth
func (h *IntelligenceHandler) ListPromptTemplates(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	category := c.Query("category")

	pgTenantID, _ := toPgUUID(tenantID)

	var templates []database.IntelligencePromptTemplate
	var err error

	if category != "" {
		templates, err = h.queries.ListPromptTemplatesByCategory(c.Request.Context(), category, pgTenantID)
	} else {
		templates, err = h.queries.ListPromptTemplates(c.Request.Context(), pgTenantID)
	}

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to list templates"})
		return
	}

	responses := make([]PromptTemplateResponse, len(templates))
	for i, template := range templates {
		var variables []string
		json.Unmarshal(template.Variables, &variables)

		responses[i] = PromptTemplateResponse{
			ID:                 pgUUIDToString(template.ID),
			Name:               template.Name,
			Category:           template.Category,
			SystemPrompt:       template.SystemPrompt,
			UserPromptTemplate: template.UserPromptTemplate,
			MaxTokens:          template.MaxTokens,
			ResponseFormat:     template.ResponseFormat,
			Description:        template.Description,
			Variables:          variables,
			IsActive:           boolValue(template.IsActive),
			Version:            int32Value(template.Version),
			CreatedAt:          template.CreatedAt.Time.Format(time.RFC3339),
		}
	}

	c.JSON(http.StatusOK, responses)
}

// ListAnalyses godoc
// @Summary List AI analyses
// @Description Get list of AI analyses
// @Tags intelligence
// @Produce json
// @Param limit query int false "Limit" default(20)
// @Param offset query int false "Offset" default(0)
// @Param type query string false "Filter by analysis type"
// @Success 200 {array} AnalysisResponse
// @Failure 500 {object} ErrorResponse
// @Router /intelligence/analyses [get]
// @Security BearerAuth
func (h *IntelligenceHandler) ListAnalyses(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	limit, _ := strconv.Atoi(c.DefaultQuery("limit", "20"))
	offset, _ := strconv.Atoi(c.DefaultQuery("offset", "0"))
	analysisType := c.DefaultQuery("type", "")

	pgTenantID, _ := toPgUUID(tenantID)

	analyses, err := h.queries.ListAnalysesByType(
		c.Request.Context(),
		pgTenantID,
		analysisType,
		int32(limit),
		int32(offset),
	)

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to list analyses"})
		return
	}

	responses := make([]AnalysisResponse, len(analyses))
	for i, analysis := range analyses {
		var result map[string]interface{}
		json.Unmarshal(analysis.Result, &result)

		responses[i] = AnalysisResponse{
			ID:           pgUUIDToString(analysis.ID),
			AnalysisType: analysis.AnalysisType,
			InputType:    analysis.InputType,
			Result:       result,
			ModelUsed:    analysis.ModelUsed,
			IsVerified:   boolValue(analysis.IsVerified),
			IsCorrect:    analysis.IsCorrect,
			CreatedAt:    analysis.CreatedAt.Time.Format(time.RFC3339),
		}
	}

	c.JSON(http.StatusOK, responses)
}

// GetUsageStats godoc
// @Summary Get AI usage statistics
// @Description Get usage and cost statistics for AI
// @Tags intelligence
// @Produce json
// @Success 200 {object} UsageStatsResponse
// @Failure 500 {object} ErrorResponse
// @Router /intelligence/usage [get]
// @Security BearerAuth
func (h *IntelligenceHandler) GetUsageStats(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	pgTenantID, _ := toPgUUID(tenantID)

	totalTokens, err := h.queries.GetTotalTokensUsed(c.Request.Context(), pgTenantID)
	if err != nil {
		totalTokens = 0
	}

	totalCostInterface, err := h.queries.GetTotalCost(c.Request.Context(), pgTenantID)
	totalCost := 0.0
	if err == nil && totalCostInterface != nil {
		// Type assertion para convertir interface{} a float64
		switch v := totalCostInterface.(type) {
		case float64:
			totalCost = v
		case string:
			// Si viene como string, intentar parsear
			totalCost = 0.0
		}
	}

	// Estadísticas simplificadas
	response := UsageStatsResponse{
		TotalAPICalls:   0, // Requeriría query adicional
		SuccessfulCalls: 0,
		FailedCalls:     0,
		TotalTokens:     totalTokens,
		TotalCostUSD:    totalCost,
		UsageByProvider: make(map[string]interface{}),
	}

	c.JSON(http.StatusOK, response)
}
