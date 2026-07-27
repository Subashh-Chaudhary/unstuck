import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/main.dart';

void main() {
  testWidgets('UnstuckApp renders AI Explanation and navigation', (WidgetTester tester) async {
    await tester.pumpWidget(const UnstuckApp());
    expect(find.text('AI EXPLANATION'), findsOneWidget);
    expect(find.text('PLAIN ENGLISH MEANING'), findsOneWidget);
  });
}
