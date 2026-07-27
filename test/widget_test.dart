import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/main.dart';

void main() {
  testWidgets('UnstuckApp renders theme showcase', (WidgetTester tester) async {
    await tester.pumpWidget(const UnstuckApp());
    expect(find.text('Unstuck'), findsOneWidget);
    expect(find.text('Saved Scans & History'), findsOneWidget);
  });
}
