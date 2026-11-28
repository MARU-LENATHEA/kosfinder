import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/owner_dashboard_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _StubAuthRepo implements AuthRepository {
  _StubAuthRepo(this.profile);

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

class _StubOwnerKosRepo implements KosCrudRepository {
  _StubOwnerKosRepo(List<Kos> items) : _items = List<Kos>.from(items);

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

Kos _kos({required String id, required String ownerId, required String name}) {
  return Kos(
    id: id,
    ownerId: ownerId,
    name: name,
    area: 'Kampus Tengah',
    address: 'Jl. Kampus $id',
    category: 'Putri',
    pricePerMonth: 800000,
    availableRooms: 2,
    facilities: const ['WiFi'],
    description: '',
    whatsappNumber: '081234567890',
    gmapsUrl: 'https://maps.google.com',
    photoUrl: '',
  );
}

Future<void> _pumpOwnerDashboard(
  WidgetTester tester, {
  required List<Kos> items,
  _StubOwnerKosRepo? customRepo,
}) async {
  final authRepo = _StubAuthRepo(
    const UserProfile(
      id: 'owner-A',
      name: 'Pemilik A',
      whatsappNumber: '081234567890',
      role: 'owner',
    ),
  );
  final kosRepo = customRepo ?? _StubOwnerKosRepo(items);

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
}

void main() {
  testWidgets('US06-AC3: OwnerDashboardScreen hanya menampilkan kos milik pemilik yang login', (
    WidgetTester tester,
  ) async {
    await _pumpOwnerDashboard(
      tester,
      items: [
        _kos(id: '1', ownerId: 'owner-A', name: 'Kos Milik A'),
        _kos(id: '2', ownerId: 'owner-B', name: 'Kos Milik B'),
      ],
    );

    expect(find.text('Kos Milik A'), findsOneWidget);
    expect(find.text('Kos Milik B'), findsNothing);
  });

  testWidgets('US06-AC2: menampilkan status kosong dan tombol Tambah Kos Pertama jika belum punya kos', (
    WidgetTester tester,
  ) async {
    await _pumpOwnerDashboard(
      tester,
      items: [_kos(id: '2', ownerId: 'owner-B', name: 'Kos Milik B')],
    );

    expect(find.text('Anda belum memiliki daftar kos'), findsOneWidget);
    expect(find.text('Tambah Kos Pertama'), findsOneWidget);
  });

  testWidgets('US06-AC1: konfirmasi hapus menghapus kos milik sendiri', (
    WidgetTester tester,
  ) async {
    await _pumpOwnerDashboard(
      tester,
      items: [_kos(id: '1', ownerId: 'owner-A', name: 'Kos Milik A')],
    );

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus Kos?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Kos berhasil dihapus.'), findsOneWidget);
    expect(find.text('Kos Milik A'), findsNothing);
    expect(find.text('Anda belum memiliki daftar kos'), findsOneWidget);
  });

  testWidgets('US06-AC3: gagal hapus karena penolakan RLS menampilkan SnackBar error', (
    WidgetTester tester,
  ) async {
    final repo = _StubOwnerKosRepo([
      _kos(id: '1', ownerId: 'owner-A', name: 'Kos Milik A'),
    ])..deleteError = const PostgrestException(message: 'RLS', code: '42501');

    await _pumpOwnerDashboard(tester, items: const [], customRepo: repo);

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Anda tidak memiliki izin untuk mengubah atau menghapus kos ini.',
      ),
      findsOneWidget,
    );
    expect(find.text('Kos Milik A'), findsOneWidget);
  });
}
