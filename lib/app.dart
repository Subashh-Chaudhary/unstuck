import 'package:flutter/material.dart';

import 'config/app_config.dart';
import 'config/router.dart';
import 'config/dependency_injection.dart';
import 'core/theme/app_theme.dart';
import 'services/theme_service.dart';

/// App root used by the production bootstrap.
///
/// This keeps the startup flow separated from the app shell and allows the
/// project to evolve toward feature-first clean architecture without breaking the
/// existing screens and services immediately.
class UnstuckRootApp extends StatelessWidget {
  const UnstuckRootApp({super.key});

  @override
  Widget build(BuildContext context) {
    final container = AppContainer.instance;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          navigatorKey: container.navigatorKey,
          onGenerateRoute: AppRouter.onGenerateRoute,
        );
      },
    );
  }
}
