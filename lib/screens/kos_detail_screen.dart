import 'package:flutter/material.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:url_launcher/url_launcher.dart';

typedef ExternalUrlLauncher = Future<bool> Function(Uri uri);

/// Halaman detail informasi kos beserta tautan Google Maps dan WhatsApp pemilik.
class KosDetailScreen extends StatelessWidget {
  const KosDetailScreen({super.key, required this.kos, this.onLaunchUrl});

  final Kos kos;
  final ExternalUrlLauncher? onLaunchUrl;

  /// Mengubah nomor telepon/WhatsApp menjadi URI `https://wa.me/<nomor>`.
  static Uri? buildWhatsAppUri(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return null;
    }
    final normalized = digits.startsWith('0')
        ? '62${digits.substring(1)}'
        : digits;
    return Uri.https('wa.me', '/$normalized');
  }

  /// Memvalidasi URL eksternal agar hanya mengizinkan skema `http` atau `https`.
  static Uri? parseHttpUri(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      return null;
    }
    return uri;
  }

  Future<void> _openExternalUrl(
    BuildContext context, {
    required Uri? uri,
    required String errorMessage,
  }) async {
    if (uri == null) {
      _showError(context, errorMessage);
      return;
    }
    try {
      final launcher =
          onLaunchUrl ??
          (target) => launchUrl(target, mode: LaunchMode.externalApplication);
      final launched = await launcher(uri);
      if (!launched && context.mounted) {
        _showError(context, errorMessage);
      }
    } catch (_) {
      if (context.mounted) {
        _showError(context, errorMessage);
      }
    }
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(kos.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: kos.photoUrl.isEmpty
                ? _photoPlaceholder(colors)
                : Image.network(
                    kos.photoUrl,
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _photoPlaceholder(colors),
                  ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(kos.name, style: textTheme.headlineSmall)),
              const SizedBox(width: 8),
              _RoomStatusBadge(kos: kos),
            ],
          ),
          const SizedBox(height: 6),
          Text('${kos.area} • ${kos.category}', style: textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text(
            '${HomeScreen.formatRupiah(kos.pricePerMonth)}/bulan',
            style: textTheme.titleLarge?.copyWith(color: colors.primary),
          ),
          const Divider(height: 24),
          Text('Alamat', style: textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(kos.address),
          const SizedBox(height: 16),
          Text('Fasilitas', style: textTheme.titleSmall),
          const SizedBox(height: 8),
          if (kos.facilities.isEmpty)
            const Text('Belum ada informasi fasilitas')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kos.facilities
                  .map((facility) => Chip(label: Text(facility)))
                  .toList(),
            ),
          const SizedBox(height: 16),
          Text('Deskripsi', style: textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(kos.description.isEmpty ? 'Tidak ada deskripsi' : kos.description),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _openExternalUrl(
              context,
              uri: parseHttpUri(kos.gmapsUrl),
              errorMessage: 'Tautan Google Maps tidak valid atau tidak dapat dibuka.',
            ),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Buka Google Maps'),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _openExternalUrl(
              context,
              uri: buildWhatsAppUri(kos.whatsappNumber),
              errorMessage: 'Nomor WhatsApp tidak valid atau WhatsApp tidak dapat dibuka.',
            ),
            icon: const Icon(Icons.chat_outlined),
            label: Text('Buka WhatsApp (${kos.whatsappNumber})'),
          ),
          ],
        ),
      ),
    );
  }

  Widget _photoPlaceholder(ColorScheme colors) {
    return Container(
      height: 220,
      width: double.infinity,
      color: colors.surfaceContainerHighest,
      child: const Icon(Icons.home_work_outlined, size: 56),
    );
  }
}

class _RoomStatusBadge extends StatelessWidget {
  const _RoomStatusBadge({required this.kos});

  final Kos kos;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: kos.isFull ? colors.errorContainer : colors.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        kos.isFull ? 'Penuh' : 'Tersedia ${kos.availableRooms} kamar',
        style: textTheme.labelMedium?.copyWith(
          color: kos.isFull ? colors.onErrorContainer : colors.onPrimaryContainer,
        ),
      ),
    );
  }
}
