import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/models/order.dart';

/// Daftar semua order untuk Admin (v2).
/// Mengambil data lewat `orders.listAll()` dan membuka `/admin-v2/order`.
class AdminOrderListScreen extends StatefulWidget {
  const AdminOrderListScreen({super.key});

  @override
  State<AdminOrderListScreen> createState() => _AdminOrderListScreenState();
}

class _AdminOrderListScreenState extends State<AdminOrderListScreen> {
  static const _filters = <(String? status, String label)>[
    (null, 'Semua'),
    ('menunggu_mitra', 'Menunggu Mitra'),
    ('menunggu_pembayaran', 'Menunggu Bayar'),
    ('selesai', 'Selesai'),
    ('dibatalkan', 'Dibatalkan'),
  ];

  String? _selectedStatus;
  Future<List<Order>>? _ordersFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ordersFuture ??=
        AppServices.of(context).orders.listAll(status: _selectedStatus);
  }

  Future<void> _refresh() async {
    final future =
        AppServices.of(context).orders.listAll(status: _selectedStatus);
    setState(() {
      _ordersFuture = future;
    });
    await future;
  }

  void _selectFilter(String? status) {
    if (_selectedStatus == status) return;
    setState(() {
      _selectedStatus = status;
      _ordersFuture =
          AppServices.of(context).orders.listAll(status: _selectedStatus);
    });
  }

  Future<void> _openDetail(int orderId) async {
    await Navigator.of(context).pushNamed(
      AppRoutes.adminOrderDetail,
      arguments: orderId,
    );
    if (mounted) {
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Semua Order'),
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
                    final (status, label) = _filters[index];
                    final selected = _selectedStatus == status;
                    return ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) => _selectFilter(status),
                    );
                  },
                ),
              ),
              Expanded(
                child: FutureBuilder<List<Order>>(
                  future: _ordersFuture,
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
                                'Gagal memuat daftar order.',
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

                    final orders = snapshot.data ?? const <Order>[];
                    if (orders.isEmpty) {
                      return RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView(
                          children: [
                            const SizedBox(height: 120),
                            Center(
                              child: Text(
                                'Belum ada order pada filter ini.',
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
                        itemCount: orders.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final order = orders[index];
                          return _OrderCard(
                            order: order,
                            colorScheme: colorScheme,
                            theme: theme,
                            onTap: () => _openDetail(order.orderId),
                            formattedTime: _formatLocalTime(order.updatedAt),
                            formattedTotal: order.amounts.totalDue == null
                                ? 'Belum tersedia'
                                : _rupiah(order.amounts.totalDue!),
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

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.colorScheme,
    required this.theme,
    required this.onTap,
    required this.formattedTime,
    required this.formattedTotal,
  });

  final Order order;
  final ColorScheme colorScheme;
  final ThemeData theme;
  final VoidCallback onTap;
  final String formattedTime;
  final String formattedTotal;

  @override
  Widget build(BuildContext context) {
    final textTheme = theme.textTheme;
    final hasPendingPayment = order.payment?.status == 'pending';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: hasPendingPayment
                ? colorScheme.secondary
                : colorScheme.outline,
            width: hasPendingPayment ? 1.5 : 1,
          ),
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
                    color: hasPendingPayment
                        ? colorScheme.secondary
                        : colorScheme.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    hasPendingPayment
                        ? 'Perlu Konfirmasi Bayar'
                        : order.statusLabel,
                    style: textTheme.labelSmall?.copyWith(
                      color: hasPendingPayment
                          ? colorScheme.onSecondary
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
                Text(
                  formattedTime,
                  style: textTheme.bodySmall,
                ),
                Text(
                  formattedTotal,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
