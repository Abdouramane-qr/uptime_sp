class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const appRedirectUrl = String.fromEnvironment('APP_REDIRECT_URL');
  static const googleMapsApiKey =
      String.fromEnvironment('GOOGLE_MAPS_API_KEY');

  static void validate() {
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      throw StateError(
        'Missing SUPABASE_URL or SUPABASE_ANON_KEY. '
        'Pass them with --dart-define.',
      );
    }

    final normalizedUrl = supabaseUrl.toLowerCase();
    final normalizedKey = supabaseAnonKey.toLowerCase();
    final hasPlaceholderUrl =
        normalizedUrl.contains('your_project') ||
        normalizedUrl.contains('your-project') ||
        normalizedUrl.contains('example');
    final hasPlaceholderKey =
        normalizedKey.contains('your_supabase_anon_key') ||
        normalizedKey.contains('anon_key_here') ||
        normalizedKey.contains('example');

    if (hasPlaceholderUrl || hasPlaceholderKey) {
      throw StateError(
        'Invalid Supabase config: placeholder values detected. '
        'Update config/dart_define.local.json with your real project URL and anon key.',
      );
    }
  }
}
