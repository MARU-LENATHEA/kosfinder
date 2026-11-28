import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:provider/provider.dart';

class _DetailStubKosRepository implements KosRepository {
  _DetailStubKosRepository(this.items);

  final List<Kos> items;

  @override
  Future<List<Kos>> fetchKosList() async => items;

  @override
  Future<List<Kos>> getCachedKosList() async => const [];

  @override
  Future<void> cacheKosList(List<Kos> items) async {}
}

Kos _sampleKos({
  int availableRooms = 2,
  String whatsappNumber = '0812-3456-7890',
  String gmapsUrl = 'https://maps.google.com/?q=-8.1,115.1',
}) {
  return Kos(
    id: '1',
    ownerId: 'owner-1',
    name: 'Kos Mawar',
    area: 'Kampus Jinengdalem',
    address: 'Jl. Raya Jinengdalem No. 10',
    category: 'Putri',
    pricePerMonth: 900000,
    availableRooms: availableRooms,
    facilities: const ['WiFi', 'AC', 'Parkir'],
    description: 'Dekat kampus dan warung makan',
    whatsappNumber: whatsappNumber,
    gmapsUrl: gmapsUrl,
    photoUrl: '',
  );
}

void main() {
  test('buildWhatsAppUri menormalkan awalan 0 menjadi 62 dan hapus tanda baca', () {
    expect(
      KosDetailScreen.buildWhatsAppUri('0812-3456-7890').toString(),
      'https://wa.me/6281234567890',
    );
    expect(
      KosDetailScreen.buildWhatsAppUri('+62 812 9999 000').toString(),
      'https://wa.me/628129999000',
    );
    expect(KosDetailScreen.buildWhatsAppUri(''), isNull);
  });

  test('parseHttpUri hanya mengizinkan URL http dan https yang valid', () {
    expect(
      KosDetailScreen.parseHttpUri('https://maps.google.com/?q=-8.1,115.1')?.host,
      'maps.google.com',
    );
    expect(KosDetailScreen.parseHttpUri('javascript:alert(1)'), isNull);
    expect(KosDetailScreen.parseHttpUri('bukan-url'), isNull);
  });

  testWidgets('US03-AC1: ketuk Google Maps dan Buka WhatsApp memanggil URI yang tepat', (
    WidgetTester tester,
  ) async {
    final launchedUris = <Uri>[];
    final kos = _sampleKos();

    await tester.pumpWidget(
      MaterialApp(
        home: KosDetailScreen(
          kos: kos,
          onLaunchUrl: (uri) async {
            launchedUris.add(uri);
            return true;
          },
        ),
      ),
    );

    expect(find.text('Kos Mawar'), findsNWidgets(2));
    expect(find.text('Rp 900.000/bulan'), findsOneWidget);
    expect(find.text('Tersedia 2 kamar'), findsOneWidget);
    expect(find.text('WiFi'), findsOneWidget);

    await tester.ensureVisible(find.text('Buka Google Maps'));
    await tester.tap(find.text('Buka Google Maps'));
    await tester.pump();

    await tester.ensureVisible(find.text('Buka WhatsApp (0812-3456-7890)'));
    await tester.tap(find.text('Buka WhatsApp (0812-3456-7890)'));
    await tester.pump();

    expect(launchedUris.length, 2);
    expect(launchedUris[0].toString(), 'https://maps.google.com/?q=-8.1,115.1');
    expect(launchedUris[1].toString(), 'https://wa.me/6281234567890');
  });

  testWidgets('US03-AC2: kos dengan 0 kamar tetap tampil di detail dengan status Penuh', (
    WidgetTester tester,
  ) async {
    final repo = _DetailStubKosRepository([_sampleKos(availableRooms: 0)]);

    await tester.pumpWidget(
      ChangeNotifierProvider<KosProvider>(
        create: (_) => KosProvider(repo),
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kos Mawar'));
    await tester.pumpAndSettle();

    expect(find.byType(KosDetailScreen), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);
  });

  testWidgets('menampilkan SnackBar jika tautan Google Maps tidak valid', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: KosDetailScreen(
          kos: _sampleKos(gmapsUrl: 'invalid-url'),
          onLaunchUrl: (_) async => true,
        ),
      ),
    );

    await tester.ensureVisible(find.text('Buka Google Maps'));
    await tester.tap(find.text('Buka Google Maps'));
    await tester.pump();

    expect(
      find.text('Tautan Google Maps tidak valid atau tidak dapat dibuka.'),
      findsOneWidget,
    );
  });
}
