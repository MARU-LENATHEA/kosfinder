import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/admin_dashboard_screen.dart';
import 'package:provider/provider.dart';

class _AdminStubAuthRepo implements AuthRepository {
  _AdminStubAuthRepo(this.profile);

  UserProfile? profile;

  @override
  Future<UserProfile?> getCurrentProfile() async => profile;

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async => profile!;

  @override
  Future<UserProfile> signUp({
    required String name,
    required String whatsappNumber,
    required String email,
    required String password,
  }) async => profile!;

  @override
  Future<void> signOut() async {
    profile = null;
  }
}

class _AdminStubKosRepo implements KosCrudRepository {
  _AdminStubKosRepo(List<Kos> items) : _items = List<Kos>.from(items);

  final List<Kos> _items;
  Object? deleteError;

  @override
  Future<List<Kos>> fetchKosList() async => List<Kos>.from(_items);

  @override
  Future<List<Kos>> getCachedKosList() async => const [];

  @override
  Future<void> cacheKosList(List<Kos> items) async {}

  @override
  Future<String> uploadPhoto({
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async => '';

  @override
  Future<Kos> createKos(KosInput input) async => throw UnimplementedError();

  @override
  Future<Kos> updateKos({required String id, required KosInput input}) async =>
      throw UnimplementedError();

  @override
  Future<void> deleteKos(String id) async {
    if (deleteError != null) {
      throw deleteError!;
    }
    _items.removeWhere((item) => item.id == id);
  }
}

Kos _kos(String id, String name) {
  return Kos(
    id: id,
    ownerId: 'owner-$id',
    name: name,
    area: 'Kampus',
    address: 'Jl. $id',
    category: 'Campur',
    pricePerMonth: 800000,
    availableRooms: 2,
    facilities: const ['WiFi'],
    description: '',
    whatsappNumber: '081234567890',
    gmapsUrl: 'https://maps.google.com',
    photoUrl: '',
  );
}

Future<void> _pumpAdminDashboard(
  WidgetTester tester, {
  required UserProfile profile,
  required _AdminStubKosRepo kosRepo,
}) async {
  final authProvider = AuthProvider(_AdminStubAuthRepo(profile));
  await authProvider.restoreSession();

  final kosProvider = KosProvider(kosRepo);
  await kosProvider.loadKos();

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
      ],
      child: const MaterialApp(home: AdminDashboardScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

UserProfile _adminProfile() => const UserProfile(
  id: 'admin-1',
  name: 'Admin Utama',
  whatsappNumber: '081111111111',
  role: 'admin',
);

UserProfile _ownerProfile() => const UserProfile(
  id: 'owner-1',
  name: 'Pemilik Biasa',
  whatsappNumber: '081234567890',
  role: 'owner',
);

void main() {
  testWidgets('US07-AC1: Admin melihat seluruh kos dan menghapus kos bermasalah dengan konfirmasi', (
    WidgetTester tester,
  ) async {
    final repo = _AdminStubKosRepo([
      _kos('1', 'Kos Valid'),
      _kos('2', 'Kos Spam'),
    ]);

    await _pumpAdminDashboard(
      tester,
      profile: _adminProfile(),
      kosRepo: repo,
    );

    expect(find.text('Kos Valid'), findsOneWidget);
    expect(find.text('Kos Spam'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus Kos Spam'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus Kos Bermasalah?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Kos berhasil dihapus oleh Admin.'), findsOneWidget);
    expect(find.text('Kos Spam'), findsNothing);
    expect(find.text('Kos Valid'), findsOneWidget);
  });

  testWidgets('US07-AC2: non-Admin ditolak mengakses panel moderasi AdminDashboardScreen', (
    WidgetTester tester,
  ) async {
    final repo = _AdminStubKosRepo([_kos('1', 'Kos Valid')]);

    await _pumpAdminDashboard(
      tester,
      profile: _ownerProfile(),
      kosRepo: repo,
    );

    expect(
      find.text('Akses ditolak: halaman ini hanya untuk Admin.'),
      findsOneWidget,
    );
    expect(find.text('Kos Valid'), findsNothing);
  });

  testWidgets('US07-AC2: koneksi gagal saat Admin menghapus kos menampilkan error tanpa mengubah data', (
    WidgetTester tester,
  ) async {
    final repo = _AdminStubKosRepo([_kos('1', 'Kos Bermasalah')])
      ..deleteError = Exception('Network error');

    await _pumpAdminDashboard(
      tester,
      profile: _adminProfile(),
      kosRepo: repo,
    );

    await tester.tap(find.byTooltip('Hapus Kos Bermasalah'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(
      find.text('Gagal terhubung ke server. Periksa koneksi internet Anda.'),
      findsOneWidget,
    );
    expect(find.text('Kos Bermasalah'), findsOneWidget);
  });
}
