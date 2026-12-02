import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../data/models/order.dart';
import '../../data/repositories/order_repository.dart';

/// Detail Order Admin (v2).
/// Menerima argumen `orderId` (`int`), menampilkan ringkasan order, invoice,
/// pembayaran, dan aksi Konfirmasi Bayar, Tolak Bayar, serta Batalkan Order.
class AdminOrderDetailScreen extends StatefulWidget {
  const AdminOrderDetailScreen({super.key});

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  static const _preWorkStatuses = {
    'menunggu_mitra',
    'diterima',
    'menunggu_persetujuan',
    'disetujui',
  };

  int? _orderId;
  Future<Order>? _orderFuture;
  bool _isSubmitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is int && _orderId != arg) {
      _orderId = arg;
      _orderFuture = AppServices.of(context).orders.get(arg);
    }
  }

  void _refresh() {
    final orderId = _orderId;
    if (orderId == null) return;
    setState(() {
      _orderFuture = AppServices.of(context).orders.get(orderId);
    });
  }

  Future<void> _runOrderAction({
    required Future<Order> Function(OrderRepository orders, int adminId) action,
    required String successMessage,
  }) async {
    final admin = AppServices.of(context).currentUser.value;
    if (admin == null) {
      _showMessage('Sesi admin tidak ditemukan.');
      return;
    }
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      final orders = AppServices.of(context).orders;
      final updatedOrder = await action(orders, admin.id);
      if (!mounted) return;
      setState(() {
        _orderFuture = Future.value(updatedOrder);
      });
      _showMessage(successMessage);
    } on InvalidTransitionException catch (error) {
      if (!mounted) return;
      _showMessage(error.toString());
    } on OrderAccessException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Terjadi kesalahan saat memproses aksi admin.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleCancel(int orderId) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          title: const Text('Batalkan Order?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Order #$orderId akan dibatalkan oleh Admin.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Alasan (opsional)',
                  hintText: 'Contoh: Pelanggan membatalkan via admin',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
              ),
              child: const Text('Ya, Batalkan'),
            ),
          ],
        );
      },
    );

    final reason = reasonController.text.trim();
    reasonController.dispose();

    if (confirmed != true || !mounted) return;

    await _runOrderAction(
      action: (orders, adminId) => orders.cancel(
        orderId,
        actorId: adminId,
        reason: reason.isEmpty ? null : reason,
      ),
      successMessage: 'Order berhasil dibatalkan.',
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    if (_orderId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Order')),
        body: Center(
          child: Text(
            'Argumen orderId tidak ditemukan.',
            style: textTheme.bodyMedium,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Detail Order #$_orderId'),
        actions: [
          IconButton(
            onPressed: _isSubmitting ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Segarkan',
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: FutureBuilder<Order>(
            future: _orderFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Gagal memuat detail order.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _refresh,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final order = snapshot.data;
              if (order == null) {
                return const Center(child: Text('Order tidak ditemukan.'));
              }

              final canReviewPayment =
                  !_isSubmitting && order.payment?.status == 'pending';
              final canCancel = !_isSubmitting &&
                  (order.actions.contains('cancel') ||
                      _preWorkStatuses.contains(order.status));

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _buildStatusCard(theme, order),
                  const SizedBox(height: 14),
                  _buildInfoCard(theme, order),
                  if (order.invoice != null) ...[
                    const SizedBox(height: 14),
                    _buildInvoiceCard(theme, order.invoice!),
                  ],
                  const SizedBox(height: 14),
                  _buildPaymentCard(theme, order),
                  const SizedBox(height: 16),
                  _buildActionsCard(
                    theme,
                    colorScheme,
                    order,
                    canReviewPayment: canReviewPayment,
                    canCancel: canCancel,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard(ThemeData theme, Order order) {
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.statusLabel,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Diperbarui ${_formatLocalTime(order.updatedAt)}',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onPrimary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: colorScheme.secondary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              order.status,
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.onSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(ThemeData theme, Order order) {
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Informasi Order',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _row(theme, 'Paket', order.packageCode),
          _row(
            theme,
            'Motor',
            '${order.motor.brand} ${order.motor.model} (${order.motor.year})',
          ),
          _row(theme, 'Mitra', order.partner?.name ?? 'Belum ada mitra'),
          _row(theme, 'Alamat', order.location.address),
          if (order.problemNote != null && order.problemNote!.trim().isNotEmpty)
            _row(theme, 'Keluhan', order.problemNote!.trim()),
          if (order.cancel?.reason != null &&
              order.cancel!.reason!.trim().isNotEmpty)
            _row(theme, 'Alasan Batal', order.cancel!.reason!.trim()),
        ],
      ),
    );
  }

  Widget _buildInvoiceCard(ThemeData theme, Invoice invoice) {
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Invoice (Versi ${invoice.version})',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(invoice.status, style: textTheme.labelSmall),
            ],
          ),
          const SizedBox(height: 8),
          for (final item in invoice.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.description} (${item.qty}x)',
                      style: textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    _rupiah(item.subtotal),
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(ThemeData theme, Order order) {
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final payment = order.payment;
    final amounts = order.amounts;
    final total = amounts.totalDue;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pembayaran & Tagihan',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          if (payment != null) ...[
            _row(
              theme,
              'Metode',
              payment.method == 'qris' ? 'QRIS' : 'Tunai',
            ),
            _row(theme, 'Status Bayar', payment.status),
            _row(theme, 'Nominal Bayar', _rupiah(payment.totalDue)),
          ] else
            Text(
              'Belum ada pembayaran dari pelanggan.',
              style: textTheme.bodySmall,
            ),
          Divider(height: 22, color: colorScheme.outline),
          if (amounts.itemsApproved > 0)
            _row(theme, 'Item disetujui', _rupiah(amounts.itemsApproved)),
          if (amounts.visitFee > 0)
            _row(theme, 'Biaya kunjungan', _rupiah(amounts.visitFee)),
          if (amounts.checkFee > 0)
            _row(theme, 'Biaya cek', _rupiah(amounts.checkFee)),
          if (amounts.cancelFee > 0)
            _row(theme, 'Biaya pembatalan', _rupiah(amounts.cancelFee)),
          if (amounts.serviceFee > 0)
            _row(theme, 'Biaya layanan', _rupiah(amounts.serviceFee)),
          _row(
            theme,
            'Total tagihan',
            total == null ? 'Belum tersedia' : _rupiah(total),
            isBold: true,
          ),
        ],
      ),
    );
  }

  Widget _buildActionsCard(
    ThemeData theme,
    ColorScheme colorScheme,
    Order order, {
    required bool canReviewPayment,
    required bool canCancel,
  }) {
    final textTheme = theme.textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Aksi Admin',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: canReviewPayment
                  ? () => _runOrderAction(
                        action: (orders, adminId) =>
                            orders.confirmPayment(order.orderId, adminId),
                        successMessage: 'Pembayaran berhasil dikonfirmasi.',
                      )
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.secondary,
                foregroundColor: colorScheme.onSecondary,
                shape: const StadiumBorder(),
                textStyle: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Konfirmasi Pembayaran'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: canReviewPayment
                  ? () => _runOrderAction(
                        action: (orders, adminId) =>
                            orders.rejectPayment(order.orderId, adminId),
                        successMessage: 'Pembayaran ditolak.',
                      )
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.error,
                shape: const StadiumBorder(),
                textStyle: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Tolak Pembayaran'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: canCancel ? () => _handleCancel(order.orderId) : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.error,
                side: BorderSide(
                  color: canCancel ? colorScheme.error : colorScheme.outline,
                ),
                shape: const StadiumBorder(),
                textStyle: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Batalkan Order'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    ThemeData theme,
    String label,
    String value, {
    bool isBold = false,
  }) {
    final textTheme = theme.textTheme;
    final labelStyle = isBold
        ? textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)
        : textTheme.bodySmall;
    final valueStyle = isBold
        ? textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)
        : textTheme.bodyMedium;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: labelStyle)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(value, textAlign: TextAlign.right, style: valueStyle),
          ),
        ],
      ),
    );
  }

  String _formatLocalTime(DateTime time) {
    final local = time.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }

  String _rupiah(int amount) {
    final grouped = amount.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        );
    return 'Rp$grouped';
  }
}
