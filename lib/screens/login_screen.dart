import 'package:flutter/material.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/screens/admin_dashboard_screen.dart';
import 'package:kosfinder/screens/owner_dashboard_screen.dart';
import 'package:kosfinder/screens/register_screen.dart';
import 'package:provider/provider.dart';

/// Halaman masuk untuk Pemilik kos dan Admin.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.ownerDestinationBuilder,
    this.adminDestinationBuilder,
  });

  final WidgetBuilder? ownerDestinationBuilder;
  final WidgetBuilder? adminDestinationBuilder;

  /// Menentukan layar tujuan setelah login berdasarkan peran pengguna.
  static Widget buildRoleDestination(
    AuthProvider authProvider, {
    WidgetBuilder? ownerDestinationBuilder,
    WidgetBuilder? adminDestinationBuilder,
  }) {
    if (authProvider.isAdmin) {
      if (adminDestinationBuilder != null) {
        return Builder(builder: adminDestinationBuilder);
      }
      return const AdminDashboardScreen();
    }
    if (ownerDestinationBuilder != null) {
      return Builder(builder: ownerDestinationBuilder);
    }
    return const OwnerDashboardScreen();
  }

  /// Memvalidasi format email dasar.
  static String? validateEmail(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Email wajib diisi';
    }
    if (!trimmed.contains('@') || !trimmed.contains('.')) {
      return 'Format email tidak valid';
    }
    return null;
  }

  /// Memvalidasi panjang password minimal 6 karakter.
  static String? validatePassword(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Password wajib diisi';
    }
    if (raw.length < 6) {
      return 'Password minimal 6 karakter';
    }
    return null;
  }

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthProvider authProvider) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final success = await authProvider.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!success || !mounted) {
      return;
    }

    final destination = LoginScreen.buildRoleDestination(
      authProvider,
      ownerDestinationBuilder: widget.ownerDestinationBuilder,
      adminDestinationBuilder: widget.adminDestinationBuilder,
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Masuk')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Masuk Pemilik / Admin',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text('Kelola data kos Anda dengan akun terdaftar.'),
              const SizedBox(height: 20),
              if (authProvider.errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    authProvider.errorMessage!,
                    style: TextStyle(color: colors.onErrorContainer),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                key: const Key('login_email_field'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                validator: LoginScreen.validateEmail,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('login_password_field'),
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
                validator: LoginScreen.validatePassword,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: authProvider.isLoading
                    ? null
                    : () => _submit(authProvider),
                child: authProvider.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Masuk'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: authProvider.isLoading
                    ? null
                    : () {
                        authProvider.clearError();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => RegisterScreen(
                              ownerDestinationBuilder:
                                  widget.ownerDestinationBuilder,
                            ),
                          ),
                        );
                      },
                child: const Text('Belum punya akun? Daftar Pemilik'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
