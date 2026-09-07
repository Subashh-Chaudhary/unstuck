import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Configuration manager for securely resolving API credentials at runtime.
/// Values are loaded dynamically from `.env` via `flutter_dotenv` (or compile-time `--dart-define` flags).
class ApiConfig {
  /// Google Gemini AI API key
  static String get geminiApiKey {
    if (dotenv.isInitialized) {
      final key = dotenv.env['GEMINI_API_KEY'];
      if (key != null && key.isNotEmpty) return key;
    }
    return const String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
  }

  /// Supabase project URL
  static String get supabaseUrl {
    if (dotenv.isInitialized) {
      final url = dotenv.env['SUPABASE_URL'];
      if (url != null && url.isNotEmpty) return url;
    }
    return const String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  }

  /// Supabase Anonymous / Publishable Key
  static String get supabaseAnonKey {
    if (dotenv.isInitialized) {
      final key = dotenv.env['SUPABASE_ANON_KEY'];
      if (key != null && key.isNotEmpty) return key;
    }
    return const String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');
  }

  /// Google OAuth Web Client ID for native Google Sign-In & Supabase token exchange
  static String get googleWebClientId {
    if (dotenv.isInitialized) {
      final id = dotenv.env['GOOGLE_WEB_CLIENT_ID'];
      if (id != null && id.isNotEmpty) return id;
    }
    return const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID', defaultValue: '');
  }
}
