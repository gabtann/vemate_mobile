import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../data/models/app_user.dart';
import '../../data/models/order.dart';
import '../../data/order_transitions.dart';
import '../../data/repositories/order_repository.dart'
    show OrderAccessException, OrderRepository;

class CustomerOrderDetailScreen extends StatefulWidget {
  const CustomerOrderDetailScreen({super.key});

  @override
  State<CustomerOrderDetailScreen> createState() =>
      _CustomerOrderDetailScreenState();
}

class _CustomerOrderDetailScreenState extends State<CustomerOrderDetailScreen> {
  Future<Order>? _order;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final orderId = ModalRoute.of(context)?.settings.arguments;
    final services = AppServices.of(context);
    final user = services.currentUser.value;
    if (orderId is int && user != null && user.role == AppUser.rolePelanggan) {
      _order ??= _load(services.orders, orderId, user.id);
    }
  }

  Future<Order> _load(
    OrderRepository repository,
    int orderId,
    int customerId,
  ) async {
    final orders = await repository.listByCustomer(customerId);
    for (final order in orders) {
      if (order.orderId == orderId) return order;
    }
    throw const OrderAccessException('Pesanan tidak tersedia untuk akun ini.');
  }

  void _refresh(OrderRepository repository, int orderId, int customerId) {
    setState(() {
      _order = _load(repository, orderId, customerId);
    });
  }

  Future<void> _run(
    Future<Order> Function() action,
    VoidCallback refresh,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final updated = await action();
      if (!mounted) return;
      setState(() {
        _order = Future.value(updated);
      });
    } on InvalidTransitionException {
      if (!mounted) return;
      _message('Status pesanan berubah. Data dimuat ulang.');
      refresh();
    } on OrderAccessException {
      if (!mounted) return;
      _message('Pesanan tidak tersedia untuk akun ini.');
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

  Future<void> _pickPayment(
    OrderRepository repository,
    Order order,
    VoidCallback refresh,
  ) async {
    final method = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Pilih Pembayaran'),
        children: [
          if (order.amounts.totalDue case final total?)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Text('Total pembayaran ${_rupiah(context, total)}'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop('qris'),
            child: const Text('QRIS'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop('cash'),
            child: const Text('Tunai'),
          ),
        ],
      ),
    );
    if (!mounted || method == null) return;
    await _run(() => repository.pay(order.orderId, method), refresh);
  }

  Future<void> _confirmCancel(
    OrderRepository repository,
    Order order,
    int userId,
    VoidCallback refresh,
  ) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _CancelReasonDialog(charge: order.cancelCharge),
    );
    if (!mounted || reason == null) return;
    await _run(
      () => repository.cancel(order.orderId, actorId: userId, reason: reason),
      refresh,
    );
  }

  @override
  Widget build(BuildContext context) {
    final orderId = ModalRoute.of(context)?.settings.arguments;
    final services = AppServices.of(context);
    final user = services.currentUser.value;
    if (orderId is! int || user == null || user.role != AppUser.rolePelanggan) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Pesanan')),
        body: const Center(child: Text('Pesanan tidak tersedia.')),
      );
    }

    final repository = services.orders;
    void refresh() => _refresh(repository, orderId, user.id);

    return Scaffold(
      appBar: AppBar(
        title: Text('Pesanan #$orderId'),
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

          final colors = Theme.of(context).colorScheme;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        order.status == OrderTransitions.selesai
                            ? Icons.check_circle_outline
                            : Icons.assignment_outlined,
                        color: colors.primary,
                      ),
                      title: Text(order.statusLabel),
                      subtitle: Text(
                        '${order.motor.brand} ${order.motor.model} · '
                        '${order.packageCode.replaceAll('_', ' ')}',
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.location_on_outlined),
                      title: Text(order.location.address),
                    ),
                    if (order.partner case final partner?)
                      ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: Text(partner.name),
                        subtitle: const Text('Mitra'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _OrderTimeline(order: order),
              if (order.invoice case final invoice?)
                _InvoiceCard(
                  invoice: invoice,
                  totalDue: order.amounts.totalDue,
                ),
              if (order.payment case final payment?)
                _PaymentCard(payment: payment),
              const SizedBox(height: 16),
              if (_busy) const LinearProgressIndicator(),
              if (order.actions.contains('decide_invoice')) ...[
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () =>
                              repository.decideInvoice(orderId, approve: true),
                          refresh,
                        ),
                  child: const Text('Setujui Invoice'),
                ),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () =>
                              repository.decideInvoice(orderId, approve: false),
                          refresh,
                        ),
                  child: const Text('Tolak Invoice'),
                ),
              ],
              if (order.actions.contains('pay'))
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _pickPayment(repository, order, refresh),
                  child: const Text('Bayar'),
                ),
              if (order.actions.contains('cancel'))
                TextButton(
                  onPressed: _busy
                      ? null
                      : () =>
                            _confirmCancel(repository, order, user.id, refresh),
                  child: const Text('Batalkan Pesanan'),
                ),
            ],
          );
        },
      ),
    );
  }
}

