import 'package:kosfinder/config/supabase_config.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Kontrak autentikasi Pemilik dan Admin serta pembacaan profil peran.
abstract class AuthRepository {
  Future<UserProfile?> getCurrentProfile();

  Future<UserProfile> signIn({
    required String email,
    required String password,
  });

  Future<UserProfile> signUp({
    required String name,
    required String whatsappNumber,
    required String email,
    required String password,
  });

  Future<void> signOut();
}

/// Implementasi [AuthRepository] menggunakan Supabase Auth dan tabel `profiles`.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({this.clientProvider});

  final SupabaseClient Function()? clientProvider;

  SupabaseClient _resolveClient() {
    if (clientProvider != null) {
      return clientProvider!();
    }
    if (!SupabaseConfig.isConfigured) {
      throw StateError(
        'Konfigurasi Supabase belum diisi. Jalankan aplikasi dengan '
        '--dart-define=SUPABASE_URL=... dan --dart-define=SUPABASE_ANON_KEY=...',
      );
    }
    try {
      return Supabase.instance.client;
    } catch (_) {
      throw StateError(
        'Inisialisasi Supabase gagal. Periksa nilai SUPABASE_URL dan SUPABASE_ANON_KEY.',
      );
    }
  }

  @override
  Future<UserProfile?> getCurrentProfile() async {
    if (clientProvider == null && !SupabaseConfig.isConfigured) {
      return null;
    }
    final client = _resolveClient();
    final user = client.auth.currentUser;
    if (user == null) {
      return null;
    }
    return _fetchProfileById(client, user.id);
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    final client = _resolveClient();
    final response = await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('Gagal masuk. Periksa email dan password Anda.');
    }

    final existing = await _fetchProfileById(client, user.id);
    if (existing != null) {
      return existing;
    }

    final meta = user.userMetadata ?? const <String, dynamic>{};
    final fallbackName = (meta['name'] ?? '').toString().trim();
    final fallbackWa = (meta['whatsapp_number'] ?? '').toString().trim();
    if (fallbackName.isNotEmpty && fallbackWa.isNotEmpty) {
      return _createOwnerProfile(
        client,
        userId: user.id,
        name: fallbackName,
        whatsappNumber: fallbackWa,
      );
    }

    throw StateError('Profil pengguna belum terdaftar di database.');
  }

  @override
  Future<UserProfile> signUp({
    required String name,
    required String whatsappNumber,
    required String email,
    required String password,
  }) async {
    final client = _resolveClient();
    final trimmedName = name.trim();
    final trimmedWa = whatsappNumber.trim();

    final response = await client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'name': trimmedName, 'whatsapp_number': trimmedWa},
    );

    final user = response.user;
    if (user == null) {
      throw const AuthException('Pendaftaran gagal. Silakan coba lagi.');
    }
    if (response.session == null) {
      throw const AuthException(
        'Pendaftaran berhasil. Periksa email Anda untuk konfirmasi sebelum masuk.',
      );
    }

    return _createOwnerProfile(
      client,
      userId: user.id,
      name: trimmedName,
      whatsappNumber: trimmedWa,
    );
  }

  @override
  Future<void> signOut() async {
    if (clientProvider == null && !SupabaseConfig.isConfigured) {
      return;
    }
    final client = _resolveClient();
    await client.auth.signOut();
  }

  Future<UserProfile?> _fetchProfileById(
    SupabaseClient client,
    String userId,
  ) async {
    final row = await client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (row == null) {
      return null;
    }
    return UserProfile.fromJson(Map<String, dynamic>.from(row));
  }

  Future<UserProfile> _createOwnerProfile(
    SupabaseClient client, {
    required String userId,
    required String name,
    required String whatsappNumber,
  }) async {
    final row = await client
        .from('profiles')
        .insert({
          'id': userId,
          'name': name,
          'whatsapp_number': whatsappNumber,
          'role': 'owner',
        })
        .select()
        .single();
    return UserProfile.fromJson(Map<String, dynamic>.from(row));
  }
}
