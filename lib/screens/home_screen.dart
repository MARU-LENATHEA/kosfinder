import 'package:flutter/material.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/screens/about_screen.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:kosfinder/screens/login_screen.dart';
import 'package:provider/provider.dart';

/// Halaman utama daftar kos untuk Pencari (tanpa perlu login).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.autoLoad = true});

  final bool autoLoad;

  /// Memformat nominal angka ke format Rupiah sederhana (mis. Rp 750.000).
  static String formatRupiah(int amount) {
    final digits = amount.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return 'Rp $buffer';
  }

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _areaController = TextEditingController();

  static const List<String> _categories = ['Putra', 'Putri', 'Campur'];
  static const List<String> _defaultFacilities = [
    'WiFi',
    'AC',
    'Kamar Mandi Dalam',
    'Parkir',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<KosProvider>().loadKos();
        }
      });
    }
  }

  @override
  void dispose() {
    _areaController.dispose();
    super.dispose();
  }

  void _resetFilters(KosProvider provider) {
    _areaController.clear();
    provider.resetFilters();
  }

  Future<void> _openFilterSheet(KosProvider provider) async {
    final facilities = <String>{
      ..._defaultFacilities,
      ...provider.availableFacilities,
    }.toList()..sort();

    final result = await showModalBottomSheet<_FilterResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterBottomSheet(
        initialMinPrice: provider.minPrice,
        initialMaxPrice: provider.maxPrice,
        initialFacilities: provider.selectedFacilities,
        allFacilities: facilities,
      ),
    );

    if (result == null || !mounted) {
      return;
    }

    if (result.isReset) {
      _resetFilters(provider);
      return;
    }

    provider.applyFilters(
      areaQuery: _areaController.text,
      minPrice: result.minPrice,
      maxPrice: result.maxPrice,
      category: provider.selectedCategory,
      facilities: result.facilities,
    );
  }

  AuthProvider? _optionalAuthProvider(BuildContext context) {
    try {
      return context.watch<AuthProvider>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KosProvider>();
    final authProvider = _optionalAuthProvider(context);
    final isLoggedIn = authProvider?.isAuthenticated ?? false;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('KosFinder'),
        actions: [
          IconButton(
            icon: Icon(
              isLoggedIn ? Icons.manage_accounts : Icons.person_outline,
            ),
            tooltip: isLoggedIn ? 'Kelola Kos' : 'Masuk Pemilik',
            onPressed: () {
              if (isLoggedIn && authProvider != null) {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        LoginScreen.buildRoleDestination(authProvider),
                  ),
                );
                return;
              }
              authProvider?.clearError();
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat Ulang',
            onPressed: provider.isLoading ? null : provider.loadKos,
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Tentang Aplikasi',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (provider.isOffline && provider.allItems.isNotEmpty)
            _OfflineBanner(onRetry: provider.loadKos),
          if (provider.allItems.isNotEmpty)
            _SearchAndFilterBar(
              controller: _areaController,
              provider: provider,
              categories: _categories,
              onOpenFilterSheet: () => _openFilterSheet(provider),
              onReset: () => _resetFilters(provider),
            ),
          Expanded(child: _buildBody(context, provider)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, KosProvider provider) {
    if (provider.isLoading && provider.allItems.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage != null && provider.allItems.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                provider.isOffline ? Icons.cloud_off : Icons.error_outline,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(provider.errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: provider.loadKos,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (provider.isFilteredEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off, size: 48),
              const SizedBox(height: 12),
              const Text('Kos tidak ditemukan'),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => _resetFilters(provider),
                child: const Text('Reset filter'),
              ),
            ],
          ),
        ),
      );
    }

    if (provider.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.home_work_outlined, size: 48),
              const SizedBox(height: 12),
              const Text('Belum ada data kos'),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: provider.loadKos,
                child: const Text('Muat ulang'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadKos,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: provider.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _KosCard(kos: provider.items[index]),
      ),
    );
  }
}

class _SearchAndFilterBar extends StatelessWidget {
  const _SearchAndFilterBar({
    required this.controller,
    required this.provider,
    required this.categories,
    required this.onOpenFilterSheet,
    required this.onReset,
  });

