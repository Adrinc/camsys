import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/company.dart';

/// Provider para gestionar el tema de la aplicación
/// Sincroniza la configuración del tenant con el tema local
class ThemeProvider extends ChangeNotifier {
  // Valores actuales del tema
  ThemeMode _themeMode = ThemeMode.light;
  Color _primaryColor = const Color(0xFF1976D2);
  Color _secondaryColor = const Color(0xFF448AFF);
  Color _tertiaryColor = const Color(0xFF757575); // Color terciario por defecto
  String _fontFamily = 'Roboto';
  double _iconSize = 24.0;
  double _iconOpacity = 1.0;
  ThemeDarkLevel _darkLevel =
      ThemeDarkLevel.soft; // Nivel de oscuridad por defecto

  // Colores adicionales personalizables
  Color _accentColor = const Color(0xFF03A9F4); // Cyan por defecto
  Color _successColor = const Color(0xFF10B981); // Verde esmeralda
  Color _warningColor = const Color(0xFFFF9800); // Naranja
  Color _errorColor = const Color(0xFFF44336); // Rojo

  // ID del tenant actual (para sincronización)
  String? _currentTenantId;

  ThemeProvider() {
    _loadThemeFromLocal();
  }

  // Getters
  ThemeMode get themeMode => _themeMode;
  Color get primaryColor => _primaryColor;
  Color get secondaryColor => _secondaryColor;
  Color get tertiaryColor => _tertiaryColor;
  Color get accentColor => _accentColor;
  Color get successColor => _successColor;
  Color get warningColor => _warningColor;
  Color get errorColor => _errorColor;
  String get fontFamily => _fontFamily;
  double get iconSize => _iconSize;
  double get iconOpacity => _iconOpacity;
  ThemeDarkLevel get darkLevel => _darkLevel;
  String? get currentTenantId => _currentTenantId;

  /// Lista de temas preconfigurados disponibles
  List<ThemeOption> get availableThemes => [
        ThemeOption(
          id: 'blue',
          name: 'Azul Corporativo',
          primaryColor: const Color(0xFF1976D2),
          secondaryColor: const Color(0xFF448AFF),
          tertiaryColor: const Color(0xFFBBDEFB),
        ),
        ThemeOption(
          id: 'green',
          name: 'Verde Esmeralda',
          primaryColor: const Color(0xFF4CAF50),
          secondaryColor: const Color(0xFF81C784),
          tertiaryColor: const Color(0xFFC8E6C9),
        ),
        ThemeOption(
          id: 'purple',
          name: 'Púrpura Elegante',
          primaryColor: const Color(0xFF9C27B0),
          secondaryColor: const Color(0xFFBA68C8),
          tertiaryColor: const Color(0xFFE1BEE7),
        ),
        ThemeOption(
          id: 'orange',
          name: 'Naranja Vibrante',
          primaryColor: const Color(0xFFFF9800),
          secondaryColor: const Color(0xFFFFB74D),
          tertiaryColor: const Color(0xFFFFE0B2),
        ),
        ThemeOption(
          id: 'teal',
          name: 'Verde Azulado',
          primaryColor: const Color(0xFF009688),
          secondaryColor: const Color(0xFF4DB6AC),
          tertiaryColor: const Color(0xFFB2DFDB),
        ),
        ThemeOption(
          id: 'red',
          name: 'Rojo Pasión',
          primaryColor: const Color(0xFFF44336),
          secondaryColor: const Color(0xFFE57373),
          tertiaryColor: const Color(0xFFFFCDD2),
        ),
        ThemeOption(
          id: 'indigo',
          name: 'Índigo Profundo',
          primaryColor: const Color(0xFF3F51B5),
          secondaryColor: const Color(0xFF7986CB),
          tertiaryColor: const Color(0xFFC5CAE9),
        ),
        ThemeOption(
          id: 'dark',
          name: 'Oscuro Moderno',
          primaryColor: const Color(0xFF424242),
          secondaryColor: const Color(0xFF757575),
          tertiaryColor: const Color(0xFFBDBDBD),
        ),
      ];

  /// Lista de fuentes disponibles
  List<String> get availableFonts => [
        'Roboto',
        'Open Sans',
        'Lato',
        'Montserrat',
        'Poppins',
        'Inter',
        'Nunito',
        'Raleway',
        'Source Sans Pro',
        'Oswald',
      ];

