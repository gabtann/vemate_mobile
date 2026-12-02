import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../data/models/admin_stats.dart';
import '../../data/repositories/order_repository.dart';

/// Kelola Mitra untuk Admin (v2).
/// Menampilkan daftar mitra dan mengaktifkan/menonaktifkan akun mitra.
class AdminPartnerScreen extends StatefulWidget {
  const AdminPartnerScreen({super.key});

  @override
  State<AdminPartnerScreen> createState() => _AdminPartnerScreenState();
}

class _AdminPartnerScreenState extends State<AdminPartnerScreen> {
  Future<List<PartnerSummary>>? _partnersFuture;
  final Set<int> _updatingUserIds = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _partnersFuture ??= AppServices.of(context).admin.partners();
  }

  Future<void> _refresh() async {
    final future = AppServices.of(context).admin.partners();
    setState(() {
      _partnersFuture = future;
    });
    await future;
  }

  Future<void> _toggleActive(PartnerSummary partner, bool active) async {
    final user = partner.user;
    if (_updatingUserIds.contains(user.id)) return;

    setState(() => _updatingUserIds.add(user.id));

    try {
      final admin = AppServices.of(context).admin;
      await admin.setPartnerActive(user.id, active);
      if (!mounted) return;
      final refreshed = admin.partners();
      setState(() {
        _partnersFuture = refreshed;
      });
      await refreshed;
      if (!mounted) return;
      _showMessage(
        '${user.name} ${active ? 'diaktifkan' : 'dinonaktifkan'}.',
      );
    } on InvalidTransitionException catch (error) {
      if (!mounted) return;
      _showMessage(error.toString());
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal mengubah status mitra.');
    } finally {
      if (mounted) {
        setState(() => _updatingUserIds.remove(user.id));
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Mitra'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Segarkan',
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: FutureBuilder<List<PartnerSummary>>(
            future: _partnersFuture,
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
                          'Gagal memuat daftar mitra.',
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

              final partners = snapshot.data ?? const <PartnerSummary>[];
              if (partners.isEmpty) {
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    children: [
                      const SizedBox(height: 120),
                      Center(
                        child: Text(
                          'Belum ada data mitra.',
                          style: textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: partners.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final partner = partners[index];
                    final user = partner.user;
                    final isUpdating = _updatingUserIds.contains(user.id);

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: colorScheme.outline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user.name,
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      user.phone,
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: user.isActive
                                      ? colorScheme.secondary
                                      : colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  user.isActive ? 'Aktif' : 'Nonaktif',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: user.isActive
                                        ? colorScheme.onSecondary
                                        : colorScheme.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${partner.completedOrders} order selesai',
                                style: textTheme.bodySmall,
                              ),
                              Text(
                                'Pendapatan ${_rupiah(partner.earnings)}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Divider(height: 20, color: colorScheme.outline),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Izinkan akses masuk',
                                style: textTheme.bodyMedium,
                              ),
                              Switch(
                                value: user.isActive,
                                onChanged: isUpdating
                                    ? null
                                    : (val) => _toggleActive(partner, val),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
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
