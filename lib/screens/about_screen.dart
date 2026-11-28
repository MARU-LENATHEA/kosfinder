import 'package:flutter/material.dart';

/// Halaman informasi aplikasi dan identitas pengembang KosFinder.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String developerIdentity = '2415051046 - I Kadek Dimas Pradana';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Tentang Aplikasi')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('KosFinder', style: textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text('Versi 1.0.0', style: textTheme.bodyMedium),
            const SizedBox(height: 16),
            const Text(
              'Aplikasi pencarian dan pengelolaan informasi kos di sekitar kampus.',
            ),
            const Divider(height: 32),
            Text('Pengembang', style: textTheme.titleSmall),
            const SizedBox(height: 6),
            const Text(developerIdentity),
          ],
        ),
      ),
    );
  }
}
