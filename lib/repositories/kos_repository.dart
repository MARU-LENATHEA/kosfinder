import 'dart:convert';
import 'dart:typed_data';

import 'package:kosfinder/config/supabase_config.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Payload input untuk menambah atau memperbarui data kos.
class KosInput {
  const KosInput({
    required this.name,
    required this.area,
    required this.address,
    required this.category,
    required this.pricePerMonth,
    required this.availableRooms,
    required this.facilities,
    required this.description,
    required this.whatsappNumber,
    required this.gmapsUrl,
    required this.photoUrl,
  });

  final String name;
  final String area;
  final String address;
  final String category;
  final int pricePerMonth;
  final int availableRooms;
  final List<String> facilities;
  final String description;
  final String whatsappNumber;
  final String gmapsUrl;
  final String photoUrl;

  Map<String, dynamic> toPayload() {
    return {
      'name': name.trim(),
      'area': area.trim(),
      'address': address.trim(),
      'category': category.trim(),
      'price_per_month': pricePerMonth,
      'available_rooms': availableRooms,
      'facilities': facilities,
      'description': description.trim(),
      'whatsapp_number': whatsappNumber.trim(),
      'gmaps_url': gmapsUrl.trim(),
      'photo_url': photoUrl.trim(),
    };
  }
}

/// Kontrak akses data kos beserta cache lokal untuk mode offline.
abstract class KosRepository {
  Future<List<Kos>> fetchKosList();

  Future<List<Kos>> getCachedKosList();

  Future<void> cacheKosList(List<Kos> items);
}

/// Kontrak tambahan untuk operasi tulis dan unggah foto kos.
abstract class KosCrudRepository implements KosRepository {
  Future<String> uploadPhoto({
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  });

  Future<Kos> createKos(KosInput input);

  Future<Kos> updateKos({required String id, required KosInput input});

  Future<void> deleteKos(String id);
}

/// Implementasi [KosCrudRepository] menggunakan Supabase dan SharedPreferences.
class SupabaseKosRepository implements KosCrudRepository {
  SupabaseKosRepository({
    this.clientProvider,
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String cacheKey = 'cached_kos_list';
  static const String photoBucket = 'kos-photos';

  final SupabaseClient Function()? clientProvider;
  final Future<SharedPreferences> Function() _prefsProvider;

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

  String _requireUserId(SupabaseClient client) {
    final userId = client.auth.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw const AuthException('Sesi login tidak ditemukan. Silakan masuk kembali.');
    }
    return userId;
  }

  @override
  Future<List<Kos>> fetchKosList() async {
    final client = _resolveClient();
    final rows = await client
        .from('kos')
        .select()
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .map((row) => Kos.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  @override
  Future<String> uploadPhoto({
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    final client = _resolveClient();
    final userId = _requireUserId(client);
    final sanitizedName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final storagePath =
        '$userId/${DateTime.now().millisecondsSinceEpoch}_$sanitizedName';

    await client.storage.from(photoBucket).uploadBinary(
      storagePath,
      bytes,
      fileOptions: FileOptions(
        contentType: contentType ?? 'image/jpeg',
        upsert: false,
      ),
    );
    return client.storage.from(photoBucket).getPublicUrl(storagePath);
  }

  @override
  Future<Kos> createKos(KosInput input) async {
    final client = _resolveClient();
    final userId = _requireUserId(client);
    final row = await client
        .from('kos')
        .insert({'owner_id': userId, ...input.toPayload()})
        .select()
        .single();
    return Kos.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<Kos> updateKos({required String id, required KosInput input}) async {
    final client = _resolveClient();
    _requireUserId(client);
    final rows = await client
        .from('kos')
        .update(input.toPayload())
        .eq('id', id)
        .select();
    final list = rows as List<dynamic>;
    if (list.isEmpty) {
      throw const PostgrestException(
        message: 'Akses ditolak atau data kos tidak ditemukan.',
        code: '42501',
      );
    }
    return Kos.fromJson(Map<String, dynamic>.from(list.first as Map));
  }

  @override
  Future<void> deleteKos(String id) async {
    final client = _resolveClient();
    _requireUserId(client);
    final rows = await client.from('kos').delete().eq('id', id).select();
    if ((rows as List<dynamic>).isEmpty) {
      throw const PostgrestException(
        message: 'Akses ditolak atau data kos tidak ditemukan.',
        code: '42501',
      );
    }
  }

  @override
  Future<List<Kos>> getCachedKosList() async {
    try {
      final prefs = await _prefsProvider();
      final raw = prefs.getString(cacheKey);
      if (raw == null || raw.isEmpty) {
        return [];
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return [];
      }
      return decoded
          .map((item) => Kos.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> cacheKosList(List<Kos> items) async {
    try {
      final prefs = await _prefsProvider();
      final payload = jsonEncode(items.map((item) => item.toJson()).toList());
      await prefs.setString(cacheKey, payload);
    } catch (_) {
      // Kegagalan menulis cache lokal tidak boleh memutus tampilan utama.
    }
  }
}
