import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../config/api_config.dart';
import '../models/reading_entry.dart';
import '../models/scanned_passage.dart';
import '../models/user_preferences.dart';

/// Configurable service for calling Gemini API with custom system prompts and passage context.
class GeminiService {
  final String? apiKey;
  final String modelName;

  GeminiService({
    this.apiKey,
    this.modelName = 'gemini-1.5-flash',
  });

  /// Default system prompt template for Unstuck reading companion.
  static const String defaultSystemPrompt = '''
You are "Unstuck", an elite literary and philosophical AI reading companion.
Your core mission is to help readers master difficult, dense, or obscure text excerpts from books.

The user will provide a specific target phrase ([TARGET STUCK PHRASE]) that they are struggling to comprehend, along with auto-attached surrounding context ([PRECEDING CONTEXT] and [FOLLOWING CONTEXT]).

Instructions:
1. FOCUS: Focus your explanation primarily on clarifying the [TARGET STUCK PHRASE].
2. CONTEXT SYNTHESIS: Seamlessly incorporate the [PRECEDING CONTEXT] and [FOLLOWING CONTEXT] to resolve ambiguous pronouns, authorial intent, logical transitions, and philosophical nuances.
3. PLAIN ENGLISH: Translate the target phrase into plain, accessible, everyday modern English.
4. LITERARY ANALYSIS: Provide a concise 2-3 sentence analysis explaining WHY the author wrote this and how it connects to the surrounding text.
5. TAGS: Provide 3-4 concise, high-value thematic tags (e.g., Stoicism, Moral Philosophy, Mindset).

Strict Output Format:
PLAIN_ENGLISH: <Clear 1-2 sentence modern English explanation>
ANALYSIS: <Deep 2-3 sentence contextual analysis of intent and nuance>
TAGS: <Tag1, Tag2, Tag3, Tag4>
''';

  /// Generates a complete ReadingEntry by querying the Gemini API or returning structured insights.
  ///
  /// Pass [userPrefs] to inject personalized reader context into the system prompt,
  /// e.g. age range, preferred genres, and explanation language.
  Future<ReadingEntry> analyzePassage({
    required ScannedPassageSelection selection,
    String bookTitle = 'Scanned Passage',
    String author = 'Unknown Author',
    String? customSystemPrompt,
    UserPreferences? userPrefs,
  }) async {
    final effectiveApiKey = apiKey ?? ApiConfig.geminiApiKey;

    if (effectiveApiKey.isNotEmpty) {
      final candidateModels = <String>{
        modelName,
        'gemini-1.5-flash-latest',
        'gemini-1.5-pro-latest',
        'gemini-1.5-flash',
        'gemini-1.5-pro',
        'gemini-1.0-pro',
      }.toList();

      for (final currentModel in candidateModels) {
        try {
          // Build personalised system prompt if user preferences are available
          final readerContext = userPrefs?.toGeminiContext();
          final basePrompt = customSystemPrompt ?? defaultSystemPrompt;
          final effectiveSystemPrompt = readerContext != null
              ? '$basePrompt\n\n$readerContext\nTailor your explanations accordingly.'
              : basePrompt;

          final model = GenerativeModel(
            model: currentModel,
            apiKey: effectiveApiKey,
            systemInstruction: Content.system(effectiveSystemPrompt),
          );

          final prompt = '''
BOOK TITLE: $bookTitle
AUTHOR: $author

${selection.fullContextBlock}

Please analyze the [TARGET STUCK PHRASE] using the preceding and following context provided above.
Strictly adhere to the output format:
PLAIN_ENGLISH: <Explanation in simple modern English>
ANALYSIS: <Nuanced 2-3 sentence breakdown referencing surrounding context>
TAGS: <3-4 relevant thematic tags>
''';

          final response = await model
              .generateContent([Content.text(prompt)])
              .timeout(const Duration(seconds: 25));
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

    // Dynamic contextual fallback response when API key is not configured or network call fails
    return _buildFallbackReadingEntry(selection, bookTitle, author);
  }

  ReadingEntry _parseGeminiResponse({
    required String responseText,
    required ScannedPassageSelection selection,
    required String bookTitle,
    required String author,
  }) {
    String plainEnglish = '';
    String analysis = '';
    List<String> tags = [];

    final plainEnglishRegExp = RegExp(r'^\s*(?:\*\*|\*|#)*\s*PLAIN_ENGLISH\s*(?:\*\*|\*)*\s*:\s*(.*)$', caseSensitive: false);
    final analysisRegExp = RegExp(r'^\s*(?:\*\*|\*|#)*\s*ANALYSIS\s*(?:\*\*|\*)*\s*:\s*(.*)$', caseSensitive: false);
    final tagsRegExp = RegExp(r'^\s*(?:\*\*|\*|#)*\s*TAGS\s*(?:\*\*|\*)*\s*:\s*(.*)$', caseSensitive: false);

    final lines = responseText.split('\n');
    for (final line in lines) {
      final plainMatch = plainEnglishRegExp.firstMatch(line);
      final analysisMatch = analysisRegExp.firstMatch(line);
      final tagsMatch = tagsRegExp.firstMatch(line);

      if (plainMatch != null) {
        plainEnglish = plainMatch.group(1)?.trim() ?? '';
      } else if (analysisMatch != null) {
        analysis = analysisMatch.group(1)?.trim() ?? '';
      } else if (tagsMatch != null) {
        final rawTags = tagsMatch.group(1)?.trim() ?? '';
        tags = rawTags.split(',').map((t) => t.replaceAll(RegExp(r'[*#]'), '').trim()).where((t) => t.isNotEmpty).toList();
      }
    }

    if (plainEnglish.isEmpty) {
      plainEnglish = responseText.trim().isNotEmpty
          ? responseText.trim()
          : 'The passage highlights "${selection.targetPhrase}" in context.';
    }

    if (analysis.isEmpty) {
      analysis = responseText.trim().isNotEmpty
          ? responseText.trim()
          : 'Analysis of "${selection.targetPhrase}" considering surrounding passage context.';
    }

    if (tags.isEmpty) {
      tags = ['Book Excerpt', 'AI Analysis'];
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
    final title = bookTitle.isNotEmpty ? bookTitle : 'Scanned Book';
    final writer = author.isNotEmpty ? author : 'Passage Author';
    final target = selection.targetPhrase.isNotEmpty ? selection.targetPhrase : 'Selected passage';

    return ReadingEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: 'JUST NOW · LIVE SCAN',
      bookTitle: title,
      author: writer,
      chapter: 'Extracted Passage',
      content: target,
      analysis:
          'In "$title", $writer uses the phrase "$target" to convey a key argument within the text. The surrounding context highlights how this idea develops across the excerpt.',
      plainEnglishMeaning:
          'In plain terms, "$target" underscores the central point being discussed in this excerpt.',
      tags: ['Reading Companion', 'Context Analysis', 'Passage Scan'],
      type: EntryType.quote,
      isBookmarked: true,
    );
  }
}
