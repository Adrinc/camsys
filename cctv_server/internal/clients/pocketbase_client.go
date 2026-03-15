package clients

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"mime/multipart"
	"net/http"
	"net/url"
	"time"
)

// PocketbaseClient maneja las comunicaciones con Pocketbase
type PocketbaseClient struct {
	baseURL        string
	client         *http.Client
	authToken      string
	collectionName string
}

// PocketbaseFileResponse representa la respuesta de Pocketbase al subir un archivo
type PocketbaseFileResponse struct {
	ID               string `json:"id"`
	CollectionId     string `json:"collectionId"`
	CollectionName   string `json:"collectionName"`
	Name             string `json:"name"`
	File             string `json:"file"`
	OriginalFilename string `json:"original_filename"`
	FileCategory     string `json:"file_category"`
	FileType         string `json:"file_type"`
	EntityType       string `json:"entity_type"`
	EntityID         int    `json:"entity_id"`
	AssociationType  string `json:"association_type"`
	Description      string `json:"description"`
	UploadedBy       string `json:"uploaded_by"`
	FileHash         string `json:"file_hash"`
	IsPublic         bool   `json:"is_public"`
	Width            int    `json:"width"`
	Height           int    `json:"height"`
	Duration         int    `json:"duration"`
	Tags             string `json:"tags"`
	CreatedAt        string `json:"created"`
	UpdatedAt        string `json:"updated"`
	URL              string `json:"url"`
	ThumbnailURL     string `json:"thumbnail_url,omitempty"`

	// Campos legacy para compatibilidad
	Filename string `json:"filename"`
	Size     int64  `json:"size"`
	MimeType string `json:"mime_type"`
}

// PocketbaseAuthResponse para autenticación
type PocketbaseAuthResponse struct {
	Token string `json:"token"`
	User  struct {
		ID       string `json:"id"`
		Username string `json:"username"`
		Email    string `json:"email"`
	} `json:"user"`
}

// PocketbaseError representa un error de Pocketbase
type PocketbaseError struct {
	Code    int                    `json:"code"`
	Message string                 `json:"message"`
	Data    map[string]interface{} `json:"data"`
}

func (e PocketbaseError) Error() string {
	return fmt.Sprintf("Pocketbase error [%d]: %s", e.Code, e.Message)
}

// NewPocketbaseClient crea una nueva instancia del cliente Pocketbase
func NewPocketbaseClient(baseURL string) *PocketbaseClient {
	return &PocketbaseClient{
		baseURL:        baseURL,
		collectionName: "users_avatars", // Default collection
		client: &http.Client{
			Timeout: 30 * time.Second,
		},
	}
}

// SetCollectionName establece el nombre de la colección a usar
func (p *PocketbaseClient) SetCollectionName(name string) {
	p.collectionName = name
}

// GetCollectionName obtiene el nombre de la colección actual
func (p *PocketbaseClient) GetCollectionName() string {
	return p.collectionName
}

// SetAuthToken establece el token de autenticación
func (p *PocketbaseClient) SetAuthToken(token string) {
	p.authToken = token
}

