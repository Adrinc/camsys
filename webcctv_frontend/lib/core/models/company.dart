import 'package:flutter/material.dart';
import '../config/app_config.dart';

/// Modo de tema soportado
enum CompanyThemeMode {
  light,
  dark,
  system;

  static CompanyThemeMode fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'dark':
        return CompanyThemeMode.dark;
      case 'system':
        return CompanyThemeMode.system;
      default:
        return CompanyThemeMode.light;
    }
  }

  String toValue() {
    return name;
  }

  ThemeMode toFlutterThemeMode() {
    switch (this) {
      case CompanyThemeMode.dark:
        return ThemeMode.dark;
      case CompanyThemeMode.system:
        return ThemeMode.system;
      case CompanyThemeMode.light:
        return ThemeMode.light;
    }
  }
}

/// Nivel de oscuridad para el tema oscuro
enum ThemeDarkLevel {
  soft, // Gris oscuro estándar (#121212)
  medium, // Actual (#0D1117)
  oled; // Negro puro (#000000)

  static ThemeDarkLevel fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'medium':
        return ThemeDarkLevel.medium;
      case 'oled':
        return ThemeDarkLevel.oled;
      default:
        return ThemeDarkLevel.soft;
    }
  }

  String toValue() {
    return name;
  }
}

/// Modelo para representar una compañía (tenant)
class Company {
  final String id;
  final String name;
  final String? code;
  final String? slug;
  final String? domain;
  final String? logoUrl;
  final String primaryColor; // Color primario para branding
  final String? secondaryColor; // Color secundario para branding
  final String? tertiaryColor; // Color terciario para branding
  final CompanyThemeMode themeMode; // Modo del tema (light/dark/system)
  final ThemeDarkLevel darkLevel; // Nivel de oscuridad (soft/medium/oled)
  final String? fontFamily; // Fuente personalizada
  final String? rfc;
  final String? email;
  final String? phone;
  final String? address;
  final String? timezone;
  final String? currency;
  final bool isActive;
  final String? role; // Rol del usuario en esta compañía
  final List<String>? permissions; // Permisos del usuario en esta compañía
  final String? subscriptionPlan;
  final int? maxUsers;
  final int? maxClients;

  Company({
    required this.id,
    required this.name,
    this.code,
    this.slug,
    this.domain,
    this.logoUrl,
    this.primaryColor = '#1976D2',
    this.secondaryColor,
    this.tertiaryColor,
    this.themeMode = CompanyThemeMode.light,
    this.darkLevel = ThemeDarkLevel.soft,
    this.fontFamily,
    this.rfc,
    this.email,
    this.phone,
    this.address,
    this.timezone,
    this.currency,
    this.isActive = true,
    this.role,
    this.permissions,
    this.subscriptionPlan,
    this.maxUsers,
    this.maxClients,
  });

  factory Company.fromJson(Map<String, dynamic> json) {
    // Extraer settings si existen (para campos adicionales)
    final settings = json['settings'] as Map<String, dynamic>? ?? {};

    return Company(
      id: json['company_id'] ?? json['id'] ?? json['tenant_id'] ?? '',
      name: json['name'] ?? '',
      code: json['code'],
      slug: json['slug'],
      domain: json['domain'],
      logoUrl: AppConfig.getProxiedImageUrl(
        json['logo_url'] ?? json['logoUrl'],
      ),
      primaryColor: json['primary_color'] ?? json['primaryColor'] ?? '#1976D2',
      secondaryColor: settings['secondary_color'] ??
          json['secondary_color'] ??
          json['secondaryColor'],
      tertiaryColor: settings['tertiary_color'] ??
          json['tertiary_color'] ??
          json['tertiaryColor'],
      themeMode: CompanyThemeMode.fromString(
          settings['theme_mode'] ?? json['theme_mode'] ?? json['themeMode']),
      darkLevel: ThemeDarkLevel.fromString(
          settings['dark_level'] ?? json['dark_level'] ?? json['darkLevel']),
      fontFamily:
          settings['font_family'] ?? json['font_family'] ?? json['fontFamily'],
      rfc: json['rfc'],
      email: settings['email'] ?? json['email'],
      phone: settings['phone'] ?? json['phone'],
      address: settings['address'] ?? json['address'],
      timezone: settings['timezone'] ?? json['timezone'],
      currency: settings['currency'] ?? json['currency'],
      isActive: json['is_active'] ?? json['isActive'] ?? true,
      role: json['role'],
      permissions: json['permissions'] != null
          ? List<String>.from(json['permissions'])
          : null,
      subscriptionPlan: json['subscription_plan'] ?? json['subscriptionPlan'],
      maxUsers: json['max_users'] ?? json['maxUsers'],
      maxClients: json['max_clients'] ?? json['maxClients'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'company_id': id,
      'id': id,
      'tenant_id': id,
      'name': name,
      'code': code,
      'slug': slug,
      'domain': domain,
      'logo_url': logoUrl,
      'logoUrl': logoUrl,
      'primary_color': primaryColor,
      'primaryColor': primaryColor,
      'secondary_color': secondaryColor,
      'secondaryColor': secondaryColor,
      'tertiary_color': tertiaryColor,
      'tertiaryColor': tertiaryColor,
      'theme_mode': themeMode.toValue(),
      'themeMode': themeMode.toValue(),
      'dark_level': darkLevel.toValue(),
      'darkLevel': darkLevel.toValue(),
      'font_family': fontFamily,
      'fontFamily': fontFamily,
      'rfc': rfc,
      'email': email,
      'phone': phone,
      'address': address,
      'timezone': timezone,
      'currency': currency,
      'is_active': isActive,
      'isActive': isActive,
      'role': role,
      'permissions': permissions,
      'subscription_plan': subscriptionPlan,
      'max_users': maxUsers,
      'max_clients': maxClients,
      'settings': {
        'secondary_color': secondaryColor,
        'tertiary_color': tertiaryColor,
        'theme_mode': themeMode.toValue(),
        'dark_level': darkLevel.toValue(),
        'font_family': fontFamily,
        'email': email,
        'phone': phone,
        'address': address,
        'timezone': timezone,
        'currency': currency,
      },
    };
  }

  /// Obtiene el Color primario del tenant para branding
  Color get primaryColorValue {
    try {
      // Convertir hex a Color (ej: #1976D2)
      final hex = primaryColor.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (e) {
      return const Color(0xFF1976D2); // Color por defecto
    }
  }
}
