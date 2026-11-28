import 'package:flutter/material.dart';
import 'package:kosfinder/config/supabase_config.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.trimmedUrl,
        publishableKey: SupabaseConfig.trimmedAnonKey,
      );
    } catch (_) {
      // Kegagalan inisialisasi akan dilaporkan melalui repository.
    }
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.kosRepository, this.authRepository});

  final KosRepository? kosRepository;
  final AuthRepository? authRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<KosProvider>(
          create: (_) => KosProvider(kosRepository ?? SupabaseKosRepository()),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) =>
              AuthProvider(authRepository ?? SupabaseAuthRepository())
                ..restoreSession(),
        ),
      ],
      child: MaterialApp(
        title: 'KosFinder',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
