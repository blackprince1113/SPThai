import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeService extends ChangeNotifier {
  static final ThemeService _instance = ThemeService._internal();
  factory ThemeService() => _instance;
  static ThemeService get instance => _instance;

  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;
  static const String _themeKey = 'is_dark_mode';
  static const String _colorKey = 'primary_color_value';
  static const String _scaleKey = 'ui_scale_value';

  Color _primaryColor = const Color(0xFFFF9800);
  Color get primaryColor => _primaryColor;

  double _uiScale = 1.0;
  double get uiScale => _uiScale;

  ThemeService._internal() {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool(_themeKey) ?? false;
    final colorValue = prefs.getInt(_colorKey);
    if (colorValue != null) {
      _primaryColor = Color(colorValue);
    }
    _uiScale = prefs.getDouble(_scaleKey) ?? 1.0;
    notifyListeners();
  }

  Future<void> toggleTheme(bool value) async {
    _isDarkMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeKey, _isDarkMode);
    notifyListeners();
  }

  Future<void> setPrimaryColor(Color color) async {
    _primaryColor = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_colorKey, color.toARGB32());
    notifyListeners();
  }

  Future<void> setUiScale(double scale) async {
    _uiScale = scale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_scaleKey, scale);
    notifyListeners();
  }

  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;
}

final themeService = ThemeService.instance;
