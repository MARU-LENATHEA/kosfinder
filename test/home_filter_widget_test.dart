import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:provider/provider.dart';

class _WidgetFilterStubRepo implements KosRepository {
  _WidgetFilterStubRepo(this._items);

  final List<Kos> _items;

  @override
  Future<List<Kos>> fetchKosList() async => _items;

  @override
  Future<List<Kos>> getCachedKosList() async => const [];

  @override
  Future<void> cacheKosList(List<Kos> items) async {}
}

Kos _sampleKos({
  required String id,
  required String name,
  required String area,
  required String category,
  required int price,
  required List<String> facilities,
}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    name: name,
    area: area,
    address: 'Jl. Kampus $id',
    category: category,
    pricePerMonth: price,
    availableRooms: 3,
    facilities: facilities,
    description: '',
    whatsappNumber: '628123456789',
    gmapsUrl: 'https://maps.google.com',
    photoUrl: '',
  );
}

Widget _buildTestHome() {
  final repo = _WidgetFilterStubRepo([
    _sampleKos(
      id: '1',
      name: 'Kos Anggrek',
      area: 'Kampus Tengah',
      category: 'Putri',
      price: 800000,
      facilities: const ['WiFi', 'AC'],
    ),
    _sampleKos(
      id: '2',
      name: 'Kos Bintang',
      area: 'Jinengdalem',
      category: 'Putra',
      price: 550000,
      facilities: const ['WiFi', 'Parkir'],
    ),
  ]);

  return ChangeNotifierProvider<KosProvider>(
    create: (_) => KosProvider(repo),
    child: const MaterialApp(home: HomeScreen()),
  );
}

void main() {
  testWidgets('US02-AC1: cari area, pilih kategori, dan filter harga + fasilitas menyaring daftar', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildTestHome());
    await tester.pumpAndSettle();

    expect(find.text('Kos Anggrek'), findsOneWidget);
    expect(find.text('Kos Bintang'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'tengah');
    await tester.pump();
    expect(find.text('Kos Anggrek'), findsOneWidget);
    expect(find.text('Kos Bintang'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Putri'));
    await tester.pump();
    expect(find.text('Kos Anggrek'), findsOneWidget);

    await tester.tap(find.text('Harga & Fasilitas'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('min_price_field')), '700000');
    await tester.enterText(find.byKey(const Key('max_price_field')), '900000');
    await tester.tap(find.widgetWithText(FilterChip, 'AC'));
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Anggrek'), findsOneWidget);
    expect(find.text('Filter (Aktif)'), findsOneWidget);
  });

  testWidgets('US02-AC2: hasil filter kosong tampil "Kos tidak ditemukan" dan tombol Reset filter memulihkan daftar', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildTestHome());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Area Tidak Ada');
    await tester.pump();

    expect(find.text('Kos tidak ditemukan'), findsOneWidget);
    expect(find.text('Reset filter'), findsOneWidget);

    await tester.tap(find.text('Reset filter'));
    await tester.pump();

    expect(find.text('Kos Anggrek'), findsOneWidget);
    expect(find.text('Kos Bintang'), findsOneWidget);
    expect(find.text('Kos tidak ditemukan'), findsNothing);
  });
}
