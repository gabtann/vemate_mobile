import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/fake/fake_repositories.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _busy = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login({String? phone, String? password}) async {
    if (_busy) return;
    if (phone == null && !_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    final services = AppServices.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final user = await services.auth.login(
        phone: phone ?? _phoneController.text.trim(),
        password: password ?? _passwordController.text,
      );
      services.currentUser.value = user;
      navigator.pushReplacementNamed(AppRoutes.homeFor(user.role));
    } on AuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal masuk. Silakan coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (phone.isEmpty) return 'Nomor HP wajib diisi.';
    if (digits.length < 8 || digits.length > 15) {
      return 'Masukkan nomor HP yang valid.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Image.asset(
                      'assets/images/brand/logo-vemate-purple.png',
                      width: 156,
                      height: 48,
                      fit: BoxFit.contain,
                      semanticLabel: 'Vemate',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Selamat datang',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Masuk untuk mendapatkan layanan terbaik untuk motormu.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      validator: _validatePhone,
                      decoration: const InputDecoration(
                        labelText: 'Nomor HP',
                        hintText: 'Contoh: 081234567890',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      validator: (value) => value == null || value.isEmpty
                          ? 'Password wajib diisi.'
                          : null,
                      onFieldSubmitted: (_) => _login(),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _busy ? null : () => _login(),
                      child: _busy
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Masuk'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      key: const Key('login_daftar'),
                      onPressed: _busy
                          ? null
                          : () =>
                                Navigator.of(context)
                                    .pushNamed(AppRoutes.register),
                      child: const Text('Belum punya akun? Daftar'),
                    ),
                    const SizedBox(height: 4),
                    Divider(color: colors.outline),
                    const SizedBox(height: 8),
                    Text(
                      'Akses demo',
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('login_demo_pelanggan'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              textStyle: textTheme.labelSmall,
                            ),
                            onPressed: _busy
                                ? null
                                : () => _login(
                                    phone: DemoAccounts.pelangganPhone,
                                    password: DemoAccounts.pelangganPassword,
                                  ),
                            icon: const Icon(Icons.person_outline, size: 18),
                            label: const Text('Pelanggan'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('login_demo_mitra'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              textStyle: textTheme.labelSmall,
                            ),
                            onPressed: _busy
                                ? null
                                : () => _login(
                                    phone: DemoAccounts.mitraAPhone,
                                    password: DemoAccounts.mitraPassword,
                                  ),
                            icon: const Icon(Icons.handyman_outlined, size: 18),
                            label: const Text('Mitra'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('login_demo_admin'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              textStyle: textTheme.labelSmall,
                            ),
                            onPressed: _busy
                                ? null
                                : () => _login(
                                    phone: DemoAccounts.adminPhone,
                                    password: DemoAccounts.adminPassword,
                                  ),
                            icon: const Icon(
                              Icons.admin_panel_settings_outlined,
                              size: 18,
                            ),
                            label: const Text('Admin'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      key: const Key('login_prototipe_lama'),
                      onPressed: _busy
                          ? null
                          : () =>
                                Navigator.of(context)
                                    .pushNamed(AppRoutes.rolePicker),
                      child: const Text('Prototipe lama (pilih peran)'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
