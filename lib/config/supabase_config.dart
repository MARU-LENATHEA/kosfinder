/// Konfigurasi koneksi Supabase yang dibaca dari `--dart-define`.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => hasValues(url: url, anonKey: anonKey);

  static bool hasValues({
    required String url,
    required String anonKey,
  }) {
    return url.trim().isNotEmpty && anonKey.trim().isNotEmpty;
  }
}
