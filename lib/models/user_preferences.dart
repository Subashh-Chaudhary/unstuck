/// Data model representing a user's reading preferences,
/// collected during the first-login onboarding wizard.
///
/// Mirrors the `public.user_preferences` Supabase table.
/// Selected genres are stored separately in `public.user_genres` and
/// are carried here as a convenience list.
class UserPreferences {
  final String userId;

  /// Age range bucket chosen by the user during onboarding.
  final AgeRange? ageRange;

  /// The reader's self-identified personality / reading style.
  final ReaderPersonality? readerPersonality;

  /// Typical reading session duration.
  final ReadingDuration? readingDuration;

  /// Preferred language for Gemini AI explanations (ISO 639-1 code).
  final String preferredLanguage;

  /// List of genre IDs selected from `public.genres`.
  final List<String> selectedGenreIds;

  /// Genre names corresponding to [selectedGenreIds], used for display
  /// and Gemini prompt injection.
  final List<String> selectedGenreNames;

  const UserPreferences({
    required this.userId,
    this.ageRange,
    this.readerPersonality,
    this.readingDuration,
    this.preferredLanguage = 'en',
    this.selectedGenreIds = const [],
    this.selectedGenreNames = const [],
  });

  /// Creates a [UserPreferences] from the `user_preferences` table row.
  /// [genreIds] and [genreNames] must be supplied separately from the
  /// `user_genres` join query.
  factory UserPreferences.fromJson(
    Map<String, dynamic> json, {
    List<String> genreIds = const [],
    List<String> genreNames = const [],
  }) {
    return UserPreferences(
      userId: json['user_id'] as String,
      ageRange: AgeRange.fromValue(json['age_range'] as String?),
      readerPersonality: ReaderPersonality.fromValue(json['reader_personality'] as String?),
      readingDuration: ReadingDuration.fromValue(json['reading_duration'] as String?),
      preferredLanguage: (json['preferred_language'] as String?) ?? 'en',
      selectedGenreIds: genreIds,
      selectedGenreNames: genreNames,
    );
  }

  /// Serialises to a map suitable for upserting into `user_preferences`.
  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'age_range': ageRange?.value,
      'reader_personality': readerPersonality?.value,
      'reading_duration': readingDuration?.value,
      'preferred_language': preferredLanguage,
    };
  }

  /// Returns a human-readable summary string for Gemini prompt injection.
  /// Returns `null` if no preferences were set.
  String? toGeminiContext() {
    final parts = <String>[];

    if (ageRange != null) {
      parts.add('Age range: ${ageRange!.label}');
    }
    if (readerPersonality != null) {
      parts.add('Reading style: ${readerPersonality!.label}');
    }
    if (selectedGenreNames.isNotEmpty) {
      parts.add('Favourite genres: ${selectedGenreNames.join(', ')}');
    }
    if (preferredLanguage != 'en') {
      final langName = SupportedLanguage.nameForCode(preferredLanguage);
      parts.add('Prefers explanations in: $langName');
    }

    if (parts.isEmpty) return null;
    return 'Reader profile — ${parts.join(' | ')}.';
  }

  UserPreferences copyWith({
    AgeRange? ageRange,
    ReaderPersonality? readerPersonality,
    ReadingDuration? readingDuration,
    String? preferredLanguage,
    List<String>? selectedGenreIds,
    List<String>? selectedGenreNames,
  }) {
    return UserPreferences(
      userId: userId,
      ageRange: ageRange ?? this.ageRange,
      readerPersonality: readerPersonality ?? this.readerPersonality,
      readingDuration: readingDuration ?? this.readingDuration,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      selectedGenreIds: selectedGenreIds ?? this.selectedGenreIds,
      selectedGenreNames: selectedGenreNames ?? this.selectedGenreNames,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Enumerations
// ─────────────────────────────────────────────────────────────

enum AgeRange {
  under16('under_16', 'Under 16'),
  range1625('16_25', '16 – 25'),
  range2640('26_40', '26 – 40'),
  over40('over_40', '40+');

  const AgeRange(this.value, this.label);
  final String value;
  final String label;

  static AgeRange? fromValue(String? value) {
    if (value == null) return null;
    return AgeRange.values.where((e) => e.value == value).firstOrNull;
  }
}

enum ReaderPersonality {
  curiousStudent('curious_student', 'Curious Student', 'school_outlined', 'Loves learning and exploring new ideas'),
  deepThinker('deep_thinker', 'Deep Thinker', 'psychology_outlined', 'Analyses every layer of meaning and nuance'),
  casualReader('casual_reader', 'Casual Reader', 'weekend_outlined', 'Reads for enjoyment and relaxation'),
  academic('academic', 'Academic', 'science_outlined', 'Approaches books with rigour and scholarship');

  const ReaderPersonality(this.value, this.label, this.iconName, this.description);
  final String value;
  final String label;
  final String iconName;
  final String description;

  static ReaderPersonality? fromValue(String? value) {
    if (value == null) return null;
    return ReaderPersonality.values.where((e) => e.value == value).firstOrNull;
  }
}

enum ReadingDuration {
  under15('under_15min', 'Under 15 min', 'Quick reads'),
  min1530('15_30min', '15 – 30 min', 'Short sessions'),
  min3060('30_60min', '30 – 60 min', 'Focused sessions'),
  over60('over_60min', '60 min+', 'Deep dives');

  const ReadingDuration(this.value, this.label, this.subtitle);
  final String value;
  final String label;
  final String subtitle;

  static ReadingDuration? fromValue(String? value) {
    if (value == null) return null;
    return ReadingDuration.values.where((e) => e.value == value).firstOrNull;
  }
}

// ─────────────────────────────────────────────────────────────
// Supported Languages helper
// ─────────────────────────────────────────────────────────────

class SupportedLanguage {
  const SupportedLanguage({required this.code, required this.name, required this.nativeName});

  final String code;
  final String name;
  final String nativeName;

  static const List<SupportedLanguage> all = [
    SupportedLanguage(code: 'en', name: 'English',  nativeName: 'English'),
    SupportedLanguage(code: 'ne', name: 'Nepali',   nativeName: 'नेपाली'),
    SupportedLanguage(code: 'hi', name: 'Hindi',    nativeName: 'हिन्दी'),
    SupportedLanguage(code: 'es', name: 'Spanish',  nativeName: 'Español'),
    SupportedLanguage(code: 'fr', name: 'French',   nativeName: 'Français'),
    SupportedLanguage(code: 'de', name: 'German',   nativeName: 'Deutsch'),
    SupportedLanguage(code: 'pt', name: 'Portuguese', nativeName: 'Português'),
    SupportedLanguage(code: 'ja', name: 'Japanese', nativeName: '日本語'),
    SupportedLanguage(code: 'zh', name: 'Chinese',  nativeName: '中文'),
    SupportedLanguage(code: 'ar', name: 'Arabic',   nativeName: 'العربية'),
  ];

  static String nameForCode(String code) {
    return all.where((l) => l.code == code).firstOrNull?.name ?? code;
  }
}
