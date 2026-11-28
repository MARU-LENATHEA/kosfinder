import 'package:flutter/material.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/screens/login_screen.dart';
import 'package:provider/provider.dart';

/// Halaman pendaftaran akun Pemilik kos baru.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.ownerDestinationBuilder});

  final WidgetBuilder? ownerDestinationBuilder;

  /// Memvalidasi nomor WhatsApp minimal 9 digit angka.
  static String? validateWhatsApp(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return 'Nomor WhatsApp wajib diisi';
    }
    if (digits.length < 9) {
      return 'Nomor WhatsApp minimal 9 digit';
    }
    return null;
  }

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _whatsappController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthProvider authProvider) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final success = await authProvider.signUp(
      name: _nameController.text,
      whatsappNumber: _whatsappController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!success || !mounted) {
      return;
    }

    final destination = LoginScreen.buildRoleDestination(
      authProvider,
      ownerDestinationBuilder: widget.ownerDestinationBuilder,
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => destination),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Pemilik')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Buat Akun Pemilik Kos',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text('Daftarkan akun untuk mempublikasikan kos Anda.'),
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
                key: const Key('register_name_field'),
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Lengkap',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Nama lengkap wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('register_wa_field'),
                controller: _whatsappController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor WhatsApp',
                  hintText: '081234567890',
                  border: OutlineInputBorder(),
                ),
                validator: RegisterScreen.validateWhatsApp,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('register_email_field'),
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
                key: const Key('register_password_field'),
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
                    : const Text('Daftar'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: authProvider.isLoading
                    ? null
                    : () {
                        authProvider.clearError();
                        Navigator.of(context).pop();
                      },
                child: const Text('Sudah punya akun? Masuk'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
