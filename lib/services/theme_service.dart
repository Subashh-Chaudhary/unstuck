import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Singleton service managing app-wide theme appearance (Dark, Light, System).
class ThemeService {
  static const String _prefKey = 'selected_theme_mode';
  static final ThemeService _instance = ThemeService._internal();
  factory ThemeService() => _instance;
  ThemeService._internal();

  /// Observable ThemeMode notifier (default is [ThemeMode.dark]).
  final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.dark);

  ThemeMode get currentThemeMode => themeModeNotifier.value;
  ThemeMode get themeMode => themeModeNotifier.value;

  /// Loads the saved theme mode from preferences.
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString(_prefKey);
      if (savedMode != null) {
        switch (savedMode) {
          case 'light':
            themeModeNotifier.value = ThemeMode.light;
            break;
          case 'dark':
            themeModeNotifier.value = ThemeMode.dark;
            break;
          case 'system':
            themeModeNotifier.value = ThemeMode.system;
            break;
        }
      }
    } catch (e) {
      debugPrint('ThemeService.init error: $e');
    }
  }

  /// Updates the active theme mode, notifies listeners, and persists choice.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (themeModeNotifier.value != mode) {
      themeModeNotifier.value = mode;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefKey, mode.name);
      } catch (e) {
        debugPrint('ThemeService.setThemeMode error: $e');
      }
    }
  }
}
