import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/models/app_user.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _busy = false;

  Future<void> _logout() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu masuk kembali untuk menggunakan akun.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    final services = AppServices.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await services.auth.logout();
      services.currentUser.value = null;
      navigator.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal keluar. Silakan coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _navigate(int index) {
    const routes = [
      AppRoutes.pelangganHome,
      AppRoutes.orderHistory,
      AppRoutes.vehicles,
      AppRoutes.profile,
    ];
    if (index != 3) {
      Navigator.of(context).pushReplacementNamed(routes[index]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ValueListenableBuilder<AppUser?>(
        valueListenable: AppServices.of(context).currentUser,
        builder: (context, user, _) {
          if (user == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Informasi akun tidak tersedia.',
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.of(
                        context,
                      ).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false),
                      child: const Text('Kembali ke login'),
                    ),
                  ],
                ),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 36,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            foregroundColor:
                                theme.colorScheme.onPrimaryContainer,
                            child: const Icon(Icons.person, size: 36),
                          ),
                          const SizedBox(height: 16),
                          Text(user.name, style: textTheme.headlineSmall),
                          const SizedBox(height: 4),
                          Text(user.phone, style: textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Informasi akun', style: textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        _ProfileDetail(
                          icon: Icons.badge_outlined,
                          label: 'Nama lengkap',
                          value: user.name,
                        ),
                        const Divider(height: 1, indent: 64),
                        _ProfileDetail(
                          icon: Icons.phone_outlined,
                          label: 'Nomor HP',
                          value: user.phone,
                        ),
                        const Divider(height: 1, indent: 64),
                        _ProfileDetail(
                          icon: Icons.verified_user_outlined,
                          label: 'Jenis akun',
                          value: _roleLabel(user.role),
                        ),
                        const Divider(height: 1, indent: 64),
                        _ProfileDetail(
                          icon: Icons.calendar_today_outlined,
                          label: 'Terdaftar sejak',
                          value: user.createdAt
                              .toLocal()
                              .toString()
                              .split(' ')
                              .first,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _logout,
                    icon: _busy
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.logout),
                    label: Text(_busy ? 'Keluar...' : 'Keluar dari akun'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 3,
        onTap: _navigate,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Riwayat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.two_wheeler_outlined),
            label: 'Motor saya',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

String _roleLabel(String role) => switch (role) {
  AppUser.roleMitra => 'Mitra',
  AppUser.roleAdmin => 'Admin',
  _ => 'Pelanggan',
};

class _ProfileDetail extends StatelessWidget {
  const _ProfileDetail({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      leading: Icon(icon, color: colors.primary),
      title: Text(label, style: textTheme.bodySmall),
      subtitle: Text(value, style: textTheme.titleSmall),
    );
  }
}
