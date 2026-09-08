import 'package:flutter/material.dart';

/// Singleton service managing app-wide theme appearance (Dark, Light, System).
class ThemeService {
  static final ThemeService _instance = ThemeService._internal();
  factory ThemeService() => _instance;
  ThemeService._internal();

  /// Observable ThemeMode notifier (default is [ThemeMode.dark]).
  final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.dark);

  ThemeMode get currentThemeMode => themeModeNotifier.value;
  ThemeMode get themeMode => themeModeNotifier.value;

  /// Updates the active theme mode and notifies all listeners.
  void setThemeMode(ThemeMode mode) {
    if (themeModeNotifier.value != mode) {
      themeModeNotifier.value = mode;
    }
  }
}