  /// ID del tema seleccionado actual (basado en color primario)
  String get selectedThemeId {
    return availableThemes
        .firstWhere(
          (theme) => theme.primaryColor.toARGB32() == _primaryColor.toARGB32(),
          orElse: () => availableThemes.first,
        )
        .id;
  }

  /// Carga el tema desde el almacenamiento local
  Future<void> _loadThemeFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Cargar modo del tema
      final themeModeString = prefs.getString('theme_mode') ?? 'light';
      _themeMode = _parseTempMode(themeModeString);

      // Cargar color primario
      final primaryColorValue = prefs.getInt('primary_color');
      if (primaryColorValue != null) {
        _primaryColor = Color(primaryColorValue);
      }

      // Cargar color secundario
      final secondaryColorValue = prefs.getInt('secondary_color');
      if (secondaryColorValue != null) {
        _secondaryColor = Color(secondaryColorValue);
      }

      // Cargar color terciario
      final tertiaryColorValue = prefs.getInt('tertiary_color');
      if (tertiaryColorValue != null) {
        _tertiaryColor = Color(tertiaryColorValue);
      }

      // Cargar fuente
      final savedFontFamily = prefs.getString('font_family');
      if (savedFontFamily != null) {
        _fontFamily = savedFontFamily;
      }

      // Cargar configuración de iconos
      _iconSize = prefs.getDouble('icon_size') ?? 24.0;
      _iconOpacity = prefs.getDouble('icon_opacity') ?? 1.0;

      // Cargar tenant ID
      _currentTenantId = prefs.getString('current_tenant_id');

