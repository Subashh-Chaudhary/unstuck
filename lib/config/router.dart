import 'package:flutter/material.dart';

import '../features/auth/presentation/views/login_view.dart';
import '../features/onboarding/presentation/views/onboarding_view.dart';
import '../main.dart';
import '../screens/splash_screen.dart';

class AppRouter {
  static const String splash = '/';
  static const String login = '/login';
  static const String onboarding = '/onboarding';
  static const String home = '/home';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginPage());
      case onboarding:
        return MaterialPageRoute(builder: (_) => const PreferenceOnboardingPage());
      case home:
        return MaterialPageRoute(builder: (_) => const MainHomeScreen());
      default:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Text('Page not found'),
            ),
          ),
        );
    }
  }
}
