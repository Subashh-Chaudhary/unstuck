import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/screens/library_screen.dart';

void main() {
  testWidgets('LibraryScreen renders header, search, and segmented category bar', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(
        home: LibraryScreen(),
      ),
    );

    // Initial pump
    await tester.pump();

    // Verify title and subtitle
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Your saved scans & reading insights'), findsOneWidget);

    // Verify category bar tabs
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Quotes'), findsOneWidget);
    expect(find.text('Vocabulary'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);

    // Tap category tabs
    await tester.ensureVisible(find.text('Quotes'));
    await tester.tap(find.text('Quotes'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Vocabulary'));
    await tester.tap(find.text('Vocabulary'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Notes'));
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('All'));
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
  });
}
