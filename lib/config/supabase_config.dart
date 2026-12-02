/// Supabase connection settings, supplied at build or run time.
///
/// Pass them with `--dart-define-from-file=config/supabase.json`
/// or individual `--dart-define` flags. Never put the service role key here.
class SupabaseConfig {
  const SupabaseConfig._();

  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const publicWebOrigin = String.fromEnvironment('PUBLIC_WEB_ORIGIN');

  static bool get isConfigured {
    final projectUrl = url.trim();
    final key = anonKey.trim();
    if (projectUrl.isEmpty || key.isEmpty) return false;
    if (projectUrl.contains('YOUR_PROJECT')) return false;
    if (key.contains('YOUR_ANON') || key.contains('YOUR_PUBLISHABLE')) {
      return false;
    }
    return projectUrl.startsWith('https://');
  }

  /// Optional public address of the web app, used in invite links from a phone.
  static String? get webOrigin {
    final raw = publicWebOrigin.trim();
    if (raw.isEmpty || raw.contains('YOUR_')) return null;
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }
}
