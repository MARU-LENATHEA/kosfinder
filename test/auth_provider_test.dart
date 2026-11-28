import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({
    this.profileToReturn,
    this.errorToThrow,
  });

  UserProfile? profileToReturn;
  Object? errorToThrow;
  bool signedOut = false;

  @override
  Future<UserProfile?> getCurrentProfile() async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return profileToReturn;
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return profileToReturn!;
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
    return profileToReturn!;
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
    profileToReturn = null;
  }
}

UserProfile _ownerProfile() {
  return const UserProfile(
    id: 'user-1',
    name: 'Budi',
    whatsappNumber: '081234567890',
    role: 'owner',
  );
}

UserProfile _adminProfile() {
  return const UserProfile(
    id: 'admin-1',
    name: 'Admin KosFinder',
    whatsappNumber: '081111111111',
    role: 'admin',
  );
}

void main() {
  test('UserProfile.fromJson dan toJson membaca peran owner dan admin dengan benar', () {
    final owner = UserProfile.fromJson(_ownerProfile().toJson());
    final admin = UserProfile.fromJson(_adminProfile().toJson());

    expect(owner.isOwner, isTrue);
    expect(owner.isAdmin, isFalse);
    expect(admin.isAdmin, isTrue);
    expect(admin.isOwner, isFalse);
  });

  test('US04-AC1: signIn valid mengautentikasi pemilik dan menyimpan profil', () async {
    final provider = AuthProvider(
      _FakeAuthRepository(profileToReturn: _ownerProfile()),
    );

    final ok = await provider.signIn(
      email: 'budi@example.com',
      password: 'password123',
    );

    expect(ok, isTrue);
    expect(provider.isAuthenticated, isTrue);
    expect(provider.isOwner, isTrue);
    expect(provider.errorMessage, isNull);
  });

  test('US04-AC1 & US07: signIn admin mengenali peran admin', () async {
    final provider = AuthProvider(
      _FakeAuthRepository(profileToReturn: _adminProfile()),
    );

    final ok = await provider.signIn(
      email: 'admin@example.com',
      password: 'password123',
    );

    expect(ok, isTrue);
    expect(provider.isAdmin, isTrue);
    expect(provider.isOwner, isFalse);
  });

  test('US04-AC1: signUp valid mendaftarkan pemilik baru', () async {
    final provider = AuthProvider(
      _FakeAuthRepository(profileToReturn: _ownerProfile()),
    );

    final ok = await provider.signUp(
      name: 'Budi',
      whatsappNumber: '081234567890',
      email: 'budi@example.com',
      password: 'password123',
    );

    expect(ok, isTrue);
    expect(provider.isAuthenticated, isTrue);
    expect(provider.currentUser?.name, 'Budi');
  });

  test('kredensial salah (AuthException) mengembalikan false dengan pesan error', () async {
    final provider = AuthProvider(
      _FakeAuthRepository(
        errorToThrow: const AuthException('Invalid login credentials'),
      ),
    );

    final ok = await provider.signIn(
      email: 'budi@example.com',
      password: 'salah',
    );

    expect(ok, isFalse);
    expect(provider.isAuthenticated, isFalse);
    expect(provider.errorMessage, 'Invalid login credentials');
  });

  test('US04-AC2: koneksi gagal saat daftar/masuk menampilkan pesan koneksi gagal', () async {
    final provider = AuthProvider(
      _FakeAuthRepository(errorToThrow: Exception('SocketException')),
    );

    final signInOk = await provider.signIn(
      email: 'budi@example.com',
      password: 'password123',
    );
    expect(signInOk, isFalse);
    expect(provider.isAuthenticated, isFalse);
    expect(
      provider.errorMessage,
      'Gagal terhubung ke server. Periksa koneksi internet Anda.',
    );

    final signUpOk = await provider.signUp(
      name: 'Budi',
      whatsappNumber: '081234567890',
      email: 'budi@example.com',
      password: 'password123',
    );
    expect(signUpOk, isFalse);
    expect(
      provider.errorMessage,
      'Gagal terhubung ke server. Periksa koneksi internet Anda.',
    );
  });

  test('restoreSession dan signOut memperbarui status autentikasi', () async {
    final repo = _FakeAuthRepository(profileToReturn: _ownerProfile());
    final provider = AuthProvider(repo);

    await provider.restoreSession();
    expect(provider.isAuthenticated, isTrue);

    await provider.signOut();
    expect(repo.signedOut, isTrue);
    expect(provider.isAuthenticated, isFalse);
    expect(provider.currentUser, isNull);
  });
}
