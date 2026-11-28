import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeKosRepository implements KosRepository {
  _FakeKosRepository({
    this.remoteItems = const [],
    this.cachedItems = const [],
    this.errorToThrow,
  });

  final List<Kos> remoteItems;
  List<Kos> cachedItems;
  final Object? errorToThrow;
  int cacheWriteCount = 0;

  @override
  Future<List<Kos>> fetchKosList() async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return remoteItems;
  }

  @override
  Future<List<Kos>> getCachedKosList() async => cachedItems;

  @override
  Future<void> cacheKosList(List<Kos> items) async {
    cacheWriteCount++;
    cachedItems = items;
  }
}

Kos _sampleKos({required String id, int availableRooms = 2}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    name: 'Kos Melati $id',
    area: 'Sekitar Kampus',
    address: 'Jl. Merdeka No. 1',
    category: 'Putri',
    pricePerMonth: 750000,
    availableRooms: availableRooms,
    facilities: const ['WiFi', 'AC'],
    description: 'Nyaman dan bersih',
    whatsappNumber: '628123456789',
    gmapsUrl: 'https://maps.google.com/?q=-8.1,115.1',
    photoUrl: 'https://example.com/kos.jpg',
  );
}

void main() {
  test('Kos.fromJson dan toJson menjaga data serta status isFull', () {
    final original = _sampleKos(id: '1', availableRooms: 0);
    final restored = Kos.fromJson(original.toJson());

    expect(restored.id, '1');
    expect(restored.pricePerMonth, 750000);
    expect(restored.availableRooms, 0);
    expect(restored.isFull, isTrue);
    expect(restored.facilities, ['WiFi', 'AC']);
  });

  test('US01-AC1: loadKos online menampilkan data dan menyimpan ke cache', () async {
    final repo = _FakeKosRepository(
      remoteItems: [
        _sampleKos(id: '1', availableRooms: 3),
        _sampleKos(id: '2', availableRooms: 0),
      ],
    );
    final provider = KosProvider(repo);

    await provider.loadKos();

    expect(provider.isLoading, isFalse);
    expect(provider.isOffline, isFalse);
    expect(provider.errorMessage, isNull);
    expect(provider.items.length, 2);
    expect(provider.items[1].isFull, isTrue);
    expect(repo.cacheWriteCount, 1);
    expect(repo.cachedItems.length, 2);
  });

  test('US01-AC2: loadKos mengembalikan list kosong tanpa error jika data kosong', () async {
    final repo = _FakeKosRepository(remoteItems: const []);
    final provider = KosProvider(repo);

    await provider.loadKos();

    expect(provider.isOffline, isFalse);
    expect(provider.errorMessage, isNull);
    expect(provider.items, isEmpty);
  });

  test('US01-AC3: saat fetch gagal dan cache tersedia, tampil data cache + mode offline', () async {
    final repo = _FakeKosRepository(
      errorToThrow: Exception('Network error'),
      cachedItems: [_sampleKos(id: 'cache-1')],
    );
    final provider = KosProvider(repo);

    await provider.loadKos();

    expect(provider.isOffline, isTrue);
    expect(provider.errorMessage, isNull);
    expect(provider.items.length, 1);
    expect(provider.items.first.id, 'cache-1');
  });

  test('US01-AC3: saat fetch gagal dan cache kosong, tampil error koneksi', () async {
    final repo = _FakeKosRepository(
      errorToThrow: Exception('Network error'),
      cachedItems: const [],
    );
    final provider = KosProvider(repo);

    await provider.loadKos();

    expect(provider.isOffline, isTrue);
    expect(provider.items, isEmpty);
    expect(
      provider.errorMessage,
      'Gagal terhubung ke server. Periksa koneksi internet Anda.',
    );
  });

  test('saat konfigurasi Supabase belum diisi, tampil pesan StateError yang jelas', () async {
    final repo = _FakeKosRepository(
      errorToThrow: StateError('Konfigurasi Supabase belum diisi.'),
      cachedItems: const [],
    );
    final provider = KosProvider(repo);

    await provider.loadKos();

    expect(provider.isOffline, isFalse);
    expect(provider.items, isEmpty);
    expect(provider.errorMessage, 'Konfigurasi Supabase belum diisi.');
  });

  test('saat server mengembalikan PostgrestException, tampil pesan error Supabase', () async {
    final repo = _FakeKosRepository(
      errorToThrow: const PostgrestException(message: 'relation "public.kos" does not exist'),
      cachedItems: const [],
    );
    final provider = KosProvider(repo);

    await provider.loadKos();

    expect(provider.isOffline, isFalse);
    expect(provider.items, isEmpty);
    expect(
      provider.errorMessage,
      'Gagal memuat data dari Supabase: relation "public.kos" does not exist',
    );
  });

  test('SupabaseKosRepository menyimpan dan membaca cache SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = SupabaseKosRepository();
    final items = [_sampleKos(id: 'pref-1')];

    await repo.cacheKosList(items);
    final cached = await repo.getCachedKosList();

    expect(cached.length, 1);
    expect(cached.first.id, 'pref-1');
    expect(cached.first.name, 'Kos Melati pref-1');
  });
}
