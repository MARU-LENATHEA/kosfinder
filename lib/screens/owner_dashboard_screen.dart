import 'package:flutter/material.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
import 'package:provider/provider.dart';

/// Halaman dashboard untuk Pemilik mengelola daftar kos miliknya sendiri.
class OwnerDashboardScreen extends StatelessWidget {
  const OwnerDashboardScreen({super.key, this.onAddKos, this.onEditKos});

  final VoidCallback? onAddKos;
  final void Function(Kos kos)? onEditKos;

  KosProvider? _optionalKosProvider(BuildContext context) {
    try {
      return context.watch<KosProvider>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _openKosForm(BuildContext context, {Kos? existingKos}) {
    context.read<KosProvider?>()?.clearActionError();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KosFormScreen(existingKos: existingKos),
      ),
    );
  }

  Future<void> _updateRooms(
    BuildContext context, {
    required KosProvider kosProvider,
    required Kos kos,
    required int availableRooms,
  }) async {
    final updated = await kosProvider.updateAvailableRooms(
      kos: kos,
      availableRooms: availableRooms,
    );
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated != null
              ? (updated.isFull
                    ? '${updated.name} ditandai Penuh.'
                    : 'Kamar tersedia ${updated.name}: ${updated.availableRooms}.')
              : (kosProvider.actionError ??
                    'Gagal memperbarui ketersediaan kamar.'),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context, {
    required KosProvider kosProvider,
    required Kos kos,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kos?'),
        content: Text('Apakah Anda yakin ingin menghapus "${kos.name}"?'),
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
              ? 'Kos berhasil dihapus.'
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
    final myKos =
        (user != null && kosProvider != null)
            ? kosProvider.itemsByOwner(user.id)
            : const <Kos>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Pemilik'),
        actions: [
          if (kosProvider != null)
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
      floatingActionButton: myKos.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                if (onAddKos != null) {
                  onAddKos!();
                } else {
                  _openKosForm(context);
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Kos'),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Selamat datang, ${user?.name ?? ''}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Expanded(
            child: _buildContent(context, kosProvider: kosProvider, myKos: myKos),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required KosProvider? kosProvider,
    required List<Kos> myKos,
  }) {
    if (kosProvider != null && kosProvider.isLoading && myKos.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (myKos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.home_work_outlined, size: 48),
              const SizedBox(height: 12),
              const Text('Anda belum memiliki daftar kos'),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  if (onAddKos != null) {
                    onAddKos!();
                  } else {
                    _openKosForm(context);
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Tambah Kos Pertama'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: myKos.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final kos = myKos[index];
        return _OwnerKosCard(
          kos: kos,
          isBusy: kosProvider?.isSaving ?? false,
          onEdit: () {
            if (onEditKos != null) {
              onEditKos!(kos);
            } else {
              _openKosForm(context, existingKos: kos);
            }
          },
          onChangeRooms: kosProvider == null
              ? null
              : (rooms) => _updateRooms(
                  context,
                  kosProvider: kosProvider,
                  kos: kos,
                  availableRooms: rooms,
                ),
          onDelete: kosProvider == null
              ? null
              : () => _confirmDelete(
                  context,
                  kosProvider: kosProvider,
                  kos: kos,
                ),
        );
      },
    );
  }
}

class _OwnerKosCard extends StatelessWidget {
  const _OwnerKosCard({
    required this.kos,
    required this.isBusy,
    required this.onEdit,
    required this.onChangeRooms,
    required this.onDelete,
  });

  final Kos kos;
  final bool isBusy;
  final VoidCallback onEdit;
  final ValueChanged<int>? onChangeRooms;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(kos.name, style: textTheme.titleMedium)),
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
            const SizedBox(height: 4),
            Text('${kos.area} • ${kos.category}', style: textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              '${HomeScreen.formatRupiah(kos.pricePerMonth)}/bulan',
              style: textTheme.titleSmall?.copyWith(color: colors.primary),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text('Kamar:', style: textTheme.bodySmall),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  tooltip: 'Kurangi kamar ${kos.name}',
                  onPressed: (isBusy || onChangeRooms == null || kos.availableRooms <= 0)
                      ? null
                      : () => onChangeRooms!(kos.availableRooms - 1),
                ),
                Text('${kos.availableRooms}', style: textTheme.titleSmall),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  tooltip: 'Tambah kamar ${kos.name}',
                  onPressed: (isBusy || onChangeRooms == null)
                      ? null
                      : () => onChangeRooms!(kos.availableRooms + 1),
                ),
                const Spacer(),
                TextButton(
                  onPressed: (isBusy || onChangeRooms == null || kos.isFull)
                      ? null
                      : () => onChangeRooms!(0),
                  child: const Text('Set Penuh'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Ubah'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Hapus'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
