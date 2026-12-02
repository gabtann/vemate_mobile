import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/models/app_user.dart';

class PelangganHomeScreen extends StatelessWidget {
  const PelangganHomeScreen({super.key});

  Future<void> _logout(BuildContext context) async {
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
    }
  }

  void _navigate(BuildContext context, int index) {
    const routes = [
      AppRoutes.pelangganHome,
      AppRoutes.orderHistory,
      AppRoutes.vehicles,
      AppRoutes.profile,
    ];
    if (index != 0) {
      Navigator.of(context).pushReplacementNamed(routes[index]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;
    final user = AppServices.of(context).currentUser.value;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ClipPath(
                clipper: const _HomeHeaderClipper(),
                child: SizedBox(
                  height: 282,
                  child: ColoredBox(color: colors.primary),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    children: [
                      _HomeHeader(user: user, onLogout: () => _logout(context)),
                      const SizedBox(height: 28),
                      Text('Akses cepat', style: textTheme.headlineSmall),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickLink(
                              icon: Icons.two_wheeler_outlined,
                              label: 'Motor saya',
                              onTap: () =>
                                  Navigator.of(context)
                                      .pushNamed(AppRoutes.vehicles),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _QuickLink(
                              icon: Icons.receipt_long_outlined,
                              label: 'Riwayat pesanan',
                              onTap: () =>
                                  Navigator.of(context)
                                      .pushNamed(AppRoutes.orderHistory),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: 0,
          onTap: (index) => _navigate(context, index),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              label: 'Riwayat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.two_wheeler_outlined),
              activeIcon: Icon(Icons.two_wheeler),
              label: 'Motor saya',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.user, required this.onLogout});

  final AppUser? user;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;

    return SizedBox(
      height: 362,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 14,
            left: 0,
            right: 0,
            child: Row(
              children: [
                Image.asset(
                  'assets/images/brand/logo-vemate-cream.png',
                  width: 140,
                  height: 42,
                  fit: BoxFit.contain,
                  alignment: Alignment.centerLeft,
                  semanticLabel: 'Vemate',
                ),
                const Spacer(),
                IconButton(
                  key: const Key('logout'),
                  tooltip: 'Keluar',
                  style: IconButton.styleFrom(
                    foregroundColor: colors.onPrimary,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
          ),
          Positioned(
            top: 76,
            left: 0,
            right: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${user?.name ?? 'Pelanggan'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineLarge?.copyWith(
                    color: colors.onPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.phone ?? 'Senang melihatmu kembali.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onPrimary.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Icon(
                              Icons.handyman_outlined,
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mekanik datang ke lokasimu',
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Pilih layanan dan jadwalkan perbaikan '
                                'dengan mudah.',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('panggil_mekanik'),
                        onPressed: () =>
                            Navigator.of(context)
                                .pushNamed(AppRoutes.orderCreate),
                        icon: const Icon(Icons.build_outlined),
                        label: const Text('Panggil Mekanik'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickLink extends StatelessWidget {
  const _QuickLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: colors.primary, size: 24),
              const SizedBox(height: 12),
              Text(label, style: theme.textTheme.titleSmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeaderClipper extends CustomClipper<Path> {
  const _HomeHeaderClipper();

  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.62)
      ..cubicTo(
        size.width * 0.82,
        size.height * 0.76,
        size.width * 0.67,
        size.height * 0.84,
        size.width * 0.5,
        size.height * 0.78,
      )
      ..cubicTo(
        size.width * 0.31,
        size.height * 0.72,
        size.width * 0.14,
        size.height * 0.87,
        0,
        size.height * 0.74,
      )
      ..close();
  }

  @override
  bool shouldReclip(covariant _HomeHeaderClipper oldClipper) => false;
}
