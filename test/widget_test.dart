import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/main.dart';

void main() {
  testWidgets('UnstuckApp renders splash screen and transitions to AI Explanation', (WidgetTester tester) async {
    await tester.pumpWidget(const UnstuckApp());

    // Initially shows splash screen title
    expect(find.text('UNSTUCK'), findsOneWidget);

    // Fast-forward time past splash presentation and transition
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Now renders main home screen with AI Explanation
    expect(find.text('AI EXPLANATION'), findsOneWidget);
    expect(find.text('PLAIN ENGLISH MEANING'), findsOneWidget);
  });
}
