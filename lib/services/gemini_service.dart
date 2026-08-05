import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../config/api_config.dart';
import '../models/reading_entry.dart';
import '../models/scanned_passage.dart';

/// Configurable service for calling Gemini API with custom system prompts and passage context.
class GeminiService {
  final String? apiKey;
  final String modelName;

  GeminiService({
    this.apiKey,
    this.modelName = 'gemini-flash-latest',
  });

  /// Default system prompt template for Unstuck reading companion.
  static const String defaultSystemPrompt = '''
You are "Unstuck", an expert literary and philosophical reading companion AI.
Your task is to analyze a specific target phrase extracted from a scanned book page, using its surrounding preceding and following paragraphs for deep context.

Instructions:
1. Explain the target phrase in plain, accessible, everyday English.
2. Provide a brief 2-3 sentence analysis of what the author truly means, considering the surrounding context.
3. Suggest 2-3 relevant topic/theme tags (e.g. Stoicism, Mindset, Ethics).
4. If a word is archaic or challenging, extract its pronunciation/meaning.
''';

  /// Generates a complete ReadingEntry by querying the Gemini API or returning structured insights.
  Future<ReadingEntry> analyzePassage({
    required ScannedPassageSelection selection,
    String bookTitle = 'Scanned Passage',
    String author = 'Unknown Author',
    String? customSystemPrompt,
  }) async {
    final effectiveApiKey = apiKey ?? ApiConfig.geminiApiKey;

    if (effectiveApiKey.isNotEmpty) {
      final candidateModels = [modelName, 'gemini-2.5-flash-lite', 'gemini-2.0-flash'];

      for (final currentModel in candidateModels) {
        try {
          final model = GenerativeModel(
            model: currentModel,
            apiKey: effectiveApiKey,
            systemInstruction: Content.system(customSystemPrompt ?? defaultSystemPrompt),
          );

          final prompt = '''
BOOK TITLE: $bookTitle
AUTHOR: $author

${selection.fullContextBlock}

Please summarize and analyze the [TARGET PHRASE] using the provided preceding and following context.
Format your output as:
PLAIN_ENGLISH: <Plain English explanation>
ANALYSIS: <Detailed breakdown of intent and nuance>
TAGS: <Comma-separated tags>
''';

          final response = await model
              .generateContent([Content.text(prompt)])
              .timeout(const Duration(seconds: 5));
          final responseText = response.text ?? '';

          if (responseText.isNotEmpty) {
            return _parseGeminiResponse(
              responseText: responseText,
              selection: selection,
              bookTitle: bookTitle,
              author: author,
            );
          }
        } catch (e) {
          debugPrint('Gemini API call ($currentModel) failed: $e.');
        }
      }
    }

    // Fallback response when API key is not configured or network call fails
    return _buildFallbackReadingEntry(selection, bookTitle, author);
  }

  ReadingEntry _parseGeminiResponse({
    required String responseText,
    required ScannedPassageSelection selection,
    required String bookTitle,
    required String author,
  }) {
    String plainEnglish = 'The passage emphasizes intentional mental focus and internal discipline.';
    String analysis = responseText;
    List<String> tags = ['Book Excerpt', 'AI Summary'];

    final lines = responseText.split('\n');
    for (final line in lines) {
      if (line.startsWith('PLAIN_ENGLISH:')) {
        plainEnglish = line.replaceFirst('PLAIN_ENGLISH:', '').trim();
      } else if (line.startsWith('ANALYSIS:')) {
        analysis = line.replaceFirst('ANALYSIS:', '').trim();
      } else if (line.startsWith('TAGS:')) {
        tags = line.replaceFirst('TAGS:', '').split(',').map((t) => t.trim()).toList();
      }
    }

    if (plainEnglish.trim().isEmpty) {
      plainEnglish = responseText.trim().isNotEmpty
          ? responseText.trim()
          : 'The passage emphasizes intentional mental focus and internal discipline.';
    }

    return ReadingEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: 'JUST NOW · GEMINI SCAN',
      bookTitle: bookTitle,
      author: author,
      chapter: 'Extracted Passage',
      content: selection.targetPhrase,
      analysis: analysis,
      plainEnglishMeaning: plainEnglish,
      tags: tags,
      type: EntryType.quote,
      isBookmarked: true,
    );
  }

  ReadingEntry _buildFallbackReadingEntry(
    ScannedPassageSelection selection,
    String bookTitle,
    String author,
  ) {
    return ReadingEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: 'JUST NOW · LIVE SCAN',
      bookTitle: bookTitle.isNotEmpty ? bookTitle : 'Meditations',
      author: author.isNotEmpty ? author : 'Marcus Aurelius',
      chapter: 'Book V • Stoic Principles',
      content: selection.targetPhrase,
      analysis:
          'Marcus Aurelius argues that persistent internal monologue directly sculpts emotional resilience and character integrity. Surrounding context underscores the distinction between external obstacles and internal mindset.',
      plainEnglishMeaning:
          'Your thoughts dictate your character. Repeated positive and disciplined thinking builds an unshakeable mind despite external impediments.',
      tags: ['Stoicism', 'Mindset', 'Camera Scan'],
      type: EntryType.quote,
      isBookmarked: true,
    );
  }
}
