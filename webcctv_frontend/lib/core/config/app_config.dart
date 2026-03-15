/// Configuración de la aplicación
class AppConfig {
  // URL del servidor (sin path de API)
  // Usar 127.0.0.1 en lugar de localhost para evitar problemas de CORS en Flutter Web
  static const String serverUrl = 'http://127.0.0.1:8081';

  // URL base del API (incluye versión)
  static const String baseUrl = '$serverUrl/api/v1';

  // Timeouts
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // Configuración de paginación
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;

  // Endpoints de autenticación
  static const String loginEndpoint = '/auth/login';
  static const String logoutEndpoint = '/auth/logout';
  static const String profileEndpoint =
      '/auth/me'; // Corregido: el backend usa /auth/me
  static const String refreshTokenEndpoint = '/auth/refresh';

  // Endpoints de usuario
  static String userProfileImageEndpoint(String userId) =>
      '/users/$userId/profile-image';
  static String userPasswordEndpoint(String userId) =>
      '/users/$userId/password';

  // Endpoints de menú
  static const String menuEndpoint = '/menu'; // Endpoint correcto del backend
  static const String menuModulesEndpoint =
      '/menu'; // Deprecated: usar menuEndpoint

  // Endpoints de compañías (multi-tenant)
  static const String companiesEndpoint = '/companies';
  static const String switchCompanyEndpoint = '/auth/switch-company';

  // Endpoints de tenants (empresas)
  static const String tenantsEndpoint = '/tenants';

  // Endpoints de storage providers
  static const String storageProvidersEndpoint = '/storage/providers';
  static const String storageConfigurationsEndpoint = '/storage/configurations';

  // Endpoints de modelos de IA
  static const String aiModelsEndpoint = '/ai-models';

  // Configuración de storage
  static const String tokenKey = 'auth_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userKey = 'user_data';

  // Configuración de tema
  static const String themeKey = 'theme_mode';
  static const String defaultTheme = 'light';

  // NOTA: Ya no se usa defaultTenantId
  // El backend determina automáticamente el tenant del usuario por su email

  /// Obtiene la URL de una imagen a través del proxy del backend
  /// Esto evita problemas de CORS al cargar imágenes desde PocketBase
  static String getProxiedImageUrl(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return '';
    }

    // Si la URL ya es del proxy, retornarla tal cual
    if (imageUrl.contains('/storage/proxy')) {
      return imageUrl;
    }

    // Si la URL es de PocketBase, usar el proxy
    if (imageUrl.contains('/api/files/')) {
      final encodedUrl = Uri.encodeComponent(imageUrl);
      return '$baseUrl/storage/proxy?url=$encodedUrl';
    }

    // Si es otra URL (externa), retornarla tal cual
    return imageUrl;
  }
}
