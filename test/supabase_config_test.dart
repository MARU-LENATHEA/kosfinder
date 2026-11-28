import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/config/supabase_config.dart';

void main() {
  test('hasValues mengembalikan false jika url atau anonKey kosong', () {
    expect(SupabaseConfig.hasValues(url: '', anonKey: 'abc'), isFalse);
    expect(
      SupabaseConfig.hasValues(url: 'https://example.supabase.co', anonKey: ' '),
      isFalse,
    );
  });

  test('hasValues mengembalikan true jika url dan anonKey terisi', () {
    expect(
      SupabaseConfig.hasValues(
        url: 'https://contoh-proyek.supabase.co',
        anonKey: 'contoh-anon-key-palsu',
      ),
      isTrue,
    );
  });
}
