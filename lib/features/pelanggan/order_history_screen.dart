import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/models/order.dart';
import '../../data/models/review.dart';

/// Riwayat Pesanan Pelanggan (v2).
/// Menampilkan daftar order pelanggan, status ulasan, dan navigasi ke detail
/// order maupun halaman ulasan.
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  static const _filters = <(String key, String label)>[
    ('all', 'Semua'),
    ('active', 'Aktif'),
    ('selesai', 'Selesai'),
    ('dibatalkan', 'Dibatalkan'),
  ];

  String _selectedFilter = 'all';
  int? _loadedUserId;
  Future<({List<Order> orders, Map<int, Review?> reviews})>? _dataFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = AppServices.of(context).currentUser.value;
    if (user != null && (_dataFuture == null || _loadedUserId != user.id)) {
      _loadedUserId = user.id;
      _dataFuture = _loadData(user.id);
    }
  }

  Future<({List<Order> orders, Map<int, Review?> reviews})> _loadData(
    int userId,
  ) async {
    final services = AppServices.of(context);
    final orders = await services.orders.listByCustomer(userId);
    final completedOrders = orders.where((o) => o.status == 'selesai').toList();

    final reviewList = await Future.wait([
      for (final o in completedOrders) services.reviews.forOrder(o.orderId),
    ]);

    final reviewsByOrderId = <int, Review?>{};
    for (var i = 0; i < completedOrders.length; i++) {
      reviewsByOrderId[completedOrders[i].orderId] = reviewList[i];
    }

    return (orders: orders, reviews: reviewsByOrderId);
  }

  Future<void> _refresh() async {
    final user = AppServices.of(context).currentUser.value;
    if (user == null) return;

    final future = _loadData(user.id);
    setState(() {
      _loadedUserId = user.id;
      _dataFuture = future;
    });

    await future;
  }

  Future<void> _openOrderDetail(int orderId) async {
    await Navigator.of(context)
        .pushNamed(AppRoutes.customerOrderDetail, arguments: orderId);

    if (mounted) {
      await _refresh();
    }
  }

  Future<void> _openReview(int orderId) async {
    await Navigator.of(context).pushNamed(AppRoutes.review, arguments: orderId);

    if (mounted) {
      await _refresh();
    }
  }

  void _navigate(int index) {
    const routes = [
      AppRoutes.pelangganHome,
      AppRoutes.orderHistory,
      AppRoutes.vehicles,
      AppRoutes.profile,
    ];

    // Riwayat sudah menjadi halaman aktif.
    if (index == 1) return;

    Navigator.of(context).pushReplacementNamed(routes[index]);
  }

  List<Order> _applyFilter(List<Order> orders) {
    return switch (_selectedFilter) {
      'active' =>
        orders
            .where((o) => o.status != 'selesai' && o.status != 'dibatalkan')
            .toList(),
      'selesai' => orders.where((o) => o.status == 'selesai').toList(),
      'dibatalkan' => orders.where((o) => o.status == 'dibatalkan').toList(),
      _ => orders,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final user = AppServices.of(context).currentUser.value;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Riwayat Pesanan')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Silakan masuk terlebih dahulu untuk melihat riwayat pesanan.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context)
                          .pushReplacementNamed(AppRoutes.login),
                  child: const Text('Ke Halaman Masuk'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Pesanan'),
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
          child: Column(
            children: [
              SizedBox(
                height: 52,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  itemCount: _filters.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final (key, label) = _filters[index];

                    return ChoiceChip(
                      label: Text(label),
                      selected: _selectedFilter == key,
                      onSelected: (_) {
                        setState(() => _selectedFilter = key);
                      },
                    );
                  },
                ),
              ),
              Expanded(
                child:
                    FutureBuilder<
                      ({List<Order> orders, Map<int, Review?> reviews})
                    >(
                      future: _dataFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        if (snapshot.hasError) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Gagal memuat riwayat pesanan.',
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

                        final data = snapshot.data;
                        final filtered = _applyFilter(
                          data?.orders ?? const <Order>[],
                        );
                        final reviews = data?.reviews ?? const <int, Review?>{};

                        if (filtered.isEmpty) {
                          return RefreshIndicator(
                            onRefresh: _refresh,
                            child: ListView(
                              children: [
                                const SizedBox(height: 120),
                                Center(
                                  child: Text(
                                    'Belum ada pesanan pada filter ini.',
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
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final order = filtered[index];
                              final review = reviews[order.orderId];

                              return _HistoryOrderCard(
                                order: order,
                                review: review,
                                theme: theme,
                                colorScheme: colorScheme,
                                formattedTime: _formatLocalTime(
                                  order.updatedAt,
                                ),
                                formattedTotal: order.amounts.totalDue == null
                                    ? 'Belum tersedia'
                                    : _rupiah(order.amounts.totalDue!),
                                onTap: () => _openOrderDetail(order.orderId),
                                onReviewTap: order.status == 'selesai'
                                    ? () => _openReview(order.orderId)
                                    : null,
                              );
                            },
                          ),
                        );
                      },
                    ),
              ),
            ],
          ),
        ),
      ),

      // Bottom Navigation Bar: Riwayat menjadi tab aktif.
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 1,
        onTap: _navigate,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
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
    );
  }

  String _formatLocalTime(DateTime time) {
    final local = time.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '$day/$month/${local.year} $hour:$minute';
  }

  String _rupiah(int amount) {
    final grouped = amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

    return 'Rp$grouped';
  }
}

class _HistoryOrderCard extends StatelessWidget {
  const _HistoryOrderCard({
    required this.order,
    required this.review,
    required this.theme,
    required this.colorScheme,
    required this.formattedTime,
    required this.formattedTotal,
    required this.onTap,
    required this.onReviewTap,
  });

  final Order order;
  final Review? review;
  final ThemeData theme;
  final ColorScheme colorScheme;
  final String formattedTime;
  final String formattedTotal;
  final VoidCallback onTap;
  final VoidCallback? onReviewTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = theme.textTheme;
    final isCompleted = order.status == 'selesai';
    final isCancelled = order.status == 'dibatalkan';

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Order #${order.orderId}',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isCancelled
                        ? colorScheme.errorContainer
                        : colorScheme.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    order.statusLabel,
                    style: textTheme.labelSmall?.copyWith(
                      color: isCancelled
                          ? colorScheme.error
                          : colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${order.motor.brand} ${order.motor.model} • ${order.packageCode}',
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Mitra: ${order.partner?.name ?? 'Belum ada mitra'}',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(formattedTime, style: textTheme.bodySmall),
                Text(
                  formattedTotal,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
            if (isCompleted && onReviewTap != null) ...[
              Divider(height: 22, color: colorScheme.outline),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    review == null
                        ? 'Pesanan selesai, beri ulasan?'
                        : 'Sudah diulas (${review!.rating}/5)',
                    style: textTheme.bodySmall,
                  ),
                  if (review == null)
                    FilledButton(
                      onPressed: onReviewTap,
                      style: FilledButton.styleFrom(
                        backgroundColor: colorScheme.secondary,
                        foregroundColor: colorScheme.onSecondary,
                      ),
                      child: const Text('Beri Ulasan'),
                    )
                  else
                    OutlinedButton(
                      onPressed: onReviewTap,
                      child: const Text('Lihat Ulasan'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
