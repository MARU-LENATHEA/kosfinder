import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:kosfinder/screens/owner_dashboard_screen.dart';
import 'package:provider/provider.dart';

class _RoomStubAuthRepo implements AuthRepository {
  @override
  Future<UserProfile?> getCurrentProfile() async => const UserProfile(
    id: 'owner-1',
    name: 'Pemilik Kos',
    whatsappNumber: '081234567890',
    role: 'owner',
  );

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<UserProfile> signUp({
    required String name,
    required String whatsappNumber,
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<void> signOut() async {}
}

class _RoomStubKosRepo implements KosCrudRepository {
  _RoomStubKosRepo(List<Kos> items) : _store = List<Kos>.from(items);

  final List<Kos> _store;
  Object? errorToThrow;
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
  }) async => '';

  @override
  Future<Kos> createKos(KosInput input) async => throw UnimplementedError();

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
  Future<void> deleteKos(String id) async {}
}

Kos _sampleKos({int availableRooms = 2}) {
  return Kos(
    id: '1',
    ownerId: 'owner-1',
    name: 'Kos Kenanga',
    area: 'Kampus Tengah',
    address: 'Jl. Kenanga No. 3',
    category: 'Putri',
    pricePerMonth: 850000,
    availableRooms: availableRooms,
    facilities: const ['WiFi', 'AC'],
    description: 'Nyaman',
    whatsappNumber: '081234567890',
    gmapsUrl: 'https://maps.google.com',
    photoUrl: '',
  );
}

void main() {
  test('US06-AC1: updateAvailableRooms menolak angka negatif dan memperbarui stok + cache', () async {
    final repo = _RoomStubKosRepo([_sampleKos(availableRooms: 1)]);
    final provider = KosProvider(repo);
    await provider.loadKos();

    final invalid = await provider.updateAvailableRooms(
      kos: provider.allItems.first,
      availableRooms: -1,
    );
    expect(invalid, isNull);
    expect(provider.actionError, 'Jumlah kamar tersedia tidak boleh negatif.');

    final updated = await provider.updateAvailableRooms(
      kos: provider.allItems.first,
      availableRooms: 0,
    );
    expect(updated?.availableRooms, 0);
    expect(updated?.isFull, isTrue);
    expect(repo.cached.first.isFull, isTrue);
  });

  testWidgets('US06-AC1, US01-AC1, US03-AC2: ubah kamar ke 0 di OwnerDashboardScreen menyinkronkan status Penuh ke HomeScreen dan KosDetailScreen', (
    WidgetTester tester,
  ) async {
    final authProvider = AuthProvider(_RoomStubAuthRepo());
    await authProvider.restoreSession();

    final kosRepo = _RoomStubKosRepo([_sampleKos(availableRooms: 1)]);
    final kosProvider = KosProvider(kosRepo);
    await kosProvider.loadKos();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Column(
              children: [
                const Expanded(child: OwnerDashboardScreen()),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HomeScreen(autoLoad: false),
                      ),
                    );
                  },
                  child: const Text('Lihat Beranda'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tersedia 1 kamar'), findsOneWidget);

    await tester.tap(find.byTooltip('Tambah kamar Kos Kenanga'));
    await tester.pumpAndSettle();
    expect(find.text('Tersedia 2 kamar'), findsOneWidget);

    await tester.tap(find.text('Set Penuh'));
    await tester.pumpAndSettle();
    expect(find.text('Penuh'), findsOneWidget);

    await tester.tap(find.text('Lihat Beranda'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);

    await tester.tap(find.text('Kos Kenanga'));
    await tester.pumpAndSettle();
    expect(find.byType(KosDetailScreen), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);
  });

  testWidgets('menampilkan SnackBar error jika update kamar gagal karena koneksi', (
    WidgetTester tester,
  ) async {
    final authProvider = AuthProvider(_RoomStubAuthRepo());
    await authProvider.restoreSession();

    final kosRepo = _RoomStubKosRepo([_sampleKos(availableRooms: 2)])
      ..errorToThrow = Exception('Offline');
    final kosProvider = KosProvider(kosRepo);
    await kosProvider.loadKos();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
        ],
        child: const MaterialApp(home: OwnerDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Kurangi kamar Kos Kenanga'));
    await tester.pumpAndSettle();

    expect(
      find.text('Gagal terhubung ke server. Periksa koneksi internet Anda.'),
      findsOneWidget,
    );
    expect(find.text('Tersedia 2 kamar'), findsOneWidget);
  });
}
