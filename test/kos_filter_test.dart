import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _FilterStubKosRepository implements KosRepository {
  _FilterStubKosRepository(this._items);

  final List<Kos> _items;

  @override
  Future<List<Kos>> fetchKosList() async => _items;

  @override
  Future<List<Kos>> getCachedKosList() async => const [];

  @override
  Future<void> cacheKosList(List<Kos> items) async {}
}

Kos _kos({
  required String id,
  required String area,
  required String category,
  required int price,
  required List<String> facilities,
}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    name: 'Kos $id',
    area: area,
    address: 'Jl. Contoh $id',
    category: category,
    pricePerMonth: price,
    availableRooms: 2,
    facilities: facilities,
    description: '',
    whatsappNumber: '628123456789',
    gmapsUrl: 'https://maps.google.com',
    photoUrl: '',
  );
}

Future<KosProvider> _loadedProvider() async {
  final repo = _FilterStubKosRepository([
    _kos(
      id: '1',
      area: 'Kampus Tengah',
      category: 'Putri',
      price: 750000,
      facilities: const ['WiFi', 'AC', 'Parkir'],
    ),
    _kos(
      id: '2',
      area: 'Kampus Jinengdalem',
      category: 'Putra',
      price: 550000,
      facilities: const ['WiFi', 'Parkir'],
    ),
    _kos(
      id: '3',
      area: 'Kampus Tengah',
      category: 'Campur',
      price: 1200000,
      facilities: const ['WiFi', 'AC', 'Kamar Mandi Dalam'],
    ),
  ]);
  final provider = KosProvider(repo);
  await provider.loadKos();
  return provider;
}

void main() {
  test('US02-AC1: pencarian area bersifat case-insensitive dan parsial', () async {
    final provider = await _loadedProvider();

    provider.setAreaQuery('  tengah ');

    expect(provider.hasActiveFilter, isTrue);
    expect(provider.items.map((k) => k.id).toList(), ['1', '3']);
  });

  test('US02-AC1: filter kombinasi area, harga, kategori, dan fasilitas', () async {
    final provider = await _loadedProvider();

    provider.applyFilters(
      areaQuery: 'Kampus',
      minPrice: 600000,
      maxPrice: 1000000,
      category: 'Putri',
      facilities: const {'WiFi', 'AC'},
    );

    expect(provider.items.map((k) => k.id).toList(), ['1']);
    expect(provider.isFilteredEmpty, isFalse);
  });

  test('US02-AC1: toggleFacility menambah dan menghapus filter fasilitas', () async {
    final provider = await _loadedProvider();

    provider.toggleFacility('AC');
    expect(provider.items.map((k) => k.id).toList(), ['1', '3']);

    provider.toggleFacility('Kamar Mandi Dalam');
    expect(provider.items.map((k) => k.id).toList(), ['3']);

    provider.toggleFacility('ac');
    expect(provider.items.map((k) => k.id).toList(), ['3']);
  });

  test('US02-AC2: hasil filter kosong menandai isFilteredEmpty dan reset memulihkan daftar', () async {
    final provider = await _loadedProvider();

    provider.setAreaQuery('Area Tidak Ada');
    expect(provider.items, isEmpty);
    expect(provider.allItems.length, 3);
    expect(provider.isFilteredEmpty, isTrue);

    provider.resetFilters();
    expect(provider.hasActiveFilter, isFalse);
    expect(provider.isFilteredEmpty, isFalse);
    expect(provider.items.length, 3);
  });

  test('availableFacilities mengumpulkan daftar fasilitas unik secara terurut', () async {
    final provider = await _loadedProvider();

    expect(
      provider.availableFacilities,
      ['AC', 'Kamar Mandi Dalam', 'Parkir', 'WiFi'],
    );
  });
}
