import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/models/scanned_passage.dart';
import 'package:unstuck/services/paragraph_extractor.dart';

void main() {
  group('ParagraphExtractor Unit Tests', () {
    test('parseRawText should break text into structured paragraphs', () {
      const sampleText = '''
First paragraph heading or intro sentence.

Second paragraph containing the main quote to extract.

Third paragraph providing conclusion and summary.
''';

      final paragraphs = ParagraphExtractor.parseRawText(sampleText);
      expect(paragraphs.length, equals(3));
      expect(paragraphs[0].text, contains('First paragraph'));
      expect(paragraphs[1].text, contains('Second paragraph'));
      expect(paragraphs[2].text, contains('Third paragraph'));
    });

    test('ScannedPassageSelection should compute preceding and following context correctly', () {
      const sampleText = '''
Paragraph 0: Historical introduction to Marcus Aurelius.

Paragraph 1: Stoic philosophy principles in Book V.

Paragraph 2: Target quote: The soul becomes dyed with the color of its thoughts.

Paragraph 3: Explanation of obstacles becoming the way.

Paragraph 4: Concluding remarks on virtue.
''';

      final paragraphs = ParagraphExtractor.parseRawText(sampleText);
      
      final selection = ScannedPassageSelection(
        imagePath: 'test.jpg',
        fullPageText: sampleText,
        allParagraphs: paragraphs,
        targetPhrase: paragraphs[2].text,
        targetParagraphIndex: 2,
        selectedLineIndices: {2},
        contextBeforeCount: 1,
        contextAfterCount: 1,
      );

      expect(selection.contextBefore, contains('Paragraph 1'));
      expect(selection.contextAfter, contains('Paragraph 3'));

      // Test expanding context to 2 paragraphs
      final expandedSelection = selection.copyWith(contextBeforeCount: 2, contextAfterCount: 2);
      expect(expandedSelection.contextBefore, contains('Paragraph 0'));
      expect(expandedSelection.contextBefore, contains('Paragraph 1'));
      expect(expandedSelection.contextAfter, contains('Paragraph 3'));
      expect(expandedSelection.contextAfter, contains('Paragraph 4'));
    });
  });
}
