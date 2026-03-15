import 'package:flutter/material.dart';
import '../models/company.dart';

// Constantes de colores por defecto (usadas solo como fallback)
const Color _defaultPrimary = Color(0xFF1976D2);
const Color _defaultSecondary = Color(0xFF448AFF);
const Color _defaultError = Color(0xFFF44336);
const Color _defaultTextPrimary = Color(0xFF212121);
const Color _defaultTextSecondary = Color(0xFF757575);

/// Tema de la aplicación
/// Usa los colores del ThemeProvider para responder al tema seleccionado
class AppTheme {
  /// Genera un tema claro con colores personalizados
  static ThemeData lightTheme({
    Color? primaryColor,
    Color? secondaryColor,
    Color? accentColor,
    Color? errorColor,
    double iconSize = 24.0,
    double iconOpacity = 1.0,
    String fontFamily = 'Roboto',
  }) {
    final primary = primaryColor ?? _defaultPrimary;
    final secondary = secondaryColor ?? _defaultSecondary;
    final error = errorColor ?? _defaultError;

    return ThemeData(
      useMaterial3: true,
      primaryColor: primary,
      colorScheme: ColorScheme.light(
        primary: primary,
        secondary: secondary,
        tertiary: accentColor ?? secondary,
        error: error,
        surface: Colors.white,
        surfaceContainerHighest: Colors.grey.shade50,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: _defaultTextPrimary,
        outline: Colors.grey.shade300,
      ),
      scaffoldBackgroundColor: Colors.grey.shade50,
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(
          size: iconSize,
          opacity: iconOpacity,
          color: Colors.white,
        ),
      ),
      iconTheme: IconThemeData(
        size: iconSize,
        opacity: iconOpacity,
        color: primary,
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        color: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _defaultTextSecondary),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _defaultTextSecondary),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: error, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.grey.shade100,
        selectedColor: primary.withValues(alpha: 0.2),
        labelStyle: const TextStyle(color: _defaultTextPrimary),
        secondaryLabelStyle: TextStyle(color: primary),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.grey.shade200,
        thickness: 1,
      ),
      fontFamily: fontFamily,
    );
  }

  /// Genera un tema oscuro
  static ThemeData darkTheme({
    Color? primaryColor,
    Color? secondaryColor,
    Color? accentColor,
    Color? errorColor,
    double iconSize = 24.0,
    double iconOpacity = 1.0,
    String fontFamily = 'Roboto',
    ThemeDarkLevel darkLevel = ThemeDarkLevel.soft,
  }) {
    final primary = primaryColor ?? _defaultSecondary;
    final secondary = secondaryColor ?? _defaultSecondary;
    final error = errorColor ?? _defaultError;

    // Colores según nivel de oscuridad
    late Color scaffoldBg;
    late Color surfaceColor;
    late Color surfaceElevated;

    switch (darkLevel) {
      case ThemeDarkLevel.soft: // Gris (Material Standard - Lightened++)
        scaffoldBg = const Color(0xFF252525); // Was 1F1F1F
        surfaceColor = const Color(0xFF333333); // Was 2C2C2C
        surfaceElevated = const Color(0xFF404040); // Was 383838
        break;
      case ThemeDarkLevel.oled: // Negro (True Black)
        scaffoldBg = const Color(0xFF000000);
        surfaceColor = const Color(0xFF121212);
        surfaceElevated = const Color(0xFF1E1E1E);
        break;
      case ThemeDarkLevel.medium: // Azul (Dark Slate - Lightened++)
        scaffoldBg = const Color(0xFF1B263B); // Was 162032
        surfaceColor = const Color(0xFF273652); // Was 23304A
        surfaceElevated = const Color(0xFF394B6E); // Was 334466
        break;
    }

    const onSurface = Color(0xFFE0E0E0);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primary,
      colorScheme: ColorScheme.dark(
        primary: primary,
        secondary: secondary,
        tertiary: accentColor ?? secondary,
        error: error,
        surface: surfaceColor,
        surfaceContainerHighest: surfaceElevated,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: onSurface,
        outline: Colors.grey.shade700,
      ),
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceColor,
        foregroundColor: primary,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(
          size: iconSize,
          opacity: iconOpacity,
          color: primary,
        ),
      ),
      iconTheme: IconThemeData(
        size: iconSize,
        opacity: iconOpacity,
        color: primary,
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        color: surfaceColor,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.grey),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.grey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: error, width: 2),
        ),
        filled: true,
        fillColor: surfaceColor,
        labelStyle: const TextStyle(color: onSurface),
        hintStyle: TextStyle(color: onSurface.withValues(alpha: 0.6)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceElevated,
        selectedColor: primary.withValues(alpha: 0.3),
        labelStyle: const TextStyle(color: onSurface),
        secondaryLabelStyle: TextStyle(color: primary),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.grey.shade800,
        thickness: 1,
      ),
      fontFamily: fontFamily,
    );
  }
}
