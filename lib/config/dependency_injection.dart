import 'package:flutter/material.dart';

import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/bookshelf/data/repositories/bookshelf_repository_impl.dart';
import '../features/bookshelf/domain/repositories/bookshelf_repository.dart';
import '../features/library/data/repositories/library_repository_impl.dart';
import '../features/library/domain/repositories/library_repository.dart';
import '../features/scan/data/repositories/scan_context_repository_impl.dart';
import '../features/scan/domain/repositories/scan_context_repository.dart';
import '../services/auth_service.dart';
import '../services/bookshelf_service.dart';
import '../services/connectivity_service.dart';
import '../services/gemini_service.dart';
import '../services/reading_entries_service.dart';
import '../services/theme_service.dart';

/// Dependency container for the app.
///
/// This provides a single place for service and repository registration,
/// following the VGV feature-first clean architecture pattern.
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

  late final AuthRepository authRepository = AuthRepositoryImpl(authService);
  late final BookshelfRepository bookshelfRepository = BookshelfRepositoryImpl(bookshelfService);
  late final LibraryRepository libraryRepository = LibraryRepositoryImpl(readingEntriesService);
  late final ScanContextRepository scanContextRepository = const ScanContextRepositoryImpl();
}

