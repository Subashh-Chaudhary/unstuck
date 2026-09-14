import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../config/api_config.dart';
import '../models/reading_entry.dart';
import '../models/scanned_passage.dart';
import '../models/user_preferences.dart';

/// Thrown when the Gemini API call fails across all model candidates,
/// or when the API key is absent. Callers should surface this to the user
/// instead of silently swallowing it with a fake summary.
class GeminiServiceException implements Exception {
  final String message;
  const GeminiServiceException(this.message);

  @override
  String toString() => 'GeminiServiceException: $message';
}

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
2. CONTEXT SYNTHESIS: Seamlessly incorporate the [PRECEDING CONTEXT] and [FOLLOWING CONTEXT] to resolve ambiguous pronouns, authorial intent, logical transitions, and philosophical nuances. If [PRECEDING CONTEXT] or [FOLLOWING CONTEXT] is absent, base your analysis solely on [TARGET STUCK PHRASE] itself — do not invent surrounding context.
3. PLAIN ENGLISH: Translate the target phrase into plain, accessible, everyday modern English.
4. LITERARY ANALYSIS: Provide a concise 2-3 sentence analysis explaining WHY the author wrote this and how it connects to the surrounding text. Always reference the BOOK TITLE and AUTHOR to ground your analysis in the specific work.
5. TAGS: Provide 3-4 concise, high-value thematic tags (e.g., Stoicism, Moral Philosophy, Mindset).
6. OCR QUALITY GUARD: If the [TARGET STUCK PHRASE] appears to be garbled, fragmented, or contains random characters that do not form coherent words (i.e., it looks like OCR noise), respond with exactly:
   PLAIN_ENGLISH: The scanned text was unclear. Please re-scan the passage, ensuring the text is well-lit and in focus.
   ANALYSIS: N/A
   TAGS: Rescan Needed
   Do not attempt to fabricate meaning for nonsensical text.

Strict Output Format (always use these exact labels, each on its own line):
PLAIN_ENGLISH: <Clear 1-2 sentence modern English explanation>
ANALYSIS: <Deep 2-3 sentence contextual analysis of intent and nuance>
TAGS: <Tag1, Tag2, Tag3, Tag4>
''';

  /// Generates a complete ReadingEntry by querying the Gemini API.
  ///
  /// Throws [GeminiServiceException] if the API key is absent or all model
  /// candidates fail. Callers must handle this and surface a real error to the user.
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

    if (effectiveApiKey.isEmpty) {
      throw const GeminiServiceException(
        'Gemini API key is not configured. Please add your key in settings.',
      );
    }

    final candidateModels = <String>{
      modelName,
      'gemini-1.5-flash',
      'gemini-2.0-flash',
      'gemini-1.5-flash-8b',
    }.toList();

    Object? lastError;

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
          // Low temperature for factual, grounded text explanation.
          // Default (~0.9) produces creative but unreliable output.
          generationConfig: GenerationConfig(
            temperature: 0.2,
            // gemini-3.6-flash uses ~500 thinking tokens internally;
            // 1024 ensures the actual response text is never truncated.
            maxOutputTokens: 1024,
          ),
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
        lastError = e;
        debugPrint('Gemini API call ($currentModel) failed: $e.');
      }
    }

    // All candidates exhausted — throw a typed exception with clear user-facing message
    String errorMessage = 'AI analysis temporarily unavailable. Please try again.';
    final errStr = lastError?.toString() ?? '';
    if (errStr.contains('503') || errStr.toLowerCase().contains('high demand')) {
      errorMessage = 'Gemini servers are currently experiencing high traffic. Please retry in a few moments.';
    } else if (errStr.toLowerCase().contains('quota') || errStr.toLowerCase().contains('rate limit')) {
      errorMessage = 'API rate limit reached. Please wait a few seconds and tap Retry.';
    } else if (errStr.toLowerCase().contains('api key not valid')) {
      errorMessage = 'Invalid Gemini API key. Please check your API key in configuration.';
    } else if (errStr.toLowerCase().contains('socket') || errStr.toLowerCase().contains('timeout')) {
      errorMessage = 'Network timeout. Please check your internet connection and try again.';
    }

    throw GeminiServiceException(errorMessage);
  }

  ReadingEntry _parseGeminiResponse({
    required String responseText,
    required ScannedPassageSelection selection,
    required String bookTitle,
    required String author,
  }) {
    // State-machine parser: accumulates multi-line field values correctly.
    // A label line sets the active field; subsequent non-label lines are appended.
    // This handles cases where Gemini wraps values across multiple lines or uses
    // bold markdown (e.g. **PLAIN_ENGLISH:**).
    final plainEnglishRegExp = RegExp(
      r'\s*(?:\*\*|\*|#)*\s*PLAIN_ENGLISH\s*(?:\*\*|\*)*\s*:\s*(.*)',
      caseSensitive: false,
    );
    final analysisRegExp = RegExp(
      r'\s*(?:\*\*|\*|#)*\s*ANALYSIS\s*(?:\*\*|\*)*\s*:\s*(.*)',
      caseSensitive: false,
    );
    final tagsRegExp = RegExp(
      r'\s*(?:\*\*|\*|#)*\s*TAGS\s*(?:\*\*|\*)*\s*:\s*(.*)',
      caseSensitive: false,
    );

    String? activeField;
    final plainBuffer = StringBuffer();
    final analysisBuffer = StringBuffer();
    final tagsBuffer = StringBuffer();

    for (final rawLine in responseText.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      final plainMatch = plainEnglishRegExp.firstMatch(line);
      final analysisMatch = analysisRegExp.firstMatch(line);
      final tagsMatch = tagsRegExp.firstMatch(line);

      if (plainMatch != null) {
        activeField = 'plain';
        final inline = plainMatch.group(1)?.trim() ?? '';
        if (inline.isNotEmpty) plainBuffer.write(inline);
      } else if (analysisMatch != null) {
        activeField = 'analysis';
        final inline = analysisMatch.group(1)?.trim() ?? '';
        if (inline.isNotEmpty) analysisBuffer.write(inline);
      } else if (tagsMatch != null) {
        activeField = 'tags';
        final inline = tagsMatch.group(1)?.trim() ?? '';
        if (inline.isNotEmpty) tagsBuffer.write(inline);
      } else if (activeField != null) {
        // Continuation line for the current active field.
        switch (activeField) {
          case 'plain':
            plainBuffer.write(' $line');
          case 'analysis':
            analysisBuffer.write(' $line');
          case 'tags':
            tagsBuffer.write(' $line');
        }
      }
    }

    final plainEnglish = plainBuffer.toString().trim();
    final analysis = analysisBuffer.toString().trim();
    final rawTags = tagsBuffer.toString().trim();

    final tags = rawTags.isNotEmpty
        ? rawTags
            .split(',')
            .map((t) => t.replaceAll(RegExp(r'[*#]'), '').trim())
            .where((t) => t.isNotEmpty)
            .toList()
        : <String>['Book Excerpt', 'AI Analysis'];

    return ReadingEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: 'JUST NOW · GEMINI SCAN',
      bookTitle: bookTitle,
      author: author,
      chapter: 'Extracted Passage',
      content: selection.targetPhrase,
      analysis: analysis.isNotEmpty
          ? analysis
          : 'Analysis of "${selection.targetPhrase}" within the context of $bookTitle by $author.',
      plainEnglishMeaning: plainEnglish.isNotEmpty
          ? plainEnglish
          : 'Plain English explanation for "${selection.targetPhrase}".',
      tags: tags,
      type: EntryType.quote,
      isBookmarked: true,
    );
  }
}
