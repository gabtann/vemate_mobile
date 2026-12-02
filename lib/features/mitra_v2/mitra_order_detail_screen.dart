import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/models/app_user.dart';
import '../../data/models/order.dart';
import '../../data/order_transitions.dart';
import '../../data/repositories/order_repository.dart'
    show OrderAccessException, OrderRepository;

class MitraOrderDetailScreen extends StatefulWidget {
  const MitraOrderDetailScreen({super.key});

  @override
  State<MitraOrderDetailScreen> createState() => _MitraOrderDetailScreenState();
}

class _MitraOrderDetailScreenState extends State<MitraOrderDetailScreen> {
  Future<Order>? _order;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    final services = AppServices.of(context);
    final user = services.currentUser.value;
    if (args is int && user != null && user.role == AppUser.roleMitra) {
      _order ??= _load(services.orders, args, user.id);
    }
  }

  Future<Order> _load(
    OrderRepository repository,
    int orderId,
    int partnerId,
  ) async {
    final incoming = await repository.listIncomingForPartner(partnerId);
    for (final order in incoming) {
      if (order.orderId == orderId) return order;
    }
    final history = await repository.listHistoryForPartner(partnerId);
    for (final order in history) {
      if (order.orderId == orderId) return order;
    }
    throw const OrderAccessException('Pesanan tidak tersedia untuk mitra ini.');
  }

  void _refresh(OrderRepository repository, int orderId, int partnerId) {
    setState(() {
      _order = _load(repository, orderId, partnerId);
    });
  }

  Future<void> _run(
    Future<Order> Function() action,
    VoidCallback refresh, {
    bool closeOnSuccess = false,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final updated = await action();
      if (!mounted) return;
      if (closeOnSuccess) {
        Navigator.of(context).pop();
        return;
      }
      setState(() {
        _order = Future.value(updated);
      });
    } on InvalidTransitionException {
      if (!mounted) return;
      _message('Status pesanan berubah. Data dimuat ulang.');
      refresh();
    } on OrderAccessException {
      if (!mounted) return;
      _message('Pesanan sudah tidak tersedia untuk akun ini.');
      refresh();
    } catch (_) {
      if (mounted) _message('Aksi gagal. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _openInvoice(Order order, VoidCallback refresh) async {
    await Navigator.of(context)
        .pushNamed(AppRoutes.mitraInvoiceForm, arguments: order.orderId);
    if (mounted) refresh();
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final services = AppServices.of(context);
    final user = services.currentUser.value;
    if (args is! int || user == null || user.role != AppUser.roleMitra) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Order')),
        body: const Center(child: Text('Pesanan tidak tersedia.')),
      );
    }

    final repository = services.orders;
    final partnerId = user.id;
    void refresh() => _refresh(repository, args, partnerId);

    return Scaffold(
      appBar: AppBar(
        title: Text('Pesanan #$args'),
        actions: [
          IconButton(
            tooltip: 'Segarkan',
            onPressed: _busy ? null : refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<Order>(
        future: _order,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final order = snapshot.data;
          if (snapshot.hasError || order == null) {
            return Center(
              child: TextButton(
                onPressed: refresh,
                child: const Text('Pesanan tidak dapat dimuat. Coba lagi'),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.assignment_outlined),
                      title: Text(order.statusLabel),
                    ),
                    ListTile(
                      leading: const Icon(Icons.two_wheeler),
                      title: Text('${order.motor.brand} ${order.motor.model}'),
                      subtitle: Text(order.packageCode.replaceAll('_', ' ')),
                    ),
                    ListTile(
                      leading: const Icon(Icons.location_on_outlined),
                      title: Text(order.location.address),
                    ),
                    if (order.problemNote case final complaint?
                        when complaint.trim().isNotEmpty)
                      ListTile(
                        title: const Text('Keluhan'),
                        subtitle: Text(complaint),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_busy) const LinearProgressIndicator(),
              if (order.status == OrderTransitions.menungguMitra) ...[
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => repository.acceptByPartner(
                            order.orderId,
                            partnerId,
                          ),
                          refresh,
                        ),
                  child: const Text('Terima Pesanan'),
                ),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => repository.rejectByPartner(
                            order.orderId,
                            partnerId,
                          ),
                          refresh,
                          closeOnSuccess: true,
                        ),
                  child: const Text('Tolak Pesanan'),
                ),
              ],
              if (order.status == OrderTransitions.diterima ||
                  order.status == OrderTransitions.revisi)
                FilledButton(
                  onPressed: _busy ? null : () => _openInvoice(order, refresh),
                  child: Text(
                    order.status == OrderTransitions.revisi
                        ? 'Revisi Invoice'
                        : 'Buat Invoice',
                  ),
                ),
              if (order.status == OrderTransitions.disetujui)
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => repository.startWork(order.orderId, partnerId),
                          refresh,
                        ),
                  child: const Text('Mulai Pengerjaan'),
                ),
              if (order.status == OrderTransitions.dikerjakan)
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => repository.finishWork(order.orderId, partnerId),
                          refresh,
                        ),
                  child: const Text('Selesaikan Pengerjaan'),
                ),
            ],
          );
        },
      ),
    );
  }
}
