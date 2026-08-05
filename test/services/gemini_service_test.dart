import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/config/api_config.dart';
import 'package:unstuck/models/scanned_passage.dart';
import 'package:unstuck/services/gemini_service.dart';
import 'package:unstuck/services/paragraph_extractor.dart';

void main() {
  group('GeminiService Unit Tests', () {
    test('ApiConfig provides configured Gemini API Key', () {
      expect(ApiConfig.geminiApiKey, isNotEmpty);
      expect(ApiConfig.geminiApiKey, startsWith('AQ.Ab8RN6JH163'));
    });

    test('GeminiService initializes with ApiConfig key and produces structured ReadingEntry', () async {
      final geminiService = GeminiService();
      expect(geminiService.apiKey, isNull);

      const sampleText = '''
Book V • Stoicism

Paragraph 1: Background details on Marcus Aurelius.

Paragraph 2: "The soul becomes dyed with the color of its thoughts."

Paragraph 3: Surrounding reflections on noble thoughts.
''';

      final paragraphs = ParagraphExtractor.parseRawText(sampleText);
      final selection = ScannedPassageSelection(
        imagePath: 'test.jpg',
        fullPageText: sampleText,
        allParagraphs: paragraphs,
        targetPhrase: paragraphs[1].text,
        targetParagraphIndex: 1,
        selectedLineIndices: {1},
        contextBeforeCount: 1,
        contextAfterCount: 1,
      );

      final entry = await geminiService.analyzePassage(
        selection: selection,
        bookTitle: 'Meditations',
        author: 'Marcus Aurelius',
      );

      expect(entry.content, isNotEmpty);
      expect(entry.bookTitle, equals('Meditations'));
      expect(entry.author, equals('Marcus Aurelius'));
      expect(entry.plainEnglishMeaning, isNotEmpty);
    });
  });
}
