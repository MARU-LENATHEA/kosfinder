import 'package:flutter/foundation.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// State management autentikasi sesi Pemilik dan Admin.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthRepository _repository;

  UserProfile? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isDisposed = false;

  UserProfile? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isOwner => _currentUser?.isOwner ?? false;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> restoreSession() async {
    try {
      _currentUser = await _repository.getCurrentProfile();
      _safeNotifyListeners();
    } catch (_) {
      // Gagal memulihkan sesi tidak memblokir pengguna Pencari tanpa login.
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    return _runAuthAction(
      () => _repository.signIn(email: email, password: password),
    );
  }

  Future<bool> signUp({
    required String name,
    required String whatsappNumber,
    required String email,
    required String password,
  }) async {
    return _runAuthAction(
      () => _repository.signUp(
        name: name,
        whatsappNumber: whatsappNumber,
        email: email,
        password: password,
      ),
    );
  }

  Future<bool> _runAuthAction(Future<UserProfile> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      _currentUser = await action();
      return true;
    } on AuthException catch (error) {
      _errorMessage = error.message;
      return false;
    } on StateError catch (error) {
      _errorMessage = error.message;
      return false;
    } on PostgrestException catch (error) {
      _errorMessage = 'Gagal memuat profil: ${error.message}';
      return false;
    } catch (_) {
      _errorMessage = 'Gagal terhubung ke server. Periksa koneksi internet Anda.';
      return false;
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();
    try {
      await _repository.signOut();
      _currentUser = null;
    } catch (_) {
      _errorMessage = 'Gagal keluar dari akun. Coba lagi.';
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) {
      return;
    }
    _errorMessage = null;
    _safeNotifyListeners();
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
