import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/screens/offline_screen.dart';
import 'package:unstuck/services/connectivity_service.dart';
import 'package:unstuck/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OfflineScreen Widget Tests', () {
    late ConnectivityService connectivityService;

    setUp(() {
      connectivityService = ConnectivityService();
    });

    testWidgets('OfflineScreen renders editorial title, kicker, and buttons',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const OfflineScreen(),
        ),
      );

      // Verify header and kicker
      expect(find.text('CONNECTION STATUS'), findsOneWidget);
      expect(find.text('No Internet Connection'), findsOneWidget);
      expect(
        find.text(
            'Please connect to the internet to analyze passages with AI and sync your reading library.'),
        findsOneWidget,
      );

      // Verify action buttons
      expect(find.text('Retry Connection'), findsOneWidget);
      expect(find.text('Continue in Offline Mode'), findsOneWidget);
    });

    testWidgets('OfflineScreen displays custom message when provided',
        (WidgetTester tester) async {
      const custom = 'Custom network warning message for test.';
      await tester.pumpWidget(
        const MaterialApp(
          home: OfflineScreen(customMessage: custom),
        ),
      );

      expect(find.text(custom), findsOneWidget);
    });

    testWidgets('OfflineScreen can hide Continue in Offline Mode button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: OfflineScreen(canContinueOffline: false),
        ),
      );

      expect(find.text('Retry Connection'), findsOneWidget);
      expect(find.text('Continue in Offline Mode'), findsNothing);
    });

    testWidgets('Tapping Retry Connection when offline displays status feedback',
        (WidgetTester tester) async {
      connectivityService.connectivityChecker = () async => [ConnectivityResult.wifi];
      connectivityService.reachabilityChecker = () async => false;

      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: OfflineScreen(),
        ),
      );

      // Tap Retry Connection
      await tester.ensureVisible(find.text('Retry Connection'));
      await tester.tap(find.text('Retry Connection'));
      await tester.pump(); // Start async check
      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(
        find.text('Still offline. Please check your Wi-Fi or cellular network.'),
        findsOneWidget,
      );
    });

    testWidgets('OfflineScreen works seamlessly in Light Theme',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OfflineScreen(),
        ),
      );

      expect(find.text('No Internet Connection'), findsOneWidget);
      expect(find.text('Retry Connection'), findsOneWidget);
    });
  });
}
