import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/models/admin_stats.dart';

/// Dasbor Admin (v2).
/// Menampilkan statistik order, omzet, fee 10%, dan navigasi ke fitur admin.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Future<AdminStats>? _statsFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _statsFuture ??= AppServices.of(context).admin.stats();
  }

  void _refresh() {
    setState(() {
      _statsFuture = AppServices.of(context).admin.stats();
    });
  }

  Future<void> _openRoute(String route) async {
    await Navigator.of(context).pushNamed(route);
    if (mounted) _refresh();
  }

  Future<void> _logout() async {
    final services = AppServices.of(context);
    await services.auth.logout();
    services.currentUser.value = null;
    if (!mounted) return;
    await Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final user = AppServices.of(context).currentUser.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dasbor Admin'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Segarkan',
          ),
          IconButton(
            key: const Key('logout'),
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Keluar',
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: FutureBuilder<AdminStats>(
            future: _statsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Gagal memuat statistik admin.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _refresh,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final stats = snapshot.data;
              if (stats == null) {
                return const Center(child: Text('Statistik belum tersedia.'));
              }

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Halo, ${user?.name ?? 'Admin'}',
                          style: textTheme.headlineMedium?.copyWith(
                            color: colorScheme.onPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ringkasan operasional Vemate',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Total Order',
                          value: '${stats.totalOrders}',
                          icon: Icons.receipt_long_rounded,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          label: 'Order Aktif',
                          value: '${stats.activeOrders}',
                          icon: Icons.pending_actions_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Order Selesai',
                          value: '${stats.completedOrders}',
                          icon: Icons.check_circle_outline_rounded,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          label: 'Fee Vemate (10%)',
                          value: _rupiah(stats.vemateFee),
                          icon: Icons.savings_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _StatCard(
                    label: 'Omzet Kotor (Order Selesai)',
                    value: _rupiah(stats.grossRevenue),
                    icon: Icons.payments_outlined,
                    highlight: true,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Menu Kelola',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _MenuCard(
                    icon: Icons.list_alt_rounded,
                    title: 'Semua Order',
                    subtitle: 'Pantau order, konfirmasi/tolak bayar, batalkan',
                    onTap: () => _openRoute(AppRoutes.adminOrders),
                  ),
                  const SizedBox(height: 10),
                  _MenuCard(
                    icon: Icons.engineering_outlined,
                    title: 'Kelola Mitra',
                    subtitle: 'Aktifkan atau nonaktifkan akun mitra',
                    onTap: () => _openRoute(AppRoutes.adminPartners),
                  ),
                  const SizedBox(height: 10),
                  _MenuCard(
                    icon: Icons.build_circle_outlined,
                    title: 'Kelola Harga Paket',
                    subtitle: 'Atur harga awal paket layanan',
                    onTap: () => _openRoute(AppRoutes.adminPackages),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _rupiah(int amount) {
    final grouped = amount.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        );
    return 'Rp$grouped';
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlight ? colorScheme.secondary : theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlight ? colorScheme.secondary : colorScheme.outline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: highlight ? colorScheme.onSecondary : colorScheme.primary,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: highlight ? colorScheme.onSecondary : colorScheme.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: highlight
                  ? colorScheme.onSecondary
                  : textTheme.bodySmall?.color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colorScheme.outline),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: colorScheme.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: textTheme.bodySmall),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: colorScheme.primary),
          ],
        ),
      ),
    );
  }
}
