import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../data/demo/demo_order_store.dart';
import '../../data/models/order.dart';

class MitraOrderScreen extends StatefulWidget {
  const MitraOrderScreen({super.key});

  @override
  State<MitraOrderScreen> createState() => _MitraOrderScreenState();
}

class _MitraOrderScreenState extends State<MitraOrderScreen> {
  DemoOrderStore? _store;
  Future<Order>? _order;
  bool _isWorking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = AppServices.of(context).store;

    if (_order == null || !identical(_store, store)) {
      _store = store;
      _order = store.current();
    }
  }

  Future<void> _runAction(Future<Order> Function() action) async {
    final store = _store;
    if (store == null || _isWorking) return;

    setState(() => _isWorking = true);

    try {
      final order = await action();
      if (!mounted) return;
      setState(() {
        _order = Future<Order>.value(order);
      });
    } catch (error, stackTrace) {
      debugPrintStack(
        label: 'Aksi Mitra gagal (${error.runtimeType})',
        stackTrace: stackTrace,
        maxFrames: 10,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aksi gagal. Buka ulang layar Mitra dan coba lagi.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isWorking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;

    return Scaffold(
      appBar: AppBar(title: const Text('Mitra')),
      body: FutureBuilder<Order>(
        future: _order,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final order = snapshot.data;
          if (snapshot.hasError || order == null) {
            return const Center(child: Text('Pesanan gagal dimuat'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.two_wheeler),
                  title: Text('Pesanan #${order.orderId}'),
                  subtitle: Text(order.statusLabel),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed:
                    store != null &&
                        !_isWorking &&
                        order.status == 'menunggu_mitra'
                    ? () => _runAction(store.acceptByPartner)
                    : null,
                child: const Text('Terima Pesanan'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed:
                    store != null && !_isWorking && order.status == 'diterima'
                    ? () => _runAction(store.submitInvoice)
                    : null,
                child: const Text('Kirim Invoice'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed:
                    store != null && !_isWorking && order.status == 'disetujui'
                    ? () => _runAction(store.startWork)
                    : null,
                child: const Text('Mulai Pengerjaan'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed:
                    store != null && !_isWorking && order.status == 'dikerjakan'
                    ? () => _runAction(store.finishWork)
                    : null,
                child: const Text('Selesaikan Pengerjaan'),
              ),
            ],
          );
        },
      ),
    );
  }
}
