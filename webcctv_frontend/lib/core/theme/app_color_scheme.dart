import 'package:flutter/material.dart';

/// Extensión de ColorScheme para colores personalizados del sistema
/// Esta extensión centraliza todos los colores de la aplicación
/// y permite que respondan automáticamente al tema seleccionado.
extension AppColorSchemeExtension on ColorScheme {
  // ============================================================
  // COLORES DE SUPERFICIE
  // ============================================================

  /// Color de fondo principal (scaffold)
  Color get backgroundPrimary => brightness == Brightness.dark
      ? const Color(0xFF0D1117)
      : const Color(0xFFF6F8FA);

  /// Color de superficie elevada (cards, containers)
  Color get surfaceElevated =>
      brightness == Brightness.dark ? const Color(0xFF1E1E1E) : Colors.white;

  /// Color de superficie contenedor (paneles, secciones)
  Color get surfaceContainer => brightness == Brightness.dark
      ? const Color(0xFF161B22)
      : Colors.grey.shade50;

  /// Color de superficie con tinte del color primario
  Color get surfaceTinted => brightness == Brightness.dark
      ? primary.withValues(alpha: 0.15)
      : primary.withValues(alpha: 0.05);

  // ============================================================
  // COLORES DE ESTADO
  // ============================================================

  /// Color de éxito (verde)
  Color get success => const Color(0xFF10B981);

  /// Color de éxito con opacidad (para fondos)
  Color get successContainer => brightness == Brightness.dark
      ? const Color(0xFF10B981).withValues(alpha: 0.15)
      : const Color(0xFF10B981).withValues(alpha: 0.1);

  /// Color sobre éxito (texto/iconos sobre success)
  Color get onSuccess => Colors.white;

  /// Color de advertencia (naranja/ámbar)
  Color get warning => const Color(0xFFFF9800);

  /// Color de advertencia con opacidad (para fondos)
  Color get warningContainer => brightness == Brightness.dark
      ? const Color(0xFFFF9800).withValues(alpha: 0.15)
      : const Color(0xFFFF9800).withValues(alpha: 0.1);

  /// Color sobre advertencia
  Color get onWarning => Colors.white;

  /// Color de información (azul claro)
  Color get info => const Color(0xFF2196F3);

  /// Color de información con opacidad (para fondos)
  Color get infoContainer => brightness == Brightness.dark
      ? const Color(0xFF2196F3).withValues(alpha: 0.15)
      : const Color(0xFF2196F3).withValues(alpha: 0.1);

  /// Color sobre información
  Color get onInfo => Colors.white;

  // ============================================================
  // COLORES DE TEXTO
  // ============================================================

  /// Color de texto primario
  Color get textPrimary => brightness == Brightness.dark
      ? const Color(0xFFE0E0E0)
      : const Color(0xFF212121);

  /// Color de texto secundario
  Color get textSecondary => brightness == Brightness.dark
      ? const Color(0xFF9E9E9E)
      : const Color(0xFF757575);

  /// Color de texto deshabilitado
  Color get textDisabled => brightness == Brightness.dark
      ? const Color(0xFF616161)
      : const Color(0xFFBDBDBD);

  /// Color de texto sobre fondo primario
  Color get textOnPrimary => Colors.white;

  // ============================================================
  // COLORES DE BORDE
  // ============================================================

  /// Color de borde por defecto
  Color get borderDefault => brightness == Brightness.dark
      ? Colors.grey.shade700
      : Colors.grey.shade300;

  /// Color de borde sutil
  Color get borderSubtle => brightness == Brightness.dark
      ? Colors.white.withValues(alpha: 0.1)
      : Colors.grey.withValues(alpha: 0.2);

  /// Color de borde enfocado (usa el color primario)
  Color get borderFocused => primary;

  // ============================================================
  // GRADIENTES PREDEFINIDOS
  // ============================================================

  /// Gradiente primario (basado en el color primario del tema)
  LinearGradient get primaryGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          primary,
          HSLColor.fromColor(primary)
              .withLightness(
                  (HSLColor.fromColor(primary).lightness - 0.1).clamp(0.0, 1.0))
              .toColor(),
        ],
      );

  /// Gradiente de fondo para modo oscuro
  LinearGradient get darkBackgroundGradient => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0D1117), Color(0xFF161B22)],
      );

  /// Gradiente de fondo basado en el modo actual
  LinearGradient get backgroundGradient =>
      brightness == Brightness.dark ? darkBackgroundGradient : primaryGradient;

  // ============================================================
  // COLORES DE SOMBRA
  // ============================================================

  /// Color de sombra
  Color get shadowColor => brightness == Brightness.dark
      ? Colors.black.withValues(alpha: 0.3)
      : Colors.black.withValues(alpha: 0.1);

  /// Color de sombra para elementos elevados
  Color get elevatedShadow => brightness == Brightness.dark
      ? Colors.black.withValues(alpha: 0.4)
      : Colors.black.withValues(alpha: 0.15);
}

/// Clase de utilidad para colores que no dependen del tema
/// Estos son colores que siempre son iguales independientemente del modo
class AppStaticColors {
  AppStaticColors._();

  // Colores de estado que no cambian
  static const Color success = Color(0xFF10B981);
  static const Color successDark = Color(0xFF059669);
  static const Color warning = Color(0xFFFF9800);
  static const Color warningDark = Color(0xFFF57C00);
  static const Color error = Color(0xFFF44336);
  static const Color errorDark = Color(0xFFD32F2F);
  static const Color info = Color(0xFF2196F3);
  static const Color infoDark = Color(0xFF1976D2);

  // Colores neutros
  static const Color white = Colors.white;
  static const Color black = Colors.black;
  static const Color transparent = Colors.transparent;
}
