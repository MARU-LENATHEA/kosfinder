import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _EmptyKosRepository implements KosRepository {
  @override
  Future<List<Kos>> fetchKosList() async => const [];

  @override
  Future<List<Kos>> getCachedKosList() async => const [];

  @override
  Future<void> cacheKosList(List<Kos> items) async {}
}

void main() {
  testWidgets('MyApp menampilkan HomeScreen KosFinder', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MyApp(kosRepository: _EmptyKosRepository()));
    await tester.pumpAndSettle();

    expect(find.text('KosFinder'), findsOneWidget);
    expect(find.text('Belum ada data kos'), findsOneWidget);
    expect(find.byIcon(Icons.info_outline), findsOneWidget);
  });
}
