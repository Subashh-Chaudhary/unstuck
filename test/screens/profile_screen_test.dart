import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unstuck/screens/profile_screen.dart';
import 'package:unstuck/services/theme_service.dart';
import 'package:unstuck/theme/app_theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ProfileScreen & ThemeService Tests', () {
    test('ThemeService updates theme mode properly', () {
      final service = ThemeService();
      expect(service.themeMode, ThemeMode.dark);

      service.setThemeMode(ThemeMode.light);
      expect(service.themeMode, ThemeMode.light);

      service.setThemeMode(ThemeMode.system);
      expect(service.themeMode, ThemeMode.system);

      // Reset to dark for subsequent tests
      service.setThemeMode(ThemeMode.dark);
      expect(service.themeMode, ThemeMode.dark);
    });

    testWidgets('ProfileScreen renders profile header, stats, and theme selector', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: const ProfileScreen(),
        ),
      );

      await tester.pump();

      // Check Stats row
      expect(find.text('Scans'), findsOneWidget);
      expect(find.text('Bookmarks'), findsOneWidget);
      expect(find.text('Books'), findsOneWidget);

      // Check Section Titles (clean, without icons)
      expect(find.text('PREFERENCES'), findsOneWidget);
      expect(find.text('ACCOUNT'), findsOneWidget);

      // Check Theme controls
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);

      // Tap 'Light' theme button
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(ThemeService().themeMode, ThemeMode.light);

      // Tap 'System' theme button
      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(ThemeService().themeMode, ThemeMode.system);

      // Tap 'Dark' theme button
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(ThemeService().themeMode, ThemeMode.dark);

      // Check Reading Preferences item
      expect(find.text('Reading Preferences'), findsOneWidget);
    });

    testWidgets('Tapping Sign In opens auth sheet', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ProfileScreen(),
        ),
      );

      await tester.pump();

      // Find the Sign In button in header or account section
      final signInBtn = find.text('Sign In');
      expect(signInBtn, findsWidgets);

      await tester.tap(signInBtn.first);
      await tester.pumpAndSettle();

      // Verify auth view appears
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Email address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
    });
  });
}
