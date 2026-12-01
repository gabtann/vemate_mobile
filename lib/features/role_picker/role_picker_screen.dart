import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../app/theme.dart';

/// Layar awal untuk memilih peran pengguna dalam demo Vemate.
class RolePickerScreen extends StatefulWidget {
  const RolePickerScreen({super.key});

  @override
  State<RolePickerScreen> createState() => _RolePickerScreenState();
}

class _RolePickerScreenState extends State<RolePickerScreen> {
  /// Dipanggil setelah layar yang dibuka dari sini ditutup, supaya tombol
  /// "Lihat pesanan berjalan" muncul bila order sudah dibuat.
  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final hasOrder = AppServices.of(context).store.hasPlacedOrder;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            VemateSpacing.pageHorizontal,
            24,
            VemateSpacing.pageHorizontal,
            32,
          ),
          children: [
            _buildHeader(),
            const SizedBox(height: 48),
            _buildIntroduction(),
            const SizedBox(height: 28),
            _RoleCard(
              key: const Key('role_pelanggan'),
              icon: Icons.person_outline_rounded,
              title: 'Pelanggan',
              subtitle: 'Pesan layanan dan pantau order',
              route: AppRoutes.paket,
              onReturn: _refresh,
              iconBackground: VemateColors.paleLavender,
            ),
            const SizedBox(height: 14),
            _RoleCard(
              key: const Key('role_mitra'),
              icon: Icons.handyman_outlined,
              title: 'Mitra',
              subtitle: 'Terima order dan kerjakan layanan',
              route: AppRoutes.mitra,
              onReturn: _refresh,
              isSimulation: true,
              iconBackground: const Color(0xFFF3EAFB),
            ),
            const SizedBox(height: 14),
            _RoleCard(
              key: const Key('role_admin'),
              icon: Icons.admin_panel_settings_outlined,
              title: 'Admin',
              subtitle: 'Verifikasi pembayaran dan kelola order',
              route: AppRoutes.admin,
              onReturn: _refresh,
              isSimulation: true,
              iconBackground: const Color(0xFFFFF1D9),
              iconColor: VemateColors.deepPurple,
            ),
            if (hasOrder) ...[
              const SizedBox(height: 20),
              OutlinedButton.icon(
                key: const Key('role_lihat_pesanan'),
                onPressed: () async {
                  await Navigator.of(context).pushNamed(AppRoutes.orderStatus);
                  _refresh();
                },
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Lihat pesanan berjalan'),
              ),
            ],
            const SizedBox(height: 32),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: VemateColors.deepPurple,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.two_wheeler_rounded,
            color: VemateColors.warmOffWhite,
            size: 23,
          ),
        ),
        const SizedBox(width: 12),
        const Text('vemate', style: VemateTextStyles.logoWordmark),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: VemateColors.warmOffWhite,
            borderRadius: BorderRadius.circular(VemateRadius.full),
            border: Border.all(color: VemateColors.lightPurple),
          ),
          child: const Row(
            children: [
              Icon(Icons.circle, color: VemateColors.success, size: 8),
              SizedBox(width: 7),
              Text('DEMO APP', style: VemateTextStyles.labelSmall),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIntroduction() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: VemateColors.lightPurple.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(VemateRadius.full),
          ),
          child: const Text(
            'SELAMAT DATANG',
            style: VemateTextStyles.labelSmall,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Lanjutkan sebagai\napa hari ini?',
          style: VemateTextStyles.displayLargeMobile,
        ),
        const SizedBox(height: 12),
        const Text(
          'Pilih peran untuk mulai menggunakan layanan Vemate.',
          style: VemateTextStyles.bodyMedium,
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return const Column(
      children: [
        Divider(color: VemateColors.lightPurple),
        SizedBox(height: 16),
        Text(
          'Vemate • Your Vehicle Care Partner',
          textAlign: TextAlign.center,
          style: VemateTextStyles.bodySmall,
        ),
      ],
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
    required this.iconBackground,
    this.iconColor = VemateColors.deepPurple,
    this.isSimulation = false,
    this.onReturn,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;
  final Color iconBackground;
  final Color iconColor;
  final bool isSimulation;
  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: VemateColors.warmOffWhite,
      borderRadius: BorderRadius.circular(VemateRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(VemateRadius.card),
        onTap: () async {
          await Navigator.of(context).pushNamed(route);
          onReturn?.call();
        },
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(VemateRadius.card),
            border: Border.all(
              color: VemateColors.lightPurple.withValues(alpha: 0.7),
            ),
            boxShadow: const [VemateShadows.card],
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(icon, color: iconColor, size: 27),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: VemateTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(subtitle, style: VemateTextStyles.bodySmall),
                    if (isSimulation) ...[
                      const SizedBox(height: 9),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: VemateColors.paleLavender,
                          borderRadius: BorderRadius.circular(
                            VemateRadius.full,
                          ),
                        ),
                        child: const Text(
                          'SIMULASI',
                          style: VemateTextStyles.labelSmall,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: VemateColors.mediumPurple,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
