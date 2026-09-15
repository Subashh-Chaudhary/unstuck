import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/app.dart';

void main() {
  testWidgets('UnstuckApp renders splash screen and transitions to MainShell', (WidgetTester tester) async {
    await tester.pumpWidget(const UnstuckRootApp());

    // Initially shows splash screen title
    expect(find.text('UNSTUCK'), findsOneWidget);

    // Fast-forward time past splash presentation and transition
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // In unauthenticated environment, transitions to LoginScreen
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Explore as Guest'), findsOneWidget);

    // Tap Explore as Guest to enter MainHomeScreen
    await tester.ensureVisible(find.text('Explore as Guest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore as Guest'));
    await tester.pumpAndSettle();

    // Now renders MainShell with navigation
    expect(find.text('Library'), findsWidgets);
    expect(find.byIcon(Icons.camera_alt), findsWidgets);
    expect(find.text('Discover'), findsWidgets);
    expect(find.text('Profile'), findsWidgets);
  });
}
