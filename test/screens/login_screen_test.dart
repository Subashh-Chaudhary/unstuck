import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/screens/login_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildLoginScreen() {
    return const MaterialApp(
      home: LoginScreen(),
    );
  }

  testWidgets('LoginScreen renders email/password sign-in fields and mode toggle',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildLoginScreen());
    await tester.pumpAndSettle();

    // Verify Brand Hero elements
    expect(find.text('UNSTUCK'), findsOneWidget);
    expect(find.text('Read difficult books with clarity.'), findsOneWidget);

    // Verify Mode Selector
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);

    // Verify initial Sign In mode fields
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Full Name'), findsNothing);
    expect(find.text('Sign In with Email'), findsOneWidget);

    // Verify Google & Guest actions
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Explore as Guest'), findsOneWidget);
  });

  testWidgets('LoginScreen toggles between Sign In and Create Account modes',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildLoginScreen());
    await tester.pumpAndSettle();

    // Tap Create Account
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    // Verify Create Account mode fields
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password (min. 6 characters)'), findsOneWidget);
    expect(find.text('Create Account'), findsNWidgets(2)); // Toggle + Button

    // Tap Sign In again
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    // Verify Full Name disappears in Sign In mode
    expect(find.text('Full Name'), findsNothing);
    expect(find.text('Sign In with Email'), findsOneWidget);
  });

  testWidgets('LoginScreen shows validation error on empty email/password submission',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildLoginScreen());
    await tester.pumpAndSettle();

    // Tap Sign In with Email without entering text
    await tester.tap(find.text('Sign In with Email'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter both email and password.'), findsOneWidget);
  });
}
