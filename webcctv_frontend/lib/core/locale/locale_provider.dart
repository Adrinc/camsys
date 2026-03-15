import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleProvider extends ChangeNotifier {
  Locale _locale = const Locale('es');

  LocaleProvider() {
    _loadLocale();
  }

  Locale get locale => _locale;

  Future<void> _loadLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final localeCode = prefs.getString('locale') ?? 'es';
      _locale = Locale(localeCode);
      notifyListeners();
    } catch (e) {
      // Usar valor por defecto
    }
  }

  Future<void> setLocale(Locale locale) async {
    _locale = locale;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('locale', locale.languageCode);
      notifyListeners();
    } catch (e) {
      // Error al guardar
    }
  }

  Future<void> loadLanguageFromProfile(String? language) async {
    if (language != null && (language == 'es' || language == 'en')) {
      await setLocale(Locale(language));
    }
  }
}