// Authenticate autentica con Pocketbase usando credenciales de admin
// Compatible con PocketBase v0.23+ que usa la colección _superusers
func (p *PocketbaseClient) Authenticate(email, password string) error {
	authData := map[string]string{
		"identity": email,
		"password": password,
	}

	jsonData, err := json.Marshal(authData)
	if err != nil {
		return fmt.Errorf("error marshaling auth data: %w", err)
	}

	// PocketBase v0.23+ usa /api/collections/_superusers/auth-with-password
	req, err := http.NewRequest("POST", p.baseURL+"/api/collections/_superusers/auth-with-password", bytes.NewBuffer(jsonData))
	if err != nil {
		return fmt.Errorf("error creating auth request: %w", err)
	}

	req.Header.Set("Content-Type", "application/json")

	resp, err := p.client.Do(req)
	if err != nil {
		return fmt.Errorf("error executing auth request: %w", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		body, _ := io.ReadAll(resp.Body)
		return fmt.Errorf("authentication failed with status %d: %s", resp.StatusCode, string(body))
	}

	// PocketBase v0.23+ devuelve la respuesta en un formato diferente
	var authResp struct {
		Token  string `json:"token"`
		Record struct {
			ID    string `json:"id"`
			Email string `json:"email"`
		} `json:"record"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&authResp); err != nil {
		return fmt.Errorf("error decoding auth response: %w", err)
	}

	p.authToken = authResp.Token
	return nil
}

// UploadFile sube un archivo a Pocketbase
func (p *PocketbaseClient) UploadFile(file multipart.File, header *multipart.FileHeader, metadata map[string]string) (*PocketbaseFileResponse, error) {
	// Reset file position
	if _, err := file.Seek(0, 0); err != nil {
		return nil, fmt.Errorf("error resetting file position: %w", err)
	}

	// Crear buffer para multipart form
	var buf bytes.Buffer
	writer := multipart.NewWriter(&buf)

	// Agregar archivo
	part, err := writer.CreateFormFile("File", header.Filename)
	if err != nil {
		return nil, fmt.Errorf("error creating form file: %w", err)
	}

	if _, err = io.Copy(part, file); err != nil {
		return nil, fmt.Errorf("error copying file: %w", err)
	}

	// Agregar metadatos si se proporcionan
	for key, value := range metadata {
		if writeErr := writer.WriteField(key, value); writeErr != nil {
			return nil, fmt.Errorf("error writing field %s: %w", key, writeErr)
		}
	}

	writer.Close()

	// Crear request
	req, err := http.NewRequest("POST", p.baseURL+"/api/collections/"+p.collectionName+"/records", &buf)
	if err != nil {
		return nil, fmt.Errorf("error creating upload request: %w", err)
	}

	req.Header.Set("Content-Type", writer.FormDataContentType())
	if p.authToken != "" {
		req.Header.Set("Authorization", "Bearer "+p.authToken)
	}

	// Enviar request
	resp, err := p.client.Do(req)
	if err != nil {
		return nil, fmt.Errorf("error executing upload request: %w", err)
	}
	defer resp.Body.Close()

	// Leer respuesta
	respBody, err := io.ReadAll(resp.Body)
	if err != nil {
		return nil, fmt.Errorf("error reading response body: %w", err)
	}

	if resp.StatusCode != http.StatusOK {
		var pocketbaseErr PocketbaseError
		if unmarshalErr := json.Unmarshal(respBody, &pocketbaseErr); unmarshalErr == nil {
			return nil, pocketbaseErr
		}
		return nil, fmt.Errorf("upload failed with status %d: %s", resp.StatusCode, string(respBody))
	}

	var pocketbaseResp PocketbaseFileResponse
	if err = json.Unmarshal(respBody, &pocketbaseResp); err != nil {
		return nil, fmt.Errorf("error decoding upload response: %w", err)
	}

	// Construir URLs completas
	// Usar el campo File que contiene el nombre real del archivo en PocketBase
	fileName := pocketbaseResp.File
	if fileName == "" {
		fileName = pocketbaseResp.Filename // fallback
	}

	// Usar el nombre de la colección en las URLs (más estable que el ID)
	// PocketBase acepta tanto el nombre como el ID en las URLs
	collectionRef := pocketbaseResp.CollectionName
	if collectionRef == "" {
		// Fallback al nombre de la colección configurada
		collectionRef = p.collectionName
	}

	pocketbaseResp.URL = p.baseURL + "/api/files/" + collectionRef + "/" + pocketbaseResp.ID + "/" + fileName
	pocketbaseResp.Filename = fileName // establecer el nombre del archivo para compatibilidad
	if pocketbaseResp.ThumbnailURL != "" || fileName != "" {
		pocketbaseResp.ThumbnailURL = p.baseURL + "/api/files/" + collectionRef + "/" + pocketbaseResp.ID + "/" + fileName + "?thumb=200x200"
	}

	return &pocketbaseResp, nil
}

// FindFileByEntityAndType busca un archivo existente por entidad y tipo de asociación
func (p *PocketbaseClient) FindFileByEntityAndType(entityType, entityID, associationType string) (*PocketbaseFileResponse, error) {
	// Usar URL encoding para el filtro de PocketBase
	filter := fmt.Sprintf("entity_type='%s'&&entity_id='%s'&&association_type='%s'",
		entityType, entityID, associationType)
	requestURL := fmt.Sprintf("%s/api/collections/%s/records?filter=%s",
		p.baseURL, p.collectionName, url.QueryEscape(filter))

	req, err := http.NewRequest("GET", requestURL, nil)
	if err != nil {
		return nil, fmt.Errorf("error creating search request: %w", err)
	}

	if p.authToken != "" {
		req.Header.Set("Authorization", "Bearer "+p.authToken)
	}

	resp, err := p.client.Do(req)
	if err != nil {
		return nil, fmt.Errorf("error executing search request: %w", err)
	}
	defer resp.Body.Close()

	respBody, err := io.ReadAll(resp.Body)
	if err != nil {
		return nil, fmt.Errorf("error reading search response: %w", err)
	}

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("search failed with status %d: %s", resp.StatusCode, string(respBody))
	}

	var searchResp struct {
		Items []PocketbaseFileResponse `json:"items"`
	}

	if err = json.Unmarshal(respBody, &searchResp); err != nil {
		return nil, fmt.Errorf("error decoding search response: %w", err)
	}

	if len(searchResp.Items) == 0 {
		return nil, nil // No se encontró archivo existente
	}

	return &searchResp.Items[0], nil // Retornar el primer resultado
}

// FindAvatarByUserID busca un avatar existente para un usuario específico
func (p *PocketbaseClient) FindAvatarByUserID(userID string) (*PocketbaseFileResponse, error) {
	// Filtro simple por user_id
	filter := fmt.Sprintf("user_id='%s'", userID)
	requestURL := fmt.Sprintf("%s/api/collections/%s/records?filter=%s",
		p.baseURL, p.collectionName, url.QueryEscape(filter))

	req, err := http.NewRequest("GET", requestURL, nil)
	if err != nil {
		return nil, fmt.Errorf("error creating search request: %w", err)
	}

	if p.authToken != "" {
		req.Header.Set("Authorization", "Bearer "+p.authToken)
	}

	resp, err := p.client.Do(req)
	if err != nil {
		return nil, fmt.Errorf("error executing search request: %w", err)
	}
	defer resp.Body.Close()

	respBody, err := io.ReadAll(resp.Body)
	if err != nil {
		return nil, fmt.Errorf("error reading search response: %w", err)
	}

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("search failed with status %d: %s", resp.StatusCode, string(respBody))
	}

	var searchResp struct {
		Items []PocketbaseFileResponse `json:"items"`
	}

	if err = json.Unmarshal(respBody, &searchResp); err != nil {
		return nil, fmt.Errorf("error decoding search response: %w", err)
	}

	if len(searchResp.Items) == 0 {
		return nil, nil // No se encontró archivo existente
	}

	return &searchResp.Items[0], nil // Retornar el primer resultado
}

// FindLogoByTenantID busca un logo existente para un tenant específico
func (p *PocketbaseClient) FindLogoByTenantID(tenantID string) (*PocketbaseFileResponse, error) {
	// Filtro simple por tenant_id
	filter := fmt.Sprintf("tenant_id='%s'", tenantID)
	requestURL := fmt.Sprintf("%s/api/collections/%s/records?filter=%s",
		p.baseURL, p.collectionName, url.QueryEscape(filter))

	req, err := http.NewRequest("GET", requestURL, nil)
	if err != nil {
		return nil, fmt.Errorf("error creating search request: %w", err)
	}

	if p.authToken != "" {
		req.Header.Set("Authorization", "Bearer "+p.authToken)
	}

	resp, err := p.client.Do(req)
	if err != nil {
		return nil, fmt.Errorf("error executing search request: %w", err)
	}
	defer resp.Body.Close()

	respBody, err := io.ReadAll(resp.Body)
	if err != nil {
		return nil, fmt.Errorf("error reading search response: %w", err)
	}

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("search failed with status %d: %s", resp.StatusCode, string(respBody))
	}

	var searchResp struct {
		Items []PocketbaseFileResponse `json:"items"`
	}

	if err = json.Unmarshal(respBody, &searchResp); err != nil {
		return nil, fmt.Errorf("error decoding search response: %w", err)
	}

	if len(searchResp.Items) == 0 {
		return nil, nil // No se encontró logo existente
	}

	return &searchResp.Items[0], nil // Retornar el primer resultado
}

// UpdateFile actualiza un registro existente en PocketBase
func (p *PocketbaseClient) UpdateFile(fileID string, file multipart.File, header *multipart.FileHeader, metadata map[string]string) (*PocketbaseFileResponse, error) {
	// Reset file position
	if _, err := file.Seek(0, 0); err != nil {
		return nil, fmt.Errorf("error resetting file position: %w", err)
	}

	// Crear buffer para multipart form
	var buf bytes.Buffer
	writer := multipart.NewWriter(&buf)

	// Agregar archivo
	part, err := writer.CreateFormFile("File", header.Filename)
	if err != nil {
		return nil, fmt.Errorf("error creating form file: %w", err)
	}

	if _, err = io.Copy(part, file); err != nil {
		return nil, fmt.Errorf("error copying file: %w", err)
	}

	// Agregar metadatos si se proporcionan
	for key, value := range metadata {
		if writeErr := writer.WriteField(key, value); writeErr != nil {
			return nil, fmt.Errorf("error writing field %s: %w", key, writeErr)
		}
	}

	writer.Close()

	// Crear request PATCH para actualizar
	req, err := http.NewRequest("PATCH", p.baseURL+"/api/collections/"+p.collectionName+"/records/"+fileID, &buf)
	if err != nil {
		return nil, fmt.Errorf("error creating update request: %w", err)
	}

	req.Header.Set("Content-Type", writer.FormDataContentType())
	if p.authToken != "" {
		req.Header.Set("Authorization", "Bearer "+p.authToken)
	}

	// Enviar request
	resp, err := p.client.Do(req)
	if err != nil {
		return nil, fmt.Errorf("error executing update request: %w", err)
	}
	defer resp.Body.Close()

	// Leer respuesta
	respBody, err := io.ReadAll(resp.Body)
	if err != nil {
		return nil, fmt.Errorf("error reading response body: %w", err)
	}

	if resp.StatusCode != http.StatusOK {
		var pocketbaseErr PocketbaseError
		if unmarshalErr := json.Unmarshal(respBody, &pocketbaseErr); unmarshalErr == nil {
			return nil, pocketbaseErr
		}
		return nil, fmt.Errorf("update failed with status %d: %s", resp.StatusCode, string(respBody))
	}

	var pocketbaseResp PocketbaseFileResponse
	if err = json.Unmarshal(respBody, &pocketbaseResp); err != nil {
		return nil, fmt.Errorf("error decoding update response: %w", err)
	}

	// Construir URLs completas
	fileName := pocketbaseResp.File
	if fileName == "" {
		fileName = pocketbaseResp.Filename // fallback
	}

	// Usar el nombre de la colección en las URLs (más estable que el ID)
	collectionRef := pocketbaseResp.CollectionName
	if collectionRef == "" {
		collectionRef = p.collectionName
	}

	pocketbaseResp.URL = p.baseURL + "/api/files/" + collectionRef + "/" + pocketbaseResp.ID + "/" + fileName
	pocketbaseResp.Filename = fileName
	if fileName != "" {
		pocketbaseResp.ThumbnailURL = p.baseURL + "/api/files/" + collectionRef + "/" + pocketbaseResp.ID + "/" + fileName + "?thumb=200x200"
	}

	return &pocketbaseResp, nil
}

// GetFile obtiene información de un archivo por ID
func (p *PocketbaseClient) GetFile(fileID string) (*PocketbaseFileResponse, error) {
	req, err := http.NewRequest("GET", p.baseURL+"/api/collections/"+p.collectionName+"/records/"+fileID, nil)
	if err != nil {
		return nil, fmt.Errorf("error creating get file request: %w", err)
	}

	if p.authToken != "" {
		req.Header.Set("Authorization", "Bearer "+p.authToken)
	}

	resp, err := p.client.Do(req)
	if err != nil {
		return nil, fmt.Errorf("error executing get file request: %w", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("get file failed with status: %d", resp.StatusCode)
	}

	var fileResp PocketbaseFileResponse
	if err := json.NewDecoder(resp.Body).Decode(&fileResp); err != nil {
		return nil, fmt.Errorf("error decoding file response: %w", err)
	}

	// Construir URLs usando CollectionId
	collectionId := fileResp.CollectionId
	if collectionId == "" {
		collectionId = p.collectionName
	}
	fileResp.URL = p.baseURL + "/api/files/" + collectionId + "/" + fileResp.ID + "/" + fileResp.Filename
	fileResp.ThumbnailURL = p.baseURL + "/api/files/" + collectionId + "/" + fileResp.ID + "/" + fileResp.Filename + "?thumb=200x200"

	return &fileResp, nil
}

// DeleteFile elimina un archivo de Pocketbase
func (p *PocketbaseClient) DeleteFile(fileID string) error {
	req, err := http.NewRequest("DELETE", p.baseURL+"/api/collections/"+p.collectionName+"/records/"+fileID, nil)
	if err != nil {
		return fmt.Errorf("error creating delete request: %w", err)
	}

	if p.authToken != "" {
		req.Header.Set("Authorization", "Bearer "+p.authToken)
	}

	resp, err := p.client.Do(req)
	if err != nil {
		return fmt.Errorf("error executing delete request: %w", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusNoContent && resp.StatusCode != http.StatusOK {
		respBody, _ := io.ReadAll(resp.Body)
		return fmt.Errorf("delete failed with status %d: %s", resp.StatusCode, string(respBody))
	}

	return nil
}

// Health verifica la conectividad con Pocketbase
func (p *PocketbaseClient) Health() error {
	req, err := http.NewRequest("GET", p.baseURL+"/api/health", nil)
	if err != nil {
		return fmt.Errorf("error creating health request: %w", err)
	}

	resp, err := p.client.Do(req)
	if err != nil {
		return fmt.Errorf("error executing health request: %w", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return fmt.Errorf("pocketbase health check failed with status: %d", resp.StatusCode)
	}

	return nil
}
