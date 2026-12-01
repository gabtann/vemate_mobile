import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/fake/fake_repositories.dart';

/// Layar masuk v2. Fase A: tombol masuk demo per peran.
/// TODO: form nomor HP + password (fase B).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;

  Future<void> _loginDemo(String phone, String password) async {
    if (_busy) return;
    setState(() => _busy = true);
    final services = AppServices.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final user = await services.auth.login(phone: phone, password: password);
      services.currentUser.value = user;
      navigator.pushReplacementNamed(AppRoutes.homeFor(user.role));
    } on AuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Masuk')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Masuk demo (fase A)', style: textTheme.titleMedium),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('login_demo_pelanggan'),
            onPressed: _busy
                ? null
                : () => _loginDemo(DemoAccounts.pelangganPhone,
                    DemoAccounts.pelangganPassword),
            child: const Text('Masuk demo sebagai Pelanggan'),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('login_demo_mitra'),
            onPressed: _busy
                ? null
                : () => _loginDemo(
                    DemoAccounts.mitraAPhone, DemoAccounts.mitraPassword),
            child: const Text('Masuk demo sebagai Mitra'),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('login_demo_admin'),
            onPressed: _busy
                ? null
                : () => _loginDemo(
                    DemoAccounts.adminPhone, DemoAccounts.adminPassword),
            child: const Text('Masuk demo sebagai Admin'),
          ),
          const SizedBox(height: 24),
          TextButton(
            key: const Key('login_daftar'),
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.register),
            child: const Text('Belum punya akun? Daftar'),
          ),
          TextButton(
            key: const Key('login_prototipe_lama'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.rolePicker),
            child: const Text('Prototipe lama (pilih peran)'),
          ),
        ],
      ),
    );
  }
}
