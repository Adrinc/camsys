import '../../../../core/config/app_config.dart';

/// Modelo de datos para un Tenant (Empresa)
class TenantModel {
  final String id;
  final String code;
  final String name;
  final String? legalName;
  final String? taxId;
  final String? taxRegime;
  final String email;
  final String? phone;
  final String? website;
  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? country;
  final String? logoUrl;
  final String primaryColor;
  final String? secondaryColor;
  final String? tertiaryColor;
  final String themeMode; // 'light', 'dark', 'system'
  final String? darkLevel; // 'soft', 'medium', 'oled'
  final String? fontFamily;
  final String timezone;
  final String locale;
  final String currency;
  final int maxUsers;
  final int maxClients;
  final int maxAssets;
  final String planType;
  final bool isActive;
  final bool isVerified;
  final String createdAt;
  final String updatedAt;

  TenantModel({
    required this.id,
    required this.code,
    required this.name,
    this.legalName,
    this.taxId,
    this.taxRegime,
    required this.email,
    this.phone,
    this.website,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.postalCode,
    this.country,
    this.logoUrl,
    required this.primaryColor,
    this.secondaryColor,
    this.tertiaryColor,
    this.themeMode = 'light',
    this.darkLevel,
    this.fontFamily,
    required this.timezone,
    required this.locale,
    required this.currency,
    required this.maxUsers,
    required this.maxClients,
    required this.maxAssets,
    required this.planType,
    required this.isActive,
    required this.isVerified,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TenantModel.fromJson(Map<String, dynamic> json) {
    // Extraer settings si existen
    final settings = json['settings'] as Map<String, dynamic>? ?? {};

    // ID del tenant
    final idString = json['id'] as String? ?? '';

    // El 'code' en frontend corresponde al 'slug' en backend
    final code = json['slug'] as String? ??
        json['code'] as String? ??
        (idString.isNotEmpty
            ? idString.substring(0, idString.length > 8 ? 8 : idString.length)
            : 'default');

    // Email puede estar en settings o en raíz (legacy) o default
    final email = settings['email'] as String? ??
        json['email'] as String? ??
        'noreply@tenant.com';

    // Name puede ser null, usar un valor por defecto
    final name = json['name'] as String? ?? 'Tenant';

    return TenantModel(
      id: idString.isNotEmpty
          ? idString
          : '00000000-0000-0000-0000-000000000000',
      code: code,
      name: name,
      legalName:
          settings['legal_name'] as String? ?? json['legal_name'] as String?,
      taxId: settings['tax_id'] as String? ?? json['tax_id'] as String?,
      taxRegime:
          settings['tax_regime'] as String? ?? json['tax_regime'] as String?,
      email: email,
      phone: settings['phone'] as String? ?? json['phone'] as String?,
      website: settings['website'] as String? ?? json['website'] as String?,
      addressLine1: settings['address_line1'] as String? ??
          json['address_line1'] as String?,
      addressLine2: settings['address_line2'] as String? ??
          json['address_line2'] as String?,
      city: settings['city'] as String? ?? json['city'] as String?,
      state: settings['state'] as String? ?? json['state'] as String?,
      postalCode:
          settings['postal_code'] as String? ?? json['postal_code'] as String?,
      country: settings['country'] as String? ?? json['country'] as String?,
      logoUrl: AppConfig.getProxiedImageUrl(json['logo_url'] as String?),
      primaryColor: json['primary_color'] as String? ?? '#1976D2',
      secondaryColor: json['secondary_color'] as String? ??
          settings['secondary_color'] as String?,
      tertiaryColor: json['tertiary_color'] as String? ??
          settings['tertiary_color'] as String?,
      themeMode: settings['theme_mode'] as String? ??
          json['theme_mode'] as String? ??
          'light',
      darkLevel:
          settings['dark_level'] as String? ?? json['dark_level'] as String?,
      fontFamily:
          settings['font_family'] as String? ?? json['font_family'] as String?,
      timezone: settings['timezone'] as String? ??
          json['timezone'] as String? ??
          'America/Mexico_City',
      locale:
          settings['locale'] as String? ?? json['locale'] as String? ?? 'es-MX',
      currency: settings['currency'] as String? ??
          json['currency'] as String? ??
          'MXN',
      maxUsers: json['max_users'] as int? ?? 50,
      maxClients: json['max_clients'] as int? ?? 100,
      maxAssets:
          settings['max_assets'] as int? ?? json['max_assets'] as int? ?? 1000,
      planType: json['subscription_plan'] as String? ??
          json['plan_type'] as String? ??
          'standard',
      isActive: json['is_active'] as bool? ?? true,
      isVerified: settings['is_verified'] as bool? ??
          json['is_verified'] as bool? ??
          false,
      createdAt:
          json['created_at'] as String? ?? DateTime.now().toIso8601String(),
      updatedAt:
          json['updated_at'] as String? ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'slug': code,
      'name': name,
      'email': email,
      'logo_url': logoUrl,
      'primary_color': primaryColor,
      'secondary_color': secondaryColor,
      'tertiary_color': tertiaryColor,
      'subscription_plan': planType,
      'max_users': maxUsers,
      'max_clients': maxClients,
      'is_active': isActive,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'settings': {
        'legal_name': legalName,
        'tax_id': taxId,
        'tax_regime': taxRegime,
        'email': email,
        'phone': phone,
        'website': website,
        'address_line1': addressLine1,
        'address_line2': addressLine2,
        'city': city,
        'state': state,
        'postal_code': postalCode,
        'country': country,
        'secondary_color': secondaryColor,
        'theme_mode': themeMode,
        'dark_level': darkLevel,
        'font_family': fontFamily,
        'timezone': timezone,
        'locale': locale,
        'currency': currency,
        'max_assets': maxAssets,
        'plan_type': planType,
        'is_verified': isVerified,
      }
    };
  }
}

/// Request para crear un tenant
class CreateTenantRequest {
  final String code;
  final String name;
  final String? legalName;
  final String? taxId;
  final String? taxRegime;
  final String email;
  final String? phone;
  final String? website;
  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? country;
  final String? logoUrl;
  final String? primaryColor;
  final String? secondaryColor;
  final String? tertiaryColor;
  final String? darkLevel;
  final String? timezone;
  final String? locale;
  final String? currency;
  final int? maxUsers;
  final int? maxClients;
  final int? maxAssets;
  final String? planType;
  final bool? isActive;

  CreateTenantRequest({
    required this.code,
    required this.name,
    this.legalName,
    this.taxId,
    this.taxRegime,
    required this.email,
    this.phone,
    this.website,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.postalCode,
    this.country,
    this.logoUrl,
    this.primaryColor,
    this.secondaryColor,
    this.tertiaryColor,
    this.darkLevel,
    this.timezone,
    this.locale,
    this.currency,
    this.maxUsers,
    this.maxClients,
    this.maxAssets,
    this.planType,
    this.isActive,
  });

  Map<String, dynamic> toJson() {
    // Agrupar campos extendidos en settings
    final settings = <String, dynamic>{
      'email': email,
    };

    if (legalName != null) settings['legal_name'] = legalName;
    if (taxId != null) settings['tax_id'] = taxId;
    if (taxRegime != null) settings['tax_regime'] = taxRegime;
    if (phone != null) settings['phone'] = phone;
    if (website != null) settings['website'] = website;
    if (addressLine1 != null) settings['address_line1'] = addressLine1;
    if (addressLine2 != null) settings['address_line2'] = addressLine2;
    if (city != null) settings['city'] = city;
    if (state != null) settings['state'] = state;
    if (postalCode != null) settings['postal_code'] = postalCode;
    if (country != null) settings['country'] = country;
    if (darkLevel != null) settings['dark_level'] = darkLevel;
    if (timezone != null) settings['timezone'] = timezone;
    if (locale != null) settings['locale'] = locale;
    if (currency != null) settings['currency'] = currency;
    if (maxAssets != null) settings['max_assets'] = maxAssets;

    final json = <String, dynamic>{
      'slug': code, // Backend espera 'slug'
      'name': name,
      'settings': settings,
    };

    if (logoUrl != null) json['logo_url'] = logoUrl;
    if (primaryColor != null) json['primary_color'] = primaryColor;
    if (secondaryColor != null) json['secondary_color'] = secondaryColor;
    if (tertiaryColor != null) json['tertiary_color'] = tertiaryColor;
    if (maxUsers != null) json['max_users'] = maxUsers;
    if (maxClients != null) json['max_clients'] = maxClients;
    if (planType != null) json['subscription_plan'] = planType;

    // Nota: El backend Go no parece leer 'is_active' en CreateTenant,
    // pero si lo soportara estaría aquí o en settings.
    return json;
  }
}

/// Request para actualizar un tenant
class UpdateTenantRequest {
  final String? code;
  final String? name;
  final String? legalName;
  final String? taxId;
  final String? taxRegime;
  final String? email;
  final String? phone;
  final String? website;
  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? country;
  final String? logoUrl;
  final String? primaryColor;
  final String? secondaryColor;
  final String? tertiaryColor;
  final String? themeMode; // 'light', 'dark', 'system'
  final String? darkLevel; // 'soft', 'medium', 'oled'
  final String? fontFamily;
  final String? timezone;
  final String? locale;
  final String? currency;
  final int? maxUsers;
  final int? maxClients;
  final int? maxAssets;
  final String? planType;
  final bool? isActive;
  final bool? isVerified;

  UpdateTenantRequest({
    this.code,
    this.name,
    this.legalName,
    this.taxId,
    this.taxRegime,
    this.email,
    this.phone,
    this.website,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.postalCode,
    this.country,
    this.logoUrl,
    this.primaryColor,
    this.secondaryColor,
    this.tertiaryColor,
    this.themeMode,
    this.darkLevel,
    this.fontFamily,
    this.timezone,
    this.locale,
    this.currency,
    this.maxUsers,
    this.maxClients,
    this.maxAssets,
    this.planType,
    this.isActive,
    this.isVerified,
  });

  Map<String, dynamic> toJson() {
    final settings = <String, dynamic>{};

    if (legalName != null) settings['legal_name'] = legalName;
    if (taxId != null) settings['tax_id'] = taxId;
    if (taxRegime != null) settings['tax_regime'] = taxRegime;
    if (email != null) settings['email'] = email;
    if (phone != null) settings['phone'] = phone;
    if (website != null) settings['website'] = website;
    if (addressLine1 != null) settings['address_line1'] = addressLine1;
    if (addressLine2 != null) settings['address_line2'] = addressLine2;
    if (city != null) settings['city'] = city;
    if (state != null) settings['state'] = state;
    if (postalCode != null) settings['postal_code'] = postalCode;
    if (country != null) settings['country'] = country;
    if (themeMode != null) settings['theme_mode'] = themeMode;
    if (darkLevel != null) settings['dark_level'] = darkLevel;
    if (fontFamily != null) settings['font_family'] = fontFamily;
    if (timezone != null) settings['timezone'] = timezone;
    if (locale != null) settings['locale'] = locale;
    if (currency != null) settings['currency'] = currency;
    if (maxAssets != null) settings['max_assets'] = maxAssets;
    if (isVerified != null) settings['is_verified'] = isVerified;

    final json = <String, dynamic>{
      'settings': settings,
    };

    // En updates, 'code' también mapped to 'slug' si se permite cambiar
    if (code != null) json['slug'] = code;
    if (name != null) json['name'] = name;
    if (logoUrl != null) json['logo_url'] = logoUrl;
    if (primaryColor != null) json['primary_color'] = primaryColor;
    if (secondaryColor != null) json['secondary_color'] = secondaryColor;
    if (tertiaryColor != null) json['tertiary_color'] = tertiaryColor;
    if (maxUsers != null) json['max_users'] = maxUsers;
    if (maxClients != null) json['max_clients'] = maxClients;
    if (planType != null) json['subscription_plan'] = planType;
    if (isActive != null) json['is_active'] = isActive;

    return json;
  }
}
