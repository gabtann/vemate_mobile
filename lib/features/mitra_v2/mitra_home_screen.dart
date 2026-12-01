import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/models/app_user.dart';
import '../../data/models/order.dart';
import '../../data/order_transitions.dart';
import '../common/coming_soon.dart';

class MitraHomeScreen extends StatelessWidget {
  const MitraHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    return ValueListenableBuilder<AppUser?>(
      valueListenable: services.currentUser,
      builder: (context, user, _) {
        if (user == null || user.role != AppUser.roleMitra) {
          return Scaffold(
            appBar: AppBar(title: const Text('Order Masuk')),
            body: const Center(child: Text('Masuk dengan akun mitra.')),
          );
        }
        return _MitraOrders(key: ValueKey(user.id), partnerId: user.id);
      },
    );
  }
}

class _MitraOrders extends StatefulWidget {
  const _MitraOrders({super.key, required this.partnerId});

  final int partnerId;

  @override
  State<_MitraOrders> createState() => _MitraOrdersState();
}

class _MitraOrdersState extends State<_MitraOrders> {
  Future<List<Order>>? _orders;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _orders ??= AppServices.of(context).orders
        .listIncomingForPartner(widget.partnerId);
  }

  Future<void> _refresh() async {
    final request = AppServices.of(context).orders
        .listIncomingForPartner(widget.partnerId);
    setState(() {
      _orders = request;
    });
    try {
      await request;
    } catch (_) {
      // The FutureBuilder displays the load error and retry action.
    }
  }

  Future<void> _openOrder(int orderId) async {
    await Navigator.of(context)
        .pushNamed(AppRoutes.mitraOrderDetail, arguments: orderId);
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Masuk'),
        actions: [
          IconButton(
            tooltip: 'Segarkan',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Riwayat Mitra',
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.mitraHistory),
            icon: const Icon(Icons.history),
          ),
          const LogoutButton(),
        ],
      ),
      body: FutureBuilder<List<Order>>(
        future: _orders,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: _refresh,
                child: const Text('Pesanan gagal dimuat. Coba lagi'),
              ),
            );
          }

          final orders = snapshot.data!;
          final incoming = orders.where(
            (order) => order.status == OrderTransitions.menungguMitra,
          );
          final active = orders.where(
            (order) => order.status != OrderTransitions.menungguMitra,
          );
          final textTheme = Theme.of(context).textTheme;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (orders.isEmpty)
                  const Text('Belum ada pesanan masuk atau pesanan aktif.'),
                if (incoming.isNotEmpty) ...[
                  Text('Pesanan baru', style: textTheme.titleMedium),
                  for (final order in incoming) _orderCard(order),
                ],
                if (active.isNotEmpty) ...[
                  if (incoming.isNotEmpty) const SizedBox(height: 16),
                  Text('Pesanan aktif', style: textTheme.titleMedium),
                  for (final order in active) _orderCard(order),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _orderCard(Order order) => Card(
    child: ListTile(
      leading: const Icon(Icons.two_wheeler),
      title: Text(
        'Pesanan #${order.orderId} · ${order.motor.brand} ${order.motor.model}',
      ),
      subtitle: Text('${order.statusLabel}\n${order.location.address}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _openOrder(order.orderId),
    ),
  );
}
