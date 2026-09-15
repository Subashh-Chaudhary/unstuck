import 'package:flutter/material.dart';
import '../../../../screens/onboarding/preference_onboarding_screen.dart';

class PreferenceOnboardingPage extends StatelessWidget {
  const PreferenceOnboardingPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(builder: (_) => const PreferenceOnboardingPage());
  }

  @override
  Widget build(BuildContext context) {
    return const PreferenceOnboardingView();
  }
}

class PreferenceOnboardingView extends StatelessWidget {
  const PreferenceOnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const PreferenceOnboardingScreen();
  }
}
