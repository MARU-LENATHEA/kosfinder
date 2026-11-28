import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:kosfinder/screens/login_screen.dart';
import 'package:kosfinder/screens/register_screen.dart';
import 'package:provider/provider.dart';

class _StubKosRepo implements KosRepository {
  @override
  Future<List<Kos>> fetchKosList() async => const [];

  @override
  Future<List<Kos>> getCachedKosList() async => const [];

  @override
  Future<void> cacheKosList(List<Kos> items) async {}
}

class _StubAuthRepo implements AuthRepository {
  _StubAuthRepo({this.initialProfile, this.profile, this.errorToThrow});

  UserProfile? initialProfile;
  UserProfile? profile;
  Object? errorToThrow;

  @override
  Future<UserProfile?> getCurrentProfile() async => initialProfile;

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return profile!;
  }

  @override
  Future<UserProfile> signUp({
    required String name,
    required String whatsappNumber,
    required String email,
    required String password,
  }) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return profile!;
  }

  @override
  Future<void> signOut() async {
    profile = null;
  }
}

UserProfile _ownerUser() => const UserProfile(
  id: 'owner-1',
  name: 'Sari',
  whatsappNumber: '081234567890',
  role: 'owner',
);

UserProfile _adminUser() => const UserProfile(
  id: 'admin-1',
  name: 'Admin',
  whatsappNumber: '081111111111',
  role: 'admin',
);

Widget _wrapHome(AuthRepository authRepo) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<KosProvider>(
        create: (_) => KosProvider(_StubKosRepo()),
      ),
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(authRepo)..restoreSession(),
      ),
    ],
    child: const MaterialApp(home: HomeScreen()),
  );
}

void main() {
  test('validasi email, password, dan nomor WhatsApp menolak input tidak valid', () {
    expect(LoginScreen.validateEmail(''), isNotNull);
    expect(LoginScreen.validateEmail('bukan-email'), isNotNull);
    expect(LoginScreen.validateEmail('owner@example.com'), isNull);

    expect(LoginScreen.validatePassword('12345'), isNotNull);
    expect(LoginScreen.validatePassword('123456'), isNull);

    expect(RegisterScreen.validateWhatsApp('123'), isNotNull);
    expect(RegisterScreen.validateWhatsApp('0812-3456-7890'), isNull);
  });

  testWidgets('US04-AC1: tombol Masuk di HomeScreen menuju LoginScreen lalu mengarahkan owner', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrapHome(_StubAuthRepo(profile: _ownerUser())));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Masuk Pemilik'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'sari@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'rahasia123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Pemilik'), findsOneWidget);
    expect(find.text('Selamat datang, Sari'), findsOneWidget);
  });

  testWidgets('US04-AC1 & US07: login dengan peran admin mengarahkan ke Dashboard Admin', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(_StubAuthRepo(profile: _adminUser())),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'admin@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'rahasia123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Admin'), findsOneWidget);
  });

  testWidgets('US04-AC1: pendaftaran pemilik baru melalui RegisterScreen berhasil diarahkan', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(_StubAuthRepo(profile: _ownerUser())),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    await tester.tap(find.text('Belum punya akun? Daftar Pemilik'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);

    await tester.enterText(find.byKey(const Key('register_name_field')), 'Sari');
    await tester.enterText(
      find.byKey(const Key('register_wa_field')),
      '081234567890',
    );
    await tester.enterText(
      find.byKey(const Key('register_email_field')),
      'sari@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('register_password_field')),
      'rahasia123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Pemilik'), findsOneWidget);
  });

  testWidgets('US04-AC2: koneksi gagal saat login menampilkan error tanpa menghapus input form', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(
          _StubAuthRepo(errorToThrow: Exception('No internet')),
        ),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'sari@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'rahasia123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(
      find.text('Gagal terhubung ke server. Periksa koneksi internet Anda.'),
      findsOneWidget,
    );
    expect(find.text('sari@example.com'), findsOneWidget);
    expect(find.text('rahasia123'), findsOneWidget);
  });

  testWidgets('HomeScreen menampilkan tombol Kelola Kos saat sesi sudah login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrapHome(_StubAuthRepo(initialProfile: _ownerUser())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Kelola Kos'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Pemilik'), findsOneWidget);
  });
}
