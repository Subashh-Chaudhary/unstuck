import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/screens/splash_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('SplashScreen renders title, tagline, and progress elements',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashScreen(
          minDuration: Duration(milliseconds: 500),
          nextScreen: Scaffold(body: Text('Destination Screen')),
        ),
      ),
    );

    expect(find.text('UNSTUCK'), findsOneWidget);
    expect(find.text('AI READING COMPANION'), findsOneWidget);

    await tester.pumpAndSettle(const Duration(milliseconds: 1000));
  });

  testWidgets('SplashScreen navigates to nextScreen on completion',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashScreen(
          minDuration: Duration(milliseconds: 100),
          nextScreen: Scaffold(body: Text('Destination Screen')),
        ),
      ),
    );

    expect(find.text('UNSTUCK'), findsOneWidget);

    // Advance time beyond minDuration and settling transition
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('Destination Screen'), findsOneWidget);
    expect(find.text('UNSTUCK'), findsNothing);
  });

  testWidgets('Tapping SplashScreen skips and navigates immediately',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashScreen(
          minDuration: Duration(seconds: 10),
          nextScreen: Scaffold(body: Text('Skipped Target Screen')),
        ),
      ),
    );

    expect(find.text('UNSTUCK'), findsOneWidget);

    // Tap to skip
    await tester.tap(find.byType(SplashScreen));
    await tester.pumpAndSettle();

    expect(find.text('Skipped Target Screen'), findsOneWidget);
    expect(find.text('UNSTUCK'), findsNothing);
  });
}
