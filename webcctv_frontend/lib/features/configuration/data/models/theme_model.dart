import 'package:flutter/material.dart';

/// Modelo de tema del sistema
class ThemeModel {
  final String id;
  final String name;
  final Color primaryColor;
  final Color? secondaryColor;
  final Color? accentColor;
  final double iconSize;
  final double iconOpacity;
  final bool isDark;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime? updatedAt;

  ThemeModel({
    required this.id,
    required this.name,
    required this.primaryColor,
    this.secondaryColor,
    this.accentColor,
    this.iconSize = 24.0,
    this.iconOpacity = 1.0,
    this.isDark = false,
    this.isDefault = false,
    required this.createdAt,
    this.updatedAt,
  });

  /// Crea un ThemeModel desde JSON
  factory ThemeModel.fromJson(Map<String, dynamic> json) {
    return ThemeModel(
      id: json['id'] as String,
      name: json['name'] as String,
      primaryColor: Color(json['primary_color'] as int),
      secondaryColor: json['secondary_color'] != null
          ? Color(json['secondary_color'] as int)
          : null,
      accentColor: json['accent_color'] != null
          ? Color(json['accent_color'] as int)
          : null,
      iconSize: (json['icon_size'] as num?)?.toDouble() ?? 24.0,
      iconOpacity: (json['icon_opacity'] as num?)?.toDouble() ?? 1.0,
      isDark: json['is_dark'] as bool? ?? false,
      isDefault: json['is_default'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  /// Convierte un ThemeModel a JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'primary_color': primaryColor.toARGB32(),
      'secondary_color': secondaryColor?.toARGB32(),
      'accent_color': accentColor?.toARGB32(),
      'icon_size': iconSize,
      'icon_opacity': iconOpacity,
      'is_dark': isDark,
      'is_default': isDefault,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  /// Crea una copia del tema con valores modificados
  ThemeModel copyWith({
    String? id,
    String? name,
    Color? primaryColor,
    Color? secondaryColor,
    Color? accentColor,
    double? iconSize,
    double? iconOpacity,
    bool? isDark,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ThemeModel(
      id: id ?? this.id,
      name: name ?? this.name,
      primaryColor: primaryColor ?? this.primaryColor,
      secondaryColor: secondaryColor ?? this.secondaryColor,
      accentColor: accentColor ?? this.accentColor,
      iconSize: iconSize ?? this.iconSize,
      iconOpacity: iconOpacity ?? this.iconOpacity,
      isDark: isDark ?? this.isDark,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Request para crear un tema
class CreateThemeRequest {
  final String name;
  final Color primaryColor;
  final Color? secondaryColor;
  final Color? accentColor;
  final double iconSize;
  final double iconOpacity;
  final bool isDark;
  final bool isDefault;

  CreateThemeRequest({
    required this.name,
    required this.primaryColor,
    this.secondaryColor,
    this.accentColor,
    this.iconSize = 24.0,
    this.iconOpacity = 1.0,
    this.isDark = false,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'primary_color': primaryColor.toARGB32(),
      'secondary_color': secondaryColor?.toARGB32(),
      'accent_color': accentColor?.toARGB32(),
      'icon_size': iconSize,
      'icon_opacity': iconOpacity,
      'is_dark': isDark,
      'is_default': isDefault,
    };
  }
}

/// Request para actualizar un tema
class UpdateThemeRequest {
  final String? name;
  final Color? primaryColor;
  final Color? secondaryColor;
  final Color? accentColor;
  final double? iconSize;
  final double? iconOpacity;
  final bool? isDark;
  final bool? isDefault;

  UpdateThemeRequest({
    this.name,
    this.primaryColor,
    this.secondaryColor,
    this.accentColor,
    this.iconSize,
    this.iconOpacity,
    this.isDark,
    this.isDefault,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (name != null) json['name'] = name;
    if (primaryColor != null) json['primary_color'] = primaryColor!.toARGB32();
    if (secondaryColor != null) json['secondary_color'] = secondaryColor!.toARGB32();
    if (accentColor != null) json['accent_color'] = accentColor!.toARGB32();
    if (iconSize != null) json['icon_size'] = iconSize;
    if (iconOpacity != null) json['icon_opacity'] = iconOpacity;
    if (isDark != null) json['is_dark'] = isDark;
    if (isDefault != null) json['is_default'] = isDefault;
    return json;
  }
}
