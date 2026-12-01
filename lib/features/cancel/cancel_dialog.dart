import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../data/models/order.dart';

class CancelDialog extends StatefulWidget {
  const CancelDialog({super.key, this.order});

  final Order? order;

  @override
  State<CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<CancelDialog> {
  final _reasonController = TextEditingController();
  Future<Order>? _order;
  bool _isSubmitting = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final order = widget.order;
    _order ??= order == null
        ? AppServices.apiOf(context).getOrder()
        : Future<Order>.value(order);
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit(Order order) async {
    if (_isSubmitting) return;

    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'Tulis alasan pembatalan terlebih dahulu.');
      return;
    }

    final api = AppServices.apiOf(context);
    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await api.cancelOrder(
        reason: reason,
        expectedCancelCharge: order.cancelCharge,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _error = 'Pembatalan gagal. Silakan coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Order>(
      future: _order,
      builder: (context, snapshot) {
        final order = snapshot.data;
        final canCancel = order?.actions.contains('cancel') ?? false;
        final charge = order?.cancelCharge ?? 0;
        final formattedCharge = charge.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        );

        return PopScope(
          canPop: !_isSubmitting,
          child: AlertDialog(
            scrollable: true,
            title: const Text('Batalkan Pesanan'),
            content: snapshot.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : order == null
                ? const Text('Data pesanan gagal dimuat.')
                : !canCancel
                ? const Text('Pesanan ini sudah tidak bisa dibatalkan.')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (charge > 0) ...[
                        Text(
                          'Jika dibatalkan sekarang, kamu akan dikenakan '
                          'biaya Rp$formattedCharge.',
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        controller: _reasonController,
                        enabled: !_isSubmitting,
                        minLines: 2,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Alasan pembatalan',
                          hintText: 'Tulis alasanmu',
                          errorText: _error,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
            actions: [
              TextButton(
                onPressed: _isSubmitting
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: const Text('Tutup'),
              ),
              if (order != null && canCancel)
                FilledButton(
                  onPressed: _isSubmitting ? null : () => _submit(order),
                  child: Text(
                    _isSubmitting ? 'Memproses…' : 'Konfirmasi Pembatalan',
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
