import 'package:flutter/material.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:provider/provider.dart';

/// Halaman dashboard Admin untuk memoderasi dan menghapus listing kos bermasalah.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  KosProvider? _optionalKosProvider(BuildContext context) {
    try {
      return context.watch<KosProvider>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _confirmDelete(
    BuildContext context, {
    required KosProvider kosProvider,
    required Kos kos,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kos Bermasalah?'),
        content: Text('Hapus "${kos.name}" dari daftar publik?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final deleted = await kosProvider.deleteKos(kos.id);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? 'Kos berhasil dihapus oleh Admin.'
              : (kosProvider.actionError ?? 'Gagal menghapus kos.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final kosProvider = _optionalKosProvider(context);
    final user = authProvider.currentUser;
    final allKos = kosProvider?.allItems ?? const <Kos>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        actions: [
          if (authProvider.isAdmin && kosProvider != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Muat Ulang',
              onPressed: kosProvider.isLoading ? null : kosProvider.loadKos,
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
            onPressed: authProvider.isLoading
                ? null
                : () async {
                    await authProvider.signOut();
                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
          ),
        ],
      ),
      body: !authProvider.isAdmin
          ? _buildUnauthorized(context)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'Halo ${user?.name ?? 'Admin'} • Moderasi Kos (${allKos.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Expanded(
                  child: _buildModerationList(
                    context,
                    kosProvider: kosProvider,
                    allKos: allKos,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildUnauthorized(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Akses ditolak: halaman ini hanya untuk Admin.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Kembali'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModerationList(
    BuildContext context, {
    required KosProvider? kosProvider,
    required List<Kos> allKos,
  }) {
    if (kosProvider != null && kosProvider.isLoading && allKos.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (allKos.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Belum ada data kos untuk dimoderasi.'),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: allKos.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final kos = allKos[index];
        return Card(
          child: ListTile(
            title: Text(kos.name),
            subtitle: Text(
              '${kos.area} • ${kos.category} • ${HomeScreen.formatRupiah(kos.pricePerMonth)}/bulan',
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Hapus ${kos.name}',
              onPressed: (kosProvider == null || kosProvider.isSaving)
                  ? null
                  : () => _confirmDelete(
                      context,
                      kosProvider: kosProvider,
                      kos: kos,
                    ),
            ),
          ),
        );
      },
    );
  }
}
