import 'package:flutter/foundation.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// State management untuk daftar kos dan fallback cache lokal saat offline.
class KosProvider extends ChangeNotifier {
  KosProvider(this._repository);

  final KosRepository _repository;

  List<Kos> _items = [];
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isOffline = false;
  String? _errorMessage;
  String? _actionError;
  bool _isDisposed = false;

  String _areaQuery = '';
  int? _minPrice;
  int? _maxPrice;
  String? _selectedCategory;
  Set<String> _selectedFacilities = {};

  List<Kos> get allItems => List.unmodifiable(_items);
  List<Kos> get items => List.unmodifiable(_applyFilters());
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;
  String? get actionError => _actionError;

  List<Kos> itemsByOwner(String ownerId) =>
      _items.where((kos) => kos.ownerId == ownerId).toList();

  void clearActionError() {
    if (_actionError == null) {
      return;
    }
    _actionError = null;
    _safeNotifyListeners();
  }

  String get areaQuery => _areaQuery;
  int? get minPrice => _minPrice;
  int? get maxPrice => _maxPrice;
  String? get selectedCategory => _selectedCategory;
  Set<String> get selectedFacilities => Set.unmodifiable(_selectedFacilities);

  bool get hasActiveFilter =>
      _areaQuery.isNotEmpty ||
      _minPrice != null ||
      _maxPrice != null ||
      _selectedCategory != null ||
      _selectedFacilities.isNotEmpty;

  bool get isFilteredEmpty => _items.isNotEmpty && items.isEmpty;

  List<String> get availableFacilities {
    final unique = <String>{};
    for (final kos in _items) {
      for (final facility in kos.facilities) {
        final trimmed = facility.trim();
        if (trimmed.isNotEmpty) {
          unique.add(trimmed);
        }
      }
    }
    final sorted = unique.toList()..sort();
    return sorted;
  }

  void setAreaQuery(String query) {
    final normalized = query.trim();
    if (_areaQuery == normalized) {
      return;
    }
    _areaQuery = normalized;
    _safeNotifyListeners();
  }

  void setPriceRange({int? minPrice, int? maxPrice}) {
    _minPrice = minPrice;
    _maxPrice = maxPrice;
    _safeNotifyListeners();
  }

  void setCategory(String? category) {
    final normalized = category?.trim();
    _selectedCategory =
        (normalized == null || normalized.isEmpty) ? null : normalized;
    _safeNotifyListeners();
  }

  void toggleFacility(String facility) {
    final normalized = facility.trim();
    if (normalized.isEmpty) {
      return;
    }
    final updated = Set<String>.from(_selectedFacilities);
    final existing = updated.cast<String?>().firstWhere(
      (item) => item!.toLowerCase() == normalized.toLowerCase(),
      orElse: () => null,
    );
    if (existing != null) {
      updated.remove(existing);
    } else {
      updated.add(normalized);
    }
    _selectedFacilities = updated;
    _safeNotifyListeners();
  }

  void applyFilters({
    String? areaQuery,
    int? minPrice,
    int? maxPrice,
    String? category,
    Set<String>? facilities,
  }) {
    _areaQuery = (areaQuery ?? '').trim();
    _minPrice = minPrice;
    _maxPrice = maxPrice;
    final trimmedCategory = category?.trim();
    _selectedCategory =
        (trimmedCategory == null || trimmedCategory.isEmpty)
            ? null
            : trimmedCategory;
    _selectedFacilities =
        facilities == null
            ? {}
            : facilities.map((item) => item.trim()).where((e) => e.isNotEmpty).toSet();
    _safeNotifyListeners();
  }

  void resetFilters() {
    if (!hasActiveFilter) {
      return;
    }
    _areaQuery = '';
    _minPrice = null;
    _maxPrice = null;
    _selectedCategory = null;
    _selectedFacilities = {};
    _safeNotifyListeners();
  }

  List<Kos> _applyFilters() {
    if (!hasActiveFilter) {
      return _items;
    }
    final areaLower = _areaQuery.toLowerCase();
    final categoryLower = _selectedCategory?.toLowerCase();
    final requiredFacilities =
        _selectedFacilities.map((item) => item.toLowerCase()).toList();

    return _items.where((kos) {
      if (areaLower.isNotEmpty && !kos.area.toLowerCase().contains(areaLower)) {
        return false;
      }
      if (_minPrice != null && kos.pricePerMonth < _minPrice!) {
        return false;
      }
      if (_maxPrice != null && kos.pricePerMonth > _maxPrice!) {
        return false;
      }
      if (categoryLower != null &&
          kos.category.toLowerCase() != categoryLower) {
        return false;
      }
      if (requiredFacilities.isNotEmpty) {
        final kosFacilitiesLower =
            kos.facilities.map((item) => item.trim().toLowerCase()).toSet();
        for (final required in requiredFacilities) {
          if (!kosFacilitiesLower.contains(required)) {
            return false;
          }
        }
      }
      return true;
    }).toList();
  }

