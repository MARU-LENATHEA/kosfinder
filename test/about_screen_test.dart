import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/screens/about_screen.dart';

void main() {
  testWidgets('AboutScreen menampilkan nama aplikasi dan identitas NIM - Nama', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));

    expect(find.text('Tentang Aplikasi'), findsOneWidget);
    expect(find.text('KosFinder'), findsOneWidget);
    expect(find.text('2415051046 - I Kadek Dimas Pradana'), findsOneWidget);
  });

  testWidgets('Menekan ikon info pada MyApp membuka AboutScreen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();

    expect(find.byType(AboutScreen), findsOneWidget);
    expect(find.text('2415051046 - I Kadek Dimas Pradana'), findsOneWidget);
  });
}
