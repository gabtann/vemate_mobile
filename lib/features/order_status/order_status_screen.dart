import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/models/order.dart';
import '../cancel/cancel_dialog.dart';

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

  void _refreshOrder() {
    final request = AppServices.apiOf(context).getOrder();
    setState(() {
      _order = request;
    });
  }

  Future<void> _openStatusRoute(String route) async {
    await Navigator.of(context).pushNamed(route);
    if (!mounted) return;
    _refreshOrder();
  }

  Future<void> _openCancelDialog(Order order) async {
    final cancelled = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CancelDialog(order: order),
    );

    if (!mounted || cancelled != true) return;
    _refreshOrder();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Order>(
      future: _order,
      builder: (context, snapshot) {
        final order = snapshot.data;
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final isCancelled = order?.status == 'dibatalkan';
        final isCancelledAfterDeparture =
            order?.status == 'menunggu_pembayaran' &&
            order?.cancel?.kind == 'setelah_berangkat';

        if (!isLoading &&
            order != null &&
            (order.statusLabel == 'Selesai' ||
                isCancelled ||
                isCancelledAfterDeparture)) {
          final showCancelled = isCancelled || isCancelledAfterDeparture;
          final canPay =
              isCancelledAfterDeparture && order.actions.contains('pay');
          final fee = order.amounts.cancelFee.toString().replaceAllMapped(
            RegExp(r'\B(?=(\d{3})+(?!\d))'),
            (_) => '.',
          );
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
                                        backgroundColor: const Color(
                                          0xFF321C5E,
                                        ),
                                        child: Icon(
                                          showCancelled
                                              ? Icons.close_rounded
                                              : Icons.check_rounded,
                                          size: 48,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        showCancelled
                                            ? 'Pesanan Dibatalkan'
                                            : 'Pesanan Selesai',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Color(0xFF321C5E),
                                          fontSize: 26,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        isCancelledAfterDeparture
                                            ? 'Pesanan dibatalkan setelah mitra berangkat.'
                                            : isCancelled
                                            ? 'Pesananmu dibatalkan tanpa biaya.'
                                            : 'Terima kasih telah menggunakan Vemate!',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Color(0xFF321C5E),
                                          fontSize: 14,
                                        ),
                                      ),
                                      if (isCancelledAfterDeparture) ...[
                                        const SizedBox(height: 16),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFFFEE),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              const Expanded(
                                                child: Text('Biaya pembatalan'),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Rp$fee',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              if (!isCancelledAfterDeparture || canPay)
                                FilledButton(
                                  onPressed: () {
                                    if (canPay) {
                                      _openStatusRoute(AppRoutes.payment);
                                    } else {
                                      Navigator.of(context).maybePop();
                                    }
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFFFA003),
                                    foregroundColor: const Color(0xFF321C5E),
                                    minimumSize: const Size.fromHeight(48),
                                  ),
                                  child: Text(
                                    canPay
                                        ? 'Bayar Biaya Pembatalan'
                                        : 'Kembali ke Beranda',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              if (isCancelledAfterDeparture)
                                TextButton(
                                  onPressed: _refreshOrder,
                                  child: const Text('Segarkan'),
                                ),
                              if (isCancelledAfterDeparture)
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(context).maybePop();
                                  },
                                  child: const Text(
                                    'Kembali ke Beranda',
                                    style: TextStyle(
                                      color: Color(0xFF321C5E),
                                      fontWeight: FontWeight.w700,
                                    ),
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
          appBar: AppBar(
            title: const Text('Status Order'),
            actions: [
              TextButton(
                onPressed: isLoading ? null : _refreshOrder,
                child: const Text('Segarkan'),
              ),
            ],
          ),
          body: Center(
            child: isLoading
                ? const CircularProgressIndicator()
                : snapshot.hasError
                ? const Text('Gagal memuat order')
                : order == null
                ? const Text('Data pesanan belum tersedia')
                : ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(order.statusLabel, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      if (order.actions.contains('decide_invoice'))
                        FilledButton(
                          onPressed: () => _openStatusRoute(AppRoutes.invoice),
                          child: const Text('Lihat Invoice'),
                        ),
                      if (order.actions.contains('pay'))
                        FilledButton(
                          onPressed: () => _openStatusRoute(AppRoutes.payment),
                          child: const Text('Bayar'),
                        ),
                      if (order.actions.contains('cancel'))
                        OutlinedButton(
                          onPressed: () => _openCancelDialog(order),
                          child: const Text('Batalkan Pesanan'),
                        ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
