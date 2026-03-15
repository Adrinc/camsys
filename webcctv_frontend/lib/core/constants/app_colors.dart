import 'package:flutter/material.dart';

/// @deprecated Usar Theme.of(context).colorScheme con la extensión AppColorSchemeExtension
/// en su lugar. Esta clase contiene colores estáticos que no responden al tema.
///
/// Para migrar:
/// - `AppColors.primary` → `Theme.of(context).primaryColor`
/// - `AppColors.error` → `Theme.of(context).colorScheme.error`
/// - Colores de superficie → `Theme.of(context).colorScheme.backgroundPrimary`, etc.
///
/// Importar: `import 'package:webcctv_frontend/core/theme/app_color_scheme.dart';`
@Deprecated(
    'Usar Theme.of(context).colorScheme con AppColorSchemeExtension. Ver app_color_scheme.dart')
class AppColors {
  // Colores primarios
  static const Color primary = Color(0xFF1976D2);
  static const Color primaryDark = Color(0xFF1565C0);
  static const Color primaryLight = Color(0xFF42A5F5);

  // Colores de texto
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);

  // Colores de estado
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color error = Color(0xFFF44336);
  static const Color info = Color(0xFF2196F3);
}
