import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _InMemoryKosCrudRepository implements KosCrudRepository {
  _InMemoryKosCrudRepository({List<Kos> initialItems = const []})
    : _store = List<Kos>.from(initialItems);

  final List<Kos> _store;
  Object? errorToThrow;
  String? lastUploadedFileName;
  List<Kos> cached = [];

  @override
  Future<List<Kos>> fetchKosList() async => List<Kos>.from(_store);

  @override
  Future<List<Kos>> getCachedKosList() async => cached;

  @override
  Future<void> cacheKosList(List<Kos> items) async {
    cached = List<Kos>.from(items);
  }

  @override
  Future<String> uploadPhoto({
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    lastUploadedFileName = fileName;
    return 'https://example.supabase.co/storage/v1/object/public/kos-photos/owner-1/$fileName';
  }

  @override
  Future<Kos> createKos(KosInput input) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    final created = Kos(
      id: 'kos-new',
      ownerId: 'owner-1',
      name: input.name,
      area: input.area,
      address: input.address,
      category: input.category,
      pricePerMonth: input.pricePerMonth,
      availableRooms: input.availableRooms,
      facilities: input.facilities,
      description: input.description,
      whatsappNumber: input.whatsappNumber,
      gmapsUrl: input.gmapsUrl,
      photoUrl: input.photoUrl,
    );
    _store.insert(0, created);
    return created;
  }

  @override
  Future<Kos> updateKos({required String id, required KosInput input}) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    final index = _store.indexWhere((item) => item.id == id);
    final updated = Kos(
      id: id,
      ownerId: _store[index].ownerId,
      name: input.name,
      area: input.area,
      address: input.address,
      category: input.category,
      pricePerMonth: input.pricePerMonth,
      availableRooms: input.availableRooms,
      facilities: input.facilities,
      description: input.description,
      whatsappNumber: input.whatsappNumber,
      gmapsUrl: input.gmapsUrl,
      photoUrl: input.photoUrl,
    );
    _store[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteKos(String id) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    _store.removeWhere((item) => item.id == id);
  }
}

Kos _kos({required String id, required String ownerId}) {
  return Kos(
    id: id,
    ownerId: ownerId,
    name: 'Kos $id',
    area: 'Kampus Tengah',
    address: 'Jl. Pendidikan $id',
    category: 'Putri',
    pricePerMonth: 800000,
    availableRooms: 3,
    facilities: const ['WiFi'],
    description: 'Bersih',
    whatsappNumber: '081234567890',
    gmapsUrl: 'https://maps.google.com',
    photoUrl: 'https://example.com/$id.jpg',
  );
}

KosInput _sampleInput({String name = 'Kos Baru', int availableRooms = 2}) {
  return KosInput(
    name: name,
    area: 'Kampus Tengah',
    address: 'Jl. Baru No. 1',
    category: 'Campur',
    pricePerMonth: 900000,
    availableRooms: availableRooms,
    facilities: const ['WiFi', 'AC'],
    description: 'Nyaman',
    whatsappNumber: '081234567890',
    gmapsUrl: 'https://maps.google.com',
    photoUrl: 'https://example.com/baru.jpg',
  );
}

void main() {
  test('US05-AC1: uploadKosPhoto dan createKos menambah kos dan memperbarui cache', () async {
    final repo = _InMemoryKosCrudRepository();
    final provider = KosProvider(repo);

    final photoUrl = await provider.uploadKosPhoto(
      bytes: Uint8List.fromList([1, 2, 3]),
      fileName: 'foto.jpg',
    );
    expect(photoUrl, contains('foto.jpg'));

    final created = await provider.createKos(_sampleInput());
    expect(created, isNotNull);
    expect(provider.allItems.length, 1);
    expect(repo.cached.length, 1);
    expect(provider.actionError, isNull);
  });

  test('US05-AC2: koneksi gagal saat upload/simpan mengatur actionError tanpa mengubah daftar', () async {
    final repo = _InMemoryKosCrudRepository(
      initialItems: [_kos(id: '1', ownerId: 'owner-1')],
    );
    final provider = KosProvider(repo);
    await provider.loadKos();

    repo.errorToThrow = Exception('Timeout');
    final photoUrl = await provider.uploadKosPhoto(
      bytes: Uint8List.fromList([1]),
      fileName: 'a.jpg',
    );
    expect(photoUrl, isNull);
    expect(
      provider.actionError,
      'Gagal terhubung ke server. Periksa koneksi internet Anda.',
    );

    final created = await provider.createKos(_sampleInput());
    expect(created, isNull);
    expect(provider.allItems.length, 1);
  });

  test('US06-AC1 & US07-AC1: updateKos dan deleteKos memperbarui daftar dan cache', () async {
    final repo = _InMemoryKosCrudRepository(
      initialItems: [
        _kos(id: '1', ownerId: 'owner-1'),
        _kos(id: '2', ownerId: 'owner-2'),
      ],
    );
    final provider = KosProvider(repo);
    await provider.loadKos();

    expect(provider.itemsByOwner('owner-1').length, 1);

    final updated = await provider.updateKos(
      id: '1',
      input: _sampleInput(name: 'Kos 1 Revisi', availableRooms: 0),
    );
    expect(updated?.name, 'Kos 1 Revisi');
    expect(updated?.isFull, isTrue);

    final deleted = await provider.deleteKos('2');
    expect(deleted, isTrue);
    expect(provider.allItems.map((e) => e.id).toList(), ['1']);
    expect(repo.cached.length, 1);
  });

  test('US06-AC3 & US07-AC2: penolakan RLS (42501) menjaga data kos orang lain tidak berubah', () async {
    final repo = _InMemoryKosCrudRepository(
      initialItems: [_kos(id: 'kos-A', ownerId: 'owner-A')],
    );
    final provider = KosProvider(repo);
    await provider.loadKos();

    repo.errorToThrow = const PostgrestException(
      message: 'new row violates row-level security policy',
      code: '42501',
    );

    final updated = await provider.updateKos(
      id: 'kos-A',
      input: _sampleInput(name: 'Dibajak'),
    );
    expect(updated, isNull);
    expect(
      provider.actionError,
      'Anda tidak memiliki izin untuk mengubah atau menghapus kos ini.',
    );
    expect(provider.allItems.first.name, 'Kos kos-A');

    final deleted = await provider.deleteKos('kos-A');
    expect(deleted, isFalse);
    expect(provider.allItems.length, 1);
  });
}
