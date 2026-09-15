import 'package:flutter/material.dart';
import '../../../../screens/discover_screen.dart';

class DiscoverPage extends StatelessWidget {
  const DiscoverPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute<void>(builder: (_) => const DiscoverPage());
  }

  @override
  Widget build(BuildContext context) {
    return const DiscoverView();
  }
}

class DiscoverView extends StatelessWidget {
  const DiscoverView({super.key});

  @override
  Widget build(BuildContext context) {
    return const DiscoverScreen();
  }
}
