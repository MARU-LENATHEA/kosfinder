import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
import 'package:kosfinder/screens/owner_dashboard_screen.dart';
import 'package:provider/provider.dart';

class _FormAuthRepo implements AuthRepository {
  @override
  Future<UserProfile?> getCurrentProfile() async => const UserProfile(
    id: 'owner-1',
    name: 'Pemilik Satu',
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

class _FormKosRepo implements KosCrudRepository {
  _FormKosRepo({List<Kos> initial = const []})
    : _store = List<Kos>.from(initial);

  final List<Kos> _store;
  Object? errorToThrow;
  bool uploaded = false;

  @override
  Future<List<Kos>> fetchKosList() async => List<Kos>.from(_store);

  @override
  Future<List<Kos>> getCachedKosList() async => const [];

  @override
  Future<void> cacheKosList(List<Kos> items) async {}

  @override
  Future<String> uploadPhoto({
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    uploaded = true;
    return 'https://example.supabase.co/storage/v1/object/public/kos-photos/owner-1/$fileName';
  }

  @override
  Future<Kos> createKos(KosInput input) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    final created = Kos(
      id: 'new-1',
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
    final updated = Kos(
      id: id,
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
    return updated;
  }

  @override
  Future<void> deleteKos(String id) async {}
}

Kos _existingKos() => const Kos(
  id: 'kos-1',
  ownerId: 'owner-1',
  name: 'Kos Lama',
  area: 'Kampus Tengah',
  address: 'Jl. Lama 1',
  category: 'Putri',
  pricePerMonth: 700000,
  availableRooms: 2,
  facilities: ['WiFi'],
  description: 'Tenang',
  whatsappNumber: '081234567890',
  gmapsUrl: 'https://maps.google.com/?q=-8.1,115.1',
  photoUrl: 'https://example.com/lama.jpg',
);

void main() {
  test('validasi form kos menolak input kosong, harga <= 0, dan URL tidak valid', () {
    expect(KosFormScreen.validateRequired('', 'Nama kos'), isNotNull);
    expect(KosFormScreen.validatePositiveInt('0', 'Harga'), isNotNull);
    expect(KosFormScreen.validatePositiveInt('800000', 'Harga'), isNull);
    expect(KosFormScreen.validateNonNegativeInt('-1', 'Kamar'), isNotNull);
    expect(KosFormScreen.validateNonNegativeInt('0', 'Kamar'), isNull);
    expect(KosFormScreen.validateGmapsUrl('bukan-link'), isNotNull);
    expect(
      KosFormScreen.validateGmapsUrl('https://maps.google.com/?q=1,2'),
      isNull,
    );
  });

  testWidgets('US05-AC2: submit form kosong membatalkan simpan dan tampil pesan validasi', (
    WidgetTester tester,
  ) async {
    final repo = _FormKosRepo();
    final provider = KosProvider(repo);

    await tester.pumpWidget(
      ChangeNotifierProvider<KosProvider>.value(
        value: provider,
        child: const MaterialApp(home: KosFormScreen()),
      ),
    );

    await tester.ensureVisible(find.text('Simpan Kos'));
    await tester.tap(find.text('Simpan Kos'));
    await tester.pump();

    expect(find.text('Foto kos wajib dipilih'), findsOneWidget);
    expect(find.text('Nama kos wajib diisi'), findsOneWidget);
    expect(provider.allItems, isEmpty);
  });

  testWidgets('US05-AC1: tambah kos dengan foto dan link Google Maps menyimpan ke repository', (
    WidgetTester tester,
  ) async {
    final repo = _FormKosRepo();
    final provider = KosProvider(repo);

    await tester.pumpWidget(
      ChangeNotifierProvider<KosProvider>.value(
        value: provider,
        child: MaterialApp(
          home: KosFormScreen(
            onPickPhoto: () async => PickedPhotoData(
              bytes: Uint8List.fromList([1, 2, 3]),
              fileName: 'kamar.jpg',
              contentType: 'image/jpeg',
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Pilih Foto Kos'));
    await tester.pump();

    await tester.enterText(find.byKey(const Key('kos_name_field')), 'Kos Melati');
    await tester.enterText(
      find.byKey(const Key('kos_area_field')),
      'Kampus Tengah',
    );
    await tester.enterText(
      find.byKey(const Key('kos_address_field')),
      'Jl. Melati No. 5',
    );
    await tester.enterText(find.byKey(const Key('kos_price_field')), '850000');
    await tester.enterText(find.byKey(const Key('kos_rooms_field')), '3');
    await tester.enterText(
      find.byKey(const Key('kos_wa_field')),
      '081234567890',
    );
    await tester.enterText(
      find.byKey(const Key('kos_gmaps_field')),
      'https://maps.google.com/?q=-8.1,115.1',
    );

    await tester.ensureVisible(find.text('Simpan Kos'));
    await tester.tap(find.text('Simpan Kos'));
    await tester.pumpAndSettle();

    expect(repo.uploaded, isTrue);
    expect(provider.allItems.length, 1);
    expect(provider.allItems.first.name, 'Kos Melati');
  });

  testWidgets('US05-AC2: koneksi gagal saat simpan menampilkan error tanpa menghilangkan input', (
    WidgetTester tester,
  ) async {
    final repo = _FormKosRepo()..errorToThrow = Exception('Offline');
    final provider = KosProvider(repo);

    await tester.pumpWidget(
      ChangeNotifierProvider<KosProvider>.value(
        value: provider,
        child: MaterialApp(
          home: KosFormScreen(
            onPickPhoto: () async => PickedPhotoData(
              bytes: Uint8List.fromList([1, 2, 3]),
              fileName: 'kamar.jpg',
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Pilih Foto Kos'));
    await tester.pump();

    await tester.enterText(find.byKey(const Key('kos_name_field')), 'Kos Gagal');
    await tester.enterText(find.byKey(const Key('kos_area_field')), 'Kampus');
    await tester.enterText(find.byKey(const Key('kos_address_field')), 'Jl. 1');
    await tester.enterText(find.byKey(const Key('kos_price_field')), '700000');
    await tester.enterText(find.byKey(const Key('kos_rooms_field')), '2');
    await tester.enterText(
      find.byKey(const Key('kos_wa_field')),
      '081234567890',
    );
    await tester.enterText(
      find.byKey(const Key('kos_gmaps_field')),
      'https://maps.google.com',
    );

    await tester.ensureVisible(find.text('Simpan Kos'));
    await tester.tap(find.text('Simpan Kos'));
    await tester.pumpAndSettle();

    expect(
      find.text('Gagal terhubung ke server. Periksa koneksi internet Anda.'),
      findsOneWidget,
    );
    expect(find.text('Kos Gagal'), findsOneWidget);
  });

  testWidgets('US06-AC1: OwnerDashboardScreen membuka KosFormScreen dan memperbarui kos', (
    WidgetTester tester,
  ) async {
    final authRepo = _FormAuthRepo();
    final kosRepo = _FormKosRepo(initial: [_existingKos()]);

    final authProvider = AuthProvider(authRepo);
    await authProvider.restoreSession();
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

    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();

    expect(find.byType(KosFormScreen), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('kos_name_field')),
      'Kos Baru Diubah',
    );
    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Baru Diubah'), findsOneWidget);
  });
}
