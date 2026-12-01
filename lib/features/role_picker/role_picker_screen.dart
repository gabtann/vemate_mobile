import 'package:flutter/material.dart';

import '../../app/app.dart';

/// Layar awal: memilih peran untuk demo (simulasi).
class RolePickerScreen extends StatelessWidget {
  const RolePickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Vemate')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Pilih peran (simulasi)', style: textTheme.titleMedium),
          const SizedBox(height: 16),
          _RoleCard(
            key: const Key('role_pelanggan'),
            icon: Icons.person_outline,
            title: 'Pelanggan',
            subtitle: 'Pesan layanan dan pantau order',
            route: AppRoutes.paket,
          ),
          _RoleCard(
            key: const Key('role_mitra'),
            icon: Icons.build_outlined,
            title: 'Mitra',
            subtitle: 'Terima order dan kerjakan',
            route: AppRoutes.mitra,
          ),
          _RoleCard(
            key: const Key('role_admin'),
            icon: Icons.admin_panel_settings_outlined,
            title: 'Admin',
            subtitle: 'Verifikasi pembayaran dan kelola order',
            route: AppRoutes.admin,
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).pushNamed(route),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(icon, size: 40),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(subtitle, style: textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
