import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/models/app_user.dart';
import '../../data/models/order.dart';
import '../../data/order_transitions.dart';

class MitraHistoryScreen extends StatefulWidget {
  const MitraHistoryScreen({super.key});

  @override
  State<MitraHistoryScreen> createState() => _MitraHistoryScreenState();
}

class _MitraHistoryScreenState extends State<MitraHistoryScreen> {
  Future<List<Order>>? _orders;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final services = AppServices.of(context);
    final user = services.currentUser.value;
    if (user != null && user.role == AppUser.roleMitra) {
      _orders ??= services.orders.listHistoryForPartner(user.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final user = services.currentUser.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Mitra')),
      body: user == null || user.role != AppUser.roleMitra
          ? const Center(child: Text('Masuk dengan akun mitra.'))
          : FutureBuilder<List<Order>>(
              future: _orders,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: () => setState(() {
                        _orders = services.orders.listHistoryForPartner(
                          user.id,
                        );
                      }),
                      child: const Text('Riwayat gagal dimuat. Coba lagi'),
                    ),
                  );
                }

                final orders = [...snapshot.data!]
                  ..sort(
                    (first, second) =>
                        second.updatedAt.compareTo(first.updatedAt),
                  );
                final completed = orders.where(
                  (order) => order.status == OrderTransitions.selesai,
                );
                final total = completed.fold(
                  0,
                  (sum, order) => sum + order.amounts.itemsApproved,
                );
                final localizations = MaterialLocalizations.of(context);
                final formattedTotal = localizations
                    .formatDecimal(total)
                    .replaceAll(',', '.');
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.payments_outlined),
                        title: Text('Rp$formattedTotal'),
                        subtitle: const Text(
                          'Total nilai item jasa dari pesanan selesai',
                        ),
                      ),
                    ),
                    if (orders.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Belum ada pesanan selesai atau dibatalkan.',
                        ),
                      ),
                    for (final order in orders)
                      Card(
                        child: ListTile(
                          title: Text('Pesanan #${order.orderId}'),
                          subtitle: Text(
                            '${order.statusLabel} · '
                            '${localizations.formatCompactDate(order.updatedAt.toLocal())}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.mitraOrderDetail,
                            arguments: order.orderId,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}
