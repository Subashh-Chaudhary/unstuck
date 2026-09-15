import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/onboarding/preference_onboarding_screen.dart';
import '../main.dart';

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
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case onboarding:
        return MaterialPageRoute(builder: (_) => const PreferenceOnboardingScreen());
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
