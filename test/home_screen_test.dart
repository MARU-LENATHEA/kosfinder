import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:provider/provider.dart';

class _StubKosRepository implements KosRepository {
  _StubKosRepository({
    this.remoteItems = const [],
    this.cachedItems = const [],
    this.shouldThrow = false,
  });

  final List<Kos> remoteItems;
  final List<Kos> cachedItems;
  final bool shouldThrow;

  @override
  Future<List<Kos>> fetchKosList() async {
    if (shouldThrow) {
      throw Exception('Offline');
    }
    return remoteItems;
  }

  @override
  Future<List<Kos>> getCachedKosList() async => cachedItems;

  @override
  Future<void> cacheKosList(List<Kos> items) async {}
}

Kos _sampleKos({required String id, required int rooms}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    name: 'Kos Harmoni $id',
    area: 'Kampus Tengah',
    address: 'Jl. Pendidikan No. 5',
    category: 'Campur',
    pricePerMonth: 850000,
    availableRooms: rooms,
    facilities: const ['WiFi'],
    description: 'Dekat kampus',
    whatsappNumber: '628123456789',
    gmapsUrl: 'https://maps.google.com',
    photoUrl: '',
  );
}

Widget _wrapWithProvider(KosRepository repo) {
  return ChangeNotifierProvider<KosProvider>(
    create: (_) => KosProvider(repo),
    child: const MaterialApp(home: HomeScreen()),
  );
}

void main() {
  test('formatRupiah memformat angka ribuan dengan titik', () {
    expect(HomeScreen.formatRupiah(750000), 'Rp 750.000');
    expect(HomeScreen.formatRupiah(1250000), 'Rp 1.250.000');
  });

  testWidgets('US01-AC1: HomeScreen menampilkan daftar kos dan label Penuh jika kamar 0', (
    WidgetTester tester,
  ) async {
    final repo = _StubKosRepository(
      remoteItems: [
        _sampleKos(id: '1', rooms: 4),
        _sampleKos(id: '2', rooms: 0),
      ],
    );

    await tester.pumpWidget(_wrapWithProvider(repo));
    await tester.pumpAndSettle();

    expect(find.text('Kos Harmoni 1'), findsOneWidget);
    expect(find.text('Tersedia 4 kamar'), findsOneWidget);
    expect(find.text('Kos Harmoni 2'), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);
    expect(find.text('Rp 850.000/bulan'), findsNWidgets(2));
  });

  testWidgets('US01-AC2: HomeScreen menampilkan status kosong saat data kos tidak ada', (
    WidgetTester tester,
  ) async {
    final repo = _StubKosRepository(remoteItems: const []);

    await tester.pumpWidget(_wrapWithProvider(repo));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada data kos'), findsOneWidget);
  });

  testWidgets('US01-AC3: HomeScreen menampilkan cache dan penanda offline saat fetch gagal', (
    WidgetTester tester,
  ) async {
    final repo = _StubKosRepository(
      shouldThrow: true,
      cachedItems: [_sampleKos(id: 'cache', rooms: 1)],
    );

    await tester.pumpWidget(_wrapWithProvider(repo));
    await tester.pumpAndSettle();

    expect(find.text('Mode offline: menampilkan data tersimpan'), findsOneWidget);
    expect(find.text('Kos Harmoni cache'), findsOneWidget);
  });

  testWidgets('US01-AC3: HomeScreen menampilkan pesan koneksi gagal dan tombol coba lagi jika cache kosong', (
    WidgetTester tester,
  ) async {
    final repo = _StubKosRepository(
      shouldThrow: true,
      cachedItems: const [],
    );

    await tester.pumpWidget(_wrapWithProvider(repo));
    await tester.pumpAndSettle();

    expect(
      find.text('Gagal terhubung ke server. Periksa koneksi internet Anda.'),
      findsOneWidget,
    );
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}