  final TextEditingController controller;
  final KosProvider provider;
  final List<String> categories;
  final VoidCallback onOpenFilterSheet;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final hasExtraFilter =
        provider.minPrice != null ||
        provider.maxPrice != null ||
        provider.selectedFacilities.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            onChanged: provider.setAreaQuery,
            decoration: InputDecoration(
              hintText: 'Cari area (mis. Kampus Tengah)',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: provider.areaQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: 'Hapus pencarian',
                      onPressed: () {
                        controller.clear();
                        provider.setAreaQuery('');
                      },
                    )
                  : null,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: provider.selectedCategory == null,
                  onSelected: (_) => provider.setCategory(null),
                ),
                const SizedBox(width: 8),
                ...categories.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: provider.selectedCategory == category,
                      onSelected: (selected) =>
                          provider.setCategory(selected ? category : null),
                    ),
                  ),
                ),
                ActionChip(
                  avatar: Icon(
                    Icons.tune,
                    size: 18,
                    color: hasExtraFilter
                        ? Theme.of(context).colorScheme.primary
                        : null,
                  ),
                  label: Text(
                    hasExtraFilter ? 'Filter (Aktif)' : 'Harga & Fasilitas',
                  ),
                  onPressed: onOpenFilterSheet,
                ),
                if (provider.hasActiveFilter) ...[
                  const SizedBox(width: 8),
                  TextButton(onPressed: onReset, child: const Text('Reset')),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterResult {
  const _FilterResult({
    this.minPrice,
    this.maxPrice,
    this.facilities = const {},
    this.isReset = false,
  });

  final int? minPrice;
  final int? maxPrice;
  final Set<String> facilities;
  final bool isReset;
}

class _FilterBottomSheet extends StatefulWidget {
  const _FilterBottomSheet({
    required this.initialMinPrice,
    required this.initialMaxPrice,
    required this.initialFacilities,
    required this.allFacilities,
  });

  final int? initialMinPrice;
  final int? initialMaxPrice;
  final Set<String> initialFacilities;
  final List<String> allFacilities;

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  late final TextEditingController _minController;
  late final TextEditingController _maxController;
  late Set<String> _selectedFacilities;

  @override
  void initState() {
    super.initState();
    _minController = TextEditingController(
      text: widget.initialMinPrice?.toString() ?? '',
    );
    _maxController = TextEditingController(
      text: widget.initialMaxPrice?.toString() ?? '',
    );
    _selectedFacilities = Set<String>.from(widget.initialFacilities);
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Filter Harga & Fasilitas',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('min_price_field'),
                  controller: _minController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Harga Min (Rp)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const Key('max_price_field'),
                  controller: _maxController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Harga Max (Rp)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Fasilitas', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.allFacilities.map((facility) {
              final isSelected = _selectedFacilities.contains(facility);
              return FilterChip(
                label: Text(facility),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _selectedFacilities.add(facility);
                    } else {
                      _selectedFacilities.remove(facility);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop(const _FilterResult(isReset: true));
                  },
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop(
                      _FilterResult(
                        minPrice: int.tryParse(_minController.text.trim()),
                        maxPrice: int.tryParse(_maxController.text.trim()),
                        facilities: _selectedFacilities,
                      ),
                    );
                  },
                  child: const Text('Terapkan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.wifi_off, size: 18, color: colors.onSecondaryContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Mode offline: menampilkan data tersimpan',
                style: TextStyle(color: colors.onSecondaryContainer),
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}

class _KosCard extends StatelessWidget {
  const _KosCard({required this.kos});

  final Kos kos;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => KosDetailScreen(kos: kos)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: kos.photoUrl.isEmpty
                    ? _photoPlaceholder(colors)
                    : Image.network(
                        kos.photoUrl,
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _photoPlaceholder(colors),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(kos.name, style: textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${kos.area} • ${kos.category}',
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${HomeScreen.formatRupiah(kos.pricePerMonth)}/bulan',
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: kos.isFull
                            ? colors.errorContainer
                            : colors.primaryContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        kos.isFull
                            ? 'Penuh'
                            : 'Tersedia ${kos.availableRooms} kamar',
                        style: textTheme.labelSmall?.copyWith(
                          color: kos.isFull
                              ? colors.onErrorContainer
                              : colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photoPlaceholder(ColorScheme colors) {
    return Container(
      width: 84,
      height: 84,
      color: colors.surfaceContainerHighest,
      child: const Icon(Icons.home_work_outlined),
    );
  }
}
