import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../data/models/order.dart';

/// Langkah 4 + 8: status order dan hasil akhir.
/// TODO Hanz: UI final. Sekarang hanya contoh akses data lewat AppServices.
class OrderStatusScreen extends StatefulWidget {
  const OrderStatusScreen({super.key});

  @override
  State<OrderStatusScreen> createState() => _OrderStatusScreenState();
}

class _OrderStatusScreenState extends State<OrderStatusScreen> {
  Future<Order>? _order;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _order ??= AppServices.apiOf(context).getOrder();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Status Order')),
      body: Center(
        child: FutureBuilder<Order>(
          future: _order,
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Text('Gagal memuat order');
            if (!snapshot.hasData) return const CircularProgressIndicator();
            return Text(snapshot.data!.statusLabel);
          },
        ),
      ),
    );
  }
}
