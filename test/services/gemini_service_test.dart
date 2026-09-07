import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/config/api_config.dart';
import 'package:unstuck/models/scanned_passage.dart';
import 'package:unstuck/services/gemini_service.dart';
import 'package:unstuck/services/paragraph_extractor.dart';

void main() {
  setUpAll(() {
    dotenv.testLoad(
      fileInput: '''
GEMINI_API_KEY=test_gemini_key
SUPABASE_URL=https://test.supabase.co
SUPABASE_ANON_KEY=test_anon_key
GOOGLE_WEB_CLIENT_ID=test_client_id
''',
    );
  });





  group('GeminiService Unit Tests', () {

    test('ApiConfig provides configured Gemini API Key', () {
      expect(ApiConfig.geminiApiKey, isNotEmpty);
    });

    test('GeminiService initializes with gemini-1.5-flash default model', () {
      final geminiService = GeminiService();
      expect(geminiService.apiKey, isNull);
      expect(geminiService.modelName, equals('gemini-1.5-flash'));
    });

    test('GeminiService produces structured ReadingEntry matching scanned passage phrase', () async {
      final geminiService = GeminiService();

      const sampleText = '''
Chapter 1 • Quantum Physics

Paragraph 1: Background on wave-particle duality.

Paragraph 2: Quantum entanglement describes particles remaining connected regardless of distance.

Paragraph 3: Implications for non-locality and cryptography.
''';

      final paragraphs = ParagraphExtractor.parseRawText(sampleText);
      final targetText = paragraphs[2].text; // Paragraph 2 text

      final selection = ScannedPassageSelection(
        imagePath: 'test.jpg',
        fullPageText: sampleText,
        allParagraphs: paragraphs,
        targetPhrase: targetText,
        targetParagraphIndex: 2,
        selectedLineIndices: {2},
        contextBeforeCount: 1,
        contextAfterCount: 1,
      );

      final entry = await geminiService.analyzePassage(
        selection: selection,
        bookTitle: 'Quantum Physics Explained',
        author: 'Niels Bohr',
      );

      expect(entry.content, equals(targetText));
      expect(entry.bookTitle, equals('Quantum Physics Explained'));
      expect(entry.author, equals('Niels Bohr'));
      expect(entry.plainEnglishMeaning, contains(targetText));
      expect(entry.analysis, contains('Quantum Physics Explained'));
    });
  });
}
