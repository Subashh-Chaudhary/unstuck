import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/services/connectivity_service.dart';
import 'package:unstuck/widgets/connectivity_banner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ConnectivityBanner Widget Tests', () {
    late ConnectivityService service;

    setUp(() {
      service = ConnectivityService();
    });

    testWidgets('Renders child correctly when online', (WidgetTester tester) async {
      service.isConnectedNotifier.value = true;

      await tester.pumpWidget(
        const MaterialApp(
          home: ConnectivityBanner(
            child: Scaffold(
              body: Center(child: Text('Main Content')),
            ),
          ),
        ),
      );

      expect(find.text('Main Content'), findsOneWidget);
    });

    testWidgets('Displays banner when offline status is emitted',
        (WidgetTester tester) async {
      service.isConnectedNotifier.value = true;

      await tester.pumpWidget(
        const MaterialApp(
          home: ConnectivityBanner(
            child: Scaffold(
              body: Center(child: Text('Main Content')),
            ),
          ),
        ),
      );

      // Trigger offline
      service.isConnectedNotifier.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.text('Offline · Please connect to the internet'),
        findsOneWidget,
      );
      expect(find.text('Details'), findsOneWidget);
    });
  });
}