String _rupiah(BuildContext context, int amount) =>
    'Rp${MaterialLocalizations.of(context).formatDecimal(amount).replaceAll(',', '.')}';

class _OrderTimeline extends StatelessWidget {
  const _OrderTimeline({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stage = switch (order.status) {
      OrderTransitions.menungguMitra => 0,
      OrderTransitions.diterima => 1,
      OrderTransitions.menungguPersetujuan ||
      OrderTransitions.revisi ||
      OrderTransitions.disetujui => 2,
      OrderTransitions.dikerjakan => 3,
      OrderTransitions.menungguPembayaran => 4,
      OrderTransitions.selesai => 5,
      _ => -1,
    };

    const labels = [
      'Mencari Mitra',
      'Pesanan Diterima',
      'Persetujuan Invoice',
      'Pengerjaan',
      'Pembayaran',
      'Selesai',
    ];

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              'Perjalanan Pesanan',
              style: theme.textTheme.titleMedium,
            ),
          ),
          if (order.status == OrderTransitions.dibatalkan)
            ListTile(
              leading: Icon(
                Icons.cancel_outlined,
                color: theme.colorScheme.error,
              ),
              title: const Text('Pesanan Dibatalkan'),
              subtitle: order.cancel?.reason == null
                  ? null
                  : Text(order.cancel!.reason!),
            )
          else
            for (var index = 0; index < labels.length; index++)
              ListTile(
                dense: true,
                leading: Icon(
                  index < stage
                      ? Icons.check_circle
                      : index == stage
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: index <= stage
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outline,
                ),
                title: Text(labels[index]),
                selected: index == stage,
              ),
        ],
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.invoice, required this.totalDue});

  final Invoice invoice;
  final int? totalDue;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium;
    final subtotal = invoice.items.fold(0, (sum, item) => sum + item.subtotal);
    return Card(
      child: Column(
        children: [
          ListTile(title: Text('Invoice v${invoice.version}', style: style)),
          for (final item in invoice.items)
            ListTile(
              title: Text(item.description),
              subtitle: Text(
                '${item.qty} × ${_rupiah(context, item.unitPrice)}',
              ),
              trailing: Text(_rupiah(context, item.subtotal)),
            ),
          ListTile(
            title: const Text('Subtotal Item'),
            trailing: Text(_rupiah(context, subtotal), style: style),
          ),
          if (totalDue case final total? when invoice.status == 'approved')
            ListTile(
              title: const Text('Total Tagihan'),
              trailing: Text(_rupiah(context, total), style: style),
            ),
        ],
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.payment});

  final Payment payment;

  @override
  Widget build(BuildContext context) {
    final status = switch (payment.status) {
      'pending' => 'Menunggu konfirmasi admin',
      'confirmed' => 'Pembayaran terkonfirmasi',
      'rejected' => 'Pembayaran ditolak',
      _ => payment.status,
    };
    return Card(
      child: ListTile(
        leading: const Icon(Icons.payments_outlined),
        title: Text(
          '${payment.method == 'qris' ? 'QRIS' : 'Tunai'} · '
          '${_rupiah(context, payment.totalDue)}',
        ),
        subtitle: Text(status),
      ),
    );
  }
}

class _CancelReasonDialog extends StatefulWidget {
  const _CancelReasonDialog({required this.charge});

  final int charge;

  @override
  State<_CancelReasonDialog> createState() => _CancelReasonDialogState();
}

class _CancelReasonDialogState extends State<_CancelReasonDialog> {
  final _form = GlobalKey<FormState>();
  String _reason = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Batalkan Pesanan'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.charge > 0) ...[
              Text('Biaya pembatalan ${_rupiah(context, widget.charge)}.'),
              const SizedBox(height: 12),
            ],
            TextFormField(
              decoration: const InputDecoration(labelText: 'Alasan pembatalan'),
              maxLines: 3,
              onChanged: (value) => _reason = value.trim(),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Tulis alasan pembatalan.'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kembali'),
        ),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.of(context).pop(_reason);
            }
          },
          child: const Text('Konfirmasi Pembatalan'),
        ),
      ],
    );
  }
}
