import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/widgets/responsive_navigation.dart';

void main() {
  group('ResponsiveNavigation widget tests', () {
    testWidgets('Mobile view renders 5 destinations and triggers callbacks', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      int selectedIndex = 0;
      bool scanTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: ResponsiveNavigation(
            currentIndex: selectedIndex,
            onTabSelected: (index) => selectedIndex = index,
            onScanTap: () => scanTapped = true,
            child: const Center(child: Text('Current Tab Content')),
          ),
        ),
      );

      // Verify mobile nav labels
      expect(find.text('Library'), findsOneWidget);
      expect(find.text('Discover'), findsOneWidget);
      expect(find.text('Scan'), findsOneWidget);
      expect(find.text('Shelf'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Tap Discover
      await tester.tap(find.text('Discover'));
      expect(selectedIndex, equals(1));

      // Tap Shelf
      await tester.tap(find.text('Shelf'));
      expect(selectedIndex, equals(3));

      // Tap Scan
      await tester.tap(find.text('Scan'));
      expect(scanTapped, isTrue);
    });

    testWidgets('Desktop view renders NavigationRail with Scan leading button', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      int selectedIndex = 0;
      bool scanTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: ResponsiveNavigation(
            currentIndex: selectedIndex,
            onTabSelected: (index) => selectedIndex = index,
            onScanTap: () => scanTapped = true,
            child: const Center(child: Text('Desktop Tab Content')),
          ),
        ),
      );

      // Verify desktop brand & rail destinations
      expect(find.text('Unstuck'), findsOneWidget);
      expect(find.text('Library'), findsOneWidget);
      expect(find.text('Discover'), findsOneWidget);
      expect(find.text('Bookshelf'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Scan is in the leading header on desktop
      expect(find.text('Scan'), findsOneWidget);
      await tester.tap(find.text('Scan'));
      expect(scanTapped, isTrue);
    });
  });
}