  Future<void> loadKos() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final remoteItems = await _repository.fetchKosList();
      _items = remoteItems;
      _isOffline = false;
      await _repository.cacheKosList(remoteItems);
    } on StateError catch (error) {
      _items = [];
      _isOffline = false;
      _errorMessage = error.message;
    } on PostgrestException catch (error) {
      await _handleFailure(
        'Gagal memuat data dari Supabase: ${error.message}',
        isOfflineFailure: false,
      );
    } catch (_) {
      await _handleFailure(
        'Gagal terhubung ke server. Periksa koneksi internet Anda.',
        isOfflineFailure: true,
      );
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  Future<String?> uploadKosPhoto({
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    return _runCrudAction<String>((crud) {
      return crud.uploadPhoto(
        bytes: bytes,
        fileName: fileName,
        contentType: contentType,
      );
    });
  }

  Future<Kos?> createKos(KosInput input) async {
    return _runCrudAction<Kos>((crud) async {
      final created = await crud.createKos(input);
      _items = [created, ..._items];
      await _repository.cacheKosList(_items);
      return created;
    });
  }

  Future<Kos?> updateKos({required String id, required KosInput input}) async {
    return _runCrudAction<Kos>((crud) async {
      final updated = await crud.updateKos(id: id, input: input);
      final index = _items.indexWhere((item) => item.id == id);
      if (index >= 0) {
        _items[index] = updated;
      } else {
        _items = [updated, ..._items];
      }
      await _repository.cacheKosList(_items);
      return updated;
    });
  }

  Future<Kos?> updateAvailableRooms({
    required Kos kos,
    required int availableRooms,
  }) async {
    if (availableRooms < 0) {
      _actionError = 'Jumlah kamar tersedia tidak boleh negatif.';
      _safeNotifyListeners();
      return null;
    }

    return updateKos(
      id: kos.id,
      input: KosInput(
        name: kos.name,
        area: kos.area,
        address: kos.address,
        category: kos.category,
        pricePerMonth: kos.pricePerMonth,
        availableRooms: availableRooms,
        facilities: kos.facilities,
        description: kos.description,
        whatsappNumber: kos.whatsappNumber,
        gmapsUrl: kos.gmapsUrl,
        photoUrl: kos.photoUrl,
      ),
    );
  }

  Future<bool> deleteKos(String id) async {
    final result = await _runCrudAction<bool>((crud) async {
      await crud.deleteKos(id);
      _items.removeWhere((item) => item.id == id);
      await _repository.cacheKosList(_items);
      return true;
    });
    return result ?? false;
  }

  Future<T?> _runCrudAction<T>(
    Future<T> Function(KosCrudRepository crud) action,
  ) async {
    final repo = _repository;
    if (repo is! KosCrudRepository) {
      _actionError = 'Repository tidak mendukung operasi tulis.';
      _safeNotifyListeners();
      return null;
    }

    _isSaving = true;
    _actionError = null;
    _safeNotifyListeners();

    try {
      return await action(repo);
    } on AuthException catch (error) {
      _actionError = error.message;
      return null;
    } on StateError catch (error) {
      _actionError = error.message;
      return null;
    } on PostgrestException catch (error) {
      final lower = error.message.toLowerCase();
      if (error.code == '42501' ||
          lower.contains('ditolak') ||
          lower.contains('row-level security') ||
          lower.contains('permission denied')) {
        _actionError =
            'Anda tidak memiliki izin untuk mengubah atau menghapus kos ini.';
      } else {
        _actionError = 'Gagal menyimpan ke Supabase: ${error.message}';
      }
      return null;
    } on StorageException catch (error) {
      _actionError = 'Gagal mengunggah foto: ${error.message}';
      return null;
    } catch (_) {
      _actionError = 'Gagal terhubung ke server. Periksa koneksi internet Anda.';
      return null;
    } finally {
      _isSaving = false;
      _safeNotifyListeners();
    }
  }

  Future<void> _handleFailure(
    String message, {
    required bool isOfflineFailure,
  }) async {
    final cachedItems = await _repository.getCachedKosList();
    if (cachedItems.isNotEmpty) {
      _items = cachedItems;
      _isOffline = true;
      _errorMessage = null;
    } else {
      _items = [];
      _isOffline = isOfflineFailure;
      _errorMessage = message;
    }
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
