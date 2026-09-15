class AppConfig {
  static const appName = 'Unstuck';
  static const appVersion = '1.0.0';
  static const appBuild = '1';

  static const defaultThemeMode = 'dark';

  static const supabaseUrlKey = 'SUPABASE_URL';
  static const supabaseAnonKey = 'SUPABASE_ANON_KEY';
  static const geminiApiKey = 'GEMINI_API_KEY';

  static String get environmentName => 'development';
}
