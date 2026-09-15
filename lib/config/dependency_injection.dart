import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/bookshelf_service.dart';
import '../services/connectivity_service.dart';
import '../services/gemini_service.dart';
import '../services/reading_entries_service.dart';
import '../services/theme_service.dart';

/// Dependency container for the app.
///
/// This is intentionally small at the start; it provides a single place for
/// service registration and a migration route toward clean architecture.
class AppContainer {
  AppContainer._();

  static final AppContainer instance = AppContainer._();

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final ThemeService themeService = ThemeService();
  final ConnectivityService connectivityService = ConnectivityService();
  final AuthService authService = AuthService();
  final BookshelfService bookshelfService = BookshelfService();
  final ReadingEntriesService readingEntriesService = ReadingEntriesService();
  final GeminiService geminiService = GeminiService();
}
