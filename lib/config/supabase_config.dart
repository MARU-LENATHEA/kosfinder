/// Konfigurasi koneksi Supabase yang dibaca dari `--dart-define`.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static String get trimmedUrl => url.trim();
  static String get trimmedAnonKey => anonKey.trim();

  static bool get isConfigured => hasValues(url: url, anonKey: anonKey);

  static bool hasValues({
    required String url,
    required String anonKey,
  }) {
    final uri = Uri.tryParse(url.trim());
    final hasValidScheme =
        uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.host.isNotEmpty;
    return hasValidScheme && anonKey.trim().isNotEmpty;
  }
}
