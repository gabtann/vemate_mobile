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
    return FutureBuilder<Order>(
      future: _order,
      builder: (context, snapshot) {
        final order = snapshot.data;
        final isCancelled = order?.status == 'dibatalkan';

        if (order?.statusLabel == 'Selesai' || isCancelled) {
          return Scaffold(
            backgroundColor: const Color(0xFFEBE5F1),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: CustomScrollView(
                    slivers: [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'vemate',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF321C5E),
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Expanded(
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircleAvatar(
                                        radius: 44,
                                        backgroundColor: Color(0xFF321C5E),
                                        child: Icon(
                                          isCancelled
                                              ? Icons.close_rounded
                                              : Icons.check_rounded,
                                          size: 48,
                                          color: Colors.white,
                                        ),
                                      ),
                                      SizedBox(height: 16),
                                      Text(
                                        isCancelled
                                            ? 'Pesanan Dibatalkan'
                                            : 'Pesanan Selesai',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Color(0xFF321C5E),
                                          fontSize: 26,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        isCancelled
                                            ? 'Pesananmu dibatalkan tanpa biaya.'
                                            : 'Terima kasih telah menggunakan Vemate!',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Color(0xFF321C5E),
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              FilledButton(
                                onPressed: () {
                                  Navigator.of(context).maybePop();
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFFFA003),
                                  foregroundColor: const Color(0xFF321C5E),
                                  minimumSize: const Size.fromHeight(48),
                                ),
                                child: const Text(
                                  'Kembali ke Beranda',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Status Order')),
          body: Center(
            child: snapshot.hasError
                ? const Text('Gagal memuat order')
                : order == null
                ? const CircularProgressIndicator()
                : Text(order.statusLabel),
          ),
        );
      },
    );
  }
}