      // Cargar nivel de oscuridad
      final darkLevelString = prefs.getString('dark_level');
      _darkLevel = ThemeDarkLevel.fromString(darkLevelString);

      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('🎨 [THEME] Error al cargar tema local: $e');
      }
    }
  }

  /// Sincroniza el tema con la configuración del tenant/company
  Future<void> syncWithCompany(Company company) async {
    if (kDebugMode) {
      debugPrint('🎨 [THEME] Sincronizando tema con empresa: ${company.name}');
    }

    // Guardar el tenant ID actual
    _currentTenantId = company.id;

    // Aplicar color primario del tenant
    _primaryColor = company.primaryColorValue;

    // Aplicar color secundario si existe
    if (company.secondaryColor != null) {
      try {
        final hex = company.secondaryColor!.replaceAll('#', '');
        _secondaryColor = Color(int.parse('FF$hex', radix: 16));
      } catch (e) {
        // Mantener el secundario actual
      }
    }

    // Aplicar color terciario si existe
    if (company.tertiaryColor != null) {
      try {
        final hex = company.tertiaryColor!.replaceAll('#', '');
        _tertiaryColor = Color(int.parse('FF$hex', radix: 16));
      } catch (e) {
        // Mantener el terciario actual
      }
    }

    // Aplicar modo del tema
    _themeMode = company.themeMode.toFlutterThemeMode();

    // Aplicar fuente si existe
    if (company.fontFamily != null && company.fontFamily!.isNotEmpty) {
      _fontFamily = company.fontFamily!;
      _fontFamily = company.fontFamily!;
    }

    // Aplicar nivel de oscuridad
    _darkLevel = company.darkLevel;

    // Guardar en local para persistencia
    await _saveThemeToLocal();

    notifyListeners();

    if (kDebugMode) {
      debugPrint(
          '🎨 [THEME] Tema sincronizado: primaryColor=${_primaryColor.toARGB32().toRadixString(16)}, mode=$_themeMode');
    }
  }

  /// Guarda el tema actual en el almacenamiento local
  Future<void> _saveThemeToLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('theme_mode', _themeModeToString(_themeMode));
      await prefs.setInt('primary_color', _primaryColor.toARGB32());
      await prefs.setInt('secondary_color', _secondaryColor.toARGB32());
      await prefs.setInt('tertiary_color', _tertiaryColor.toARGB32());
      await prefs.setString('font_family', _fontFamily);
      await prefs.setDouble('icon_size', _iconSize);
      await prefs.setDouble('icon_opacity', _iconOpacity);

      if (_currentTenantId != null) {
        await prefs.setString('current_tenant_id', _currentTenantId!);
      }

      await prefs.setString('dark_level', _darkLevel.toValue());
    } catch (e) {
      if (kDebugMode) {
        debugPrint('🎨 [THEME] Error al guardar tema local: $e');
      }
    }
  }

  /// Establece el modo del tema
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Establece el nivel de oscuridad
  Future<void> setDarkLevel(ThemeDarkLevel level) async {
    _darkLevel = level;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Establece el color primario
  Future<void> setPrimaryColor(Color color) async {
    _primaryColor = color;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Establece el color secundario
  Future<void> setSecondaryColor(Color color) async {
    _secondaryColor = color;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Establece el color terciario
  Future<void> setTertiaryColor(Color color) async {
    _tertiaryColor = color;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Establece la fuente
  Future<void> setFontFamily(String fontFamily) async {
    _fontFamily = fontFamily;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Establece ambos colores del tema
  Future<void> setThemeColors({
    required Color primaryColor,
    Color? secondaryColor,
    Color? tertiaryColor,
    Color? accentColor,
    Color? successColor,
    Color? warningColor,
    Color? errorColor,
  }) async {
    _primaryColor = primaryColor;
    if (secondaryColor != null) {
      _secondaryColor = secondaryColor;
    }
    if (tertiaryColor != null) {
      _tertiaryColor = tertiaryColor;
    }
    if (accentColor != null) {
      _accentColor = accentColor;
    }
    if (successColor != null) {
      _successColor = successColor;
    }
    if (warningColor != null) {
      _warningColor = warningColor;
    }
    if (errorColor != null) {
      _errorColor = errorColor;
    }
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Establece el color de acento
  Future<void> setAccentColor(Color color) async {
    _accentColor = color;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Establece el color de éxito
  Future<void> setSuccessColor(Color color) async {
    _successColor = color;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Establece el color de advertencia
  Future<void> setWarningColor(Color color) async {
    _warningColor = color;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Establece el color de error personalizado
  Future<void> setErrorColor(Color color) async {
    _errorColor = color;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Aplica un tema preconfigurado
  Future<void> applyPresetTheme(String themeId) async {
    final theme = availableThemes.firstWhere(
      (t) => t.id == themeId,
      orElse: () => availableThemes.first,
    );

    _primaryColor = theme.primaryColor;
    _secondaryColor = theme.secondaryColor;
    _tertiaryColor = theme.tertiaryColor;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Establece el tamaño de iconos
  Future<void> setIconSize(double size) async {
    _iconSize = size;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Establece la opacidad de iconos
  Future<void> setIconOpacity(double opacity) async {
    _iconOpacity = opacity;
    await _saveThemeToLocal();
    notifyListeners();
  }

  /// Limpia la configuración del tema (logout)
  Future<void> clearTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('theme_mode');
      await prefs.remove('primary_color');
      await prefs.remove('secondary_color');
      await prefs.remove('secondary_color');
      await prefs.remove('tertiary_color');
      await prefs.remove('dark_level');
      await prefs.remove('font_family');
      await prefs.remove('current_tenant_id');

      // Restaurar valores por defecto
      _themeMode = ThemeMode.light;
      _primaryColor = const Color(0xFF1976D2);
      _secondaryColor = const Color(0xFF448AFF);
      _tertiaryColor = const Color(0xFF757575);
      _darkLevel = ThemeDarkLevel.soft;
      _fontFamily = 'Roboto';
      _currentTenantId = null;

      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('🎨 [THEME] Error al limpiar tema: $e');
      }
    }
  }

  /// Convierte string a ThemeMode
  ThemeMode _parseTempMode(String mode) {
    switch (mode.toLowerCase()) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  /// Convierte ThemeMode a string
  String _themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
      case ThemeMode.light:
        return 'light';
    }
  }

  /// Obtiene el valor del modo de tema para enviar al backend
  String get themeModeValue => _themeModeToString(_themeMode);

  /// Convierte color a hex string
  String colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  }
}

/// Opción de tema preconfigurada
class ThemeOption {
  final String id;
  final String name;
  final Color primaryColor;
  final Color secondaryColor;
  final Color tertiaryColor;

  ThemeOption({
    required this.id,
    required this.name,
    required this.primaryColor,
    Color? secondaryColor,
    Color? tertiaryColor,
  })  : secondaryColor = secondaryColor ?? primaryColor.withValues(alpha: 0.7),
        tertiaryColor = tertiaryColor ?? primaryColor.withValues(alpha: 0.4);
}
