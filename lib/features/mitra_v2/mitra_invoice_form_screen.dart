import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_services.dart';
import '../../data/models/app_user.dart';
import '../../data/models/order.dart';
import '../../data/order_transitions.dart';
import '../../data/repositories/order_repository.dart'
    show InvoiceItemInput, OrderAccessException, OrderRepository;

class MitraInvoiceFormScreen extends StatefulWidget {
  const MitraInvoiceFormScreen({super.key});

  @override
  State<MitraInvoiceFormScreen> createState() => _MitraInvoiceFormScreenState();
}

class _MitraInvoiceFormScreenState extends State<MitraInvoiceFormScreen> {
  Future<Order>? _order;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    final services = AppServices.of(context);
    final user = services.currentUser.value;
    if (args is int && user != null && user.role == AppUser.roleMitra) {
      _order ??= _load(services.orders, user.id, args);
    }
  }

  Future<Order> _load(
    OrderRepository repository,
    int partnerId,
    int orderId,
  ) async {
    final orders = await repository.listIncomingForPartner(partnerId);
    for (final order in orders) {
      if (order.orderId == orderId &&
          (order.status == OrderTransitions.diterima ||
              order.status == OrderTransitions.revisi)) {
        return order;
      }
    }
    throw const OrderAccessException(
      'Invoice tidak tersedia untuk pesanan ini.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final user = services.currentUser.value;
    return Scaffold(
      appBar: AppBar(title: const Text('Form Invoice')),
      body: user == null || user.role != AppUser.roleMitra || _order == null
          ? const Center(child: Text('Invoice tidak tersedia.'))
          : FutureBuilder<Order>(
              future: _order,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final order = snapshot.data;
                if (snapshot.hasError || order == null) {
                  return const Center(
                    child: Text(
                      'Invoice tidak dapat dibuka untuk pesanan ini.',
                    ),
                  );
                }
                return _InvoiceForm(order: order, partnerId: user.id);
              },
            ),
    );
  }
}

class _InvoiceLine {
  _InvoiceLine({this.description = '', this.quantity = '1', this.price = ''});

  String description;
  String quantity;
  String price;

  InvoiceItemInput toInput() => InvoiceItemInput(
    description: description.trim(),
    qty: int.parse(quantity),
    unitPrice: int.parse(price),
  );

  int get subtotal =>
      (int.tryParse(quantity) ?? 0) * (int.tryParse(price) ?? 0);
}

class _InvoiceForm extends StatefulWidget {
  const _InvoiceForm({required this.order, required this.partnerId});

  final Order order;
  final int partnerId;

  @override
  State<_InvoiceForm> createState() => _InvoiceFormState();
}

class _InvoiceFormState extends State<_InvoiceForm> {
  final _form = GlobalKey<FormState>();
  late final List<_InvoiceLine> _items;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _items = [
      for (final item in widget.order.invoice?.items ?? const <InvoiceItem>[])
        _InvoiceLine(
          description: item.description,
          quantity: item.qty.toString(),
          price: item.unitPrice.toString(),
        ),
    ];
    if (_items.isEmpty) _items.add(_InvoiceLine());
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final services = AppServices.of(context);
    if (services.currentUser.value?.id != widget.partnerId) return;

    setState(() => _busy = true);
    try {
      await services.orders.submitInvoice(
        widget.order.orderId,
        widget.partnerId,
        _items.map((item) => item.toInput()).toList(),
      );
      if (mounted) Navigator.of(context).pop();
    } on InvalidTransitionException {
      if (mounted) {
        _message('Status pesanan berubah. Kembali ke detail pesanan.');
      }
    } on OrderAccessException {
      if (mounted) _message('Pesanan tidak tersedia untuk akun ini.');
    } catch (_) {
      if (mounted) _message('Invoice gagal dikirim. Coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final total = _items.fold(0, (sum, item) => sum + item.subtotal);
    return PopScope(
      canPop: !_busy,
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Pesanan #${widget.order.orderId}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            for (final item in _items)
              Card(
                key: ObjectKey(item),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        initialValue: item.description,
                        enabled: !_busy,
                        decoration: const InputDecoration(
                          labelText: 'Nama item',
                        ),
                        onChanged: (value) => item.description = value,
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Isi nama item.'
                            : null,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        initialValue: item.quantity,
                        enabled: !_busy,
                        decoration: const InputDecoration(labelText: 'Jumlah'),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (value) =>
                            setState(() => item.quantity = value),
                        validator: (value) =>
                            (int.tryParse(value ?? '') ?? 0) < 1
                            ? 'Jumlah minimal 1.'
                            : null,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        initialValue: item.price,
                        enabled: !_busy,
                        decoration: const InputDecoration(
                          labelText: 'Harga satuan',
                          prefixText: 'Rp ',
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (value) =>
                            setState(() => item.price = value),
                        validator: (value) => int.tryParse(value ?? '') == null
                            ? 'Isi harga dalam rupiah.'
                            : null,
                      ),
                      if (_items.length > 1)
                        TextButton.icon(
                          onPressed: _busy
                              ? null
                              : () => setState(() => _items.remove(item)),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Hapus Item'),
                        ),
                    ],
                  ),
                ),
              ),
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () => setState(() => _items.add(_InvoiceLine())),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Item'),
            ),
            const SizedBox(height: 16),
            Text(
              'Subtotal item: Rp${MaterialLocalizations.of(context).formatDecimal(total).replaceAll(',', '.')}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Mengirim…' : 'Kirim Invoice'),
            ),
          ],
        ),
      ),
    );
  }
}
