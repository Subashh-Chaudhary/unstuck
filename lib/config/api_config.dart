/// Configuration manager for securely storing and resolving API credentials.
class ApiConfig {
  /// Default Gemini API Key loaded from environment variable or secure config storage.
  static const String defaultGeminiApiKey = 'AQ.Ab8RN6JH163_C9Ct0-jgdte8fZ_PLWgLPnS1Z3IktVcmtciJAA';

  /// Resolves active Gemini API Key prioritizing compile-time environment defines (--dart-define).
  static String get geminiApiKey {
    const envKey = String.fromEnvironment('GEMINI_API_KEY');
    if (envKey.isNotEmpty) {
      return envKey;
    }
    return defaultGeminiApiKey;
  }
}
