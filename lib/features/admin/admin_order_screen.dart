import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../data/demo/demo_order_store.dart';
import '../../data/models/order.dart';

/// Layar Admin (simulasi).
/// A1 bagian 2: membaca & mengubah state order bersama lewat [DemoOrderStore].
class AdminOrderScreen extends StatefulWidget {
  const AdminOrderScreen({super.key});

  @override
  State<AdminOrderScreen> createState() => _AdminOrderScreenState();
}

class _AdminOrderScreenState extends State<AdminOrderScreen> {
  Future<Order>? _orderFuture;
  bool _isSubmitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _orderFuture ??= AppServices.of(context).store.current();
  }

  void _refresh() {
    setState(() {
      _orderFuture = AppServices.of(context).store.current();
    });
  }

  Future<void> _runStoreAction({
    required Future<Order> Function(DemoOrderStore store) action,
    required String successMessage,
  }) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      final store = AppServices.of(context).store;
      final updatedOrder = await action(store);
      if (!mounted) return;
      setState(() {
        _orderFuture = Future.value(updatedOrder);
      });
      _showMessage(successMessage);
    } on InvalidTransitionException {
      if (!mounted) return;
      _showMessage('Aksi ini belum bisa dilakukan pada status order saat ini.');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Terjadi kesalahan saat memproses aksi admin.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleCancelOrder() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VemateColors.warmOffWhite,
        title: Text(
          'Batalkan Order?',
          style: VemateTextStyles.headlineMedium,
        ),
        content: Text(
          'Order akan dibatalkan oleh Admin. Lanjutkan?',
          style: VemateTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: VemateColors.error,
              foregroundColor: VemateColors.warmOffWhite,
            ),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _runStoreAction(
      action: (store) => store.cancelByAdmin(),
      successMessage: 'Order berhasil dibatalkan oleh Admin.',
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Order>(
      future: _orderFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: VemateColors.paleLavender,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: VemateColors.paleLavender,
            appBar: AppBar(title: const Text('Admin (simulasi)')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(VemateSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Gagal memuat data order untuk Admin.',
                      textAlign: TextAlign.center,
                      style: VemateTextStyles.bodyMedium,
                    ),
                    const SizedBox(height: VemateSpacing.md),
                    FilledButton(
                      onPressed: _refresh,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final order = snapshot.data;
        if (order == null) {
          return Scaffold(
            backgroundColor: VemateColors.paleLavender,
            body: Center(
              child: Text(
                'Data order tidak tersedia.',
                style: VemateTextStyles.bodyMedium,
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: VemateColors.paleLavender,
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        _buildHeader(order),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            VemateSpacing.pageHorizontal,
                            VemateSpacing.pageHorizontal,
                            VemateSpacing.pageHorizontal,
                            VemateSpacing.lg,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildOrderSummaryCard(order),
                              const SizedBox(height: VemateSpacing.md),
                              _buildPaymentInfoCard(order),
                              const SizedBox(height: VemateSpacing.md),
                              _buildActionsCard(order),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(Order order) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [VemateColors.deepPurple, VemateColors.mediumPurple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(36),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back,
                  color: VemateColors.warmOffWhite,
                ),
                tooltip: 'Kembali',
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: VemateColors.brandOrange,
                  borderRadius: BorderRadius.circular(VemateRadius.full),
                ),
                child: Text(
                  order.statusLabel,
                  style: VemateTextStyles.labelSmall.copyWith(
                    color: VemateColors.deepPurple,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Admin (simulasi)',
            style: VemateTextStyles.displayLargeMobile.copyWith(
              color: VemateColors.warmOffWhite,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Order #${order.orderId} • Simulasi',
            style: VemateTextStyles.bodyMedium.copyWith(
              color: VemateColors.warmOffWhite,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummaryCard(Order order) {
    return Container(
      padding: const EdgeInsets.all(VemateSpacing.md),
      decoration: BoxDecoration(
        color: VemateColors.warmOffWhite,
        borderRadius: BorderRadius.circular(VemateRadius.card),
        border: Border.all(color: VemateColors.lightPurple),
        boxShadow: const [VemateShadows.card],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ringkasan Order',
            style: VemateTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          _infoRow('Status sistem', order.status),
          _infoRow('Paket', order.packageCode),
          _infoRow(
            'Motor',
            '${order.motor.brand} ${order.motor.model} (${order.motor.year})',
          ),
          _infoRow('Mitra', order.partner?.name ?? 'Belum ada mitra'),
          _infoRow('Lokasi', order.location.address),
          _infoRow('Diperbarui', _formatLocalTime(order.updatedAt)),
        ],
      ),
    );
  }

  Widget _buildPaymentInfoCard(Order order) {
    final payment = order.payment;
    final amounts = order.amounts;
    final total = amounts.totalDue;

    return Container(
      padding: const EdgeInsets.all(VemateSpacing.md),
      decoration: BoxDecoration(
        color: VemateColors.warmOffWhite,
        borderRadius: BorderRadius.circular(VemateRadius.card),
        border: Border.all(color: VemateColors.lightPurple),
        boxShadow: const [VemateShadows.card],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Info Pembayaran',
            style: VemateTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          if (payment != null) ...[
            _buildPaymentBadge(payment),
            const SizedBox(height: 10),
            _infoRow(
              'Metode',
              payment.method == 'qris' ? 'QRIS' : 'Tunai',
            ),
            _infoRow('Nominal bayar', _rupiah(payment.totalDue)),
            if (payment.note != null && payment.note!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: VemateColors.paleLavender,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Catatan: ${payment.note!.trim()}',
                  style: VemateTextStyles.bodySmall.copyWith(
                    color: VemateColors.deepPurple,
                  ),
                ),
              ),
            ],
          ] else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: VemateColors.paleLavender,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Belum ada pembayaran dari pelanggan.',
                style: VemateTextStyles.bodySmall.copyWith(
                  color: VemateColors.deepPurple,
                ),
              ),
            ),
          const Divider(height: 24, color: VemateColors.lightPurple),
          if (amounts.itemsApproved > 0)
            _infoRow('Item disetujui', _rupiah(amounts.itemsApproved)),
          if (amounts.visitFee > 0)
            _infoRow('Biaya kunjungan', _rupiah(amounts.visitFee)),
          if (amounts.checkFee > 0)
            _infoRow('Biaya cek', _rupiah(amounts.checkFee)),
          if (amounts.cancelFee > 0)
            _infoRow('Biaya pembatalan', _rupiah(amounts.cancelFee)),
          if (amounts.serviceFee > 0)
            _infoRow('Biaya layanan', _rupiah(amounts.serviceFee)),
          _infoRow(
            'Total tagihan',
            total == null ? 'Belum tersedia' : _rupiah(total),
            isBold: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentBadge(Payment payment) {
    final (label, bgColor, textColor, icon) = switch (payment.status) {
      'confirmed' => (
          'Pembayaran Lunas',
          VemateColors.successBackground,
          VemateColors.success,
          Icons.check_circle_outline_rounded,
        ),
      'rejected' => (
          'Pembayaran Ditolak',
          VemateColors.errorBackground,
          VemateColors.error,
          Icons.error_outline_rounded,
        ),
      _ => (
          'Menunggu Konfirmasi',
          const Color(0xFFFFF4E0),
          const Color(0xFF8A5200),
          Icons.hourglass_top_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(VemateRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: textColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: VemateTextStyles.labelSmall.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionsCard(Order order) {
    final store = AppServices.of(context).store;
    final canReviewPayment =
        !_isSubmitting && order.payment?.status == 'pending';
    final canCancel =
        !_isSubmitting && DemoOrderStore.preWork.contains(store.scenario);

    return Container(
      padding: const EdgeInsets.all(VemateSpacing.md),
      decoration: BoxDecoration(
        color: VemateColors.warmOffWhite,
        borderRadius: BorderRadius.circular(VemateRadius.card),
        border: Border.all(color: VemateColors.lightPurple),
        boxShadow: const [VemateShadows.card],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Aksi Admin',
                style: VemateTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              IconButton(
                onPressed: _isSubmitting ? null : _refresh,
                icon: const Icon(Icons.refresh_rounded),
                color: VemateColors.deepPurple,
                tooltip: 'Segarkan',
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: canReviewPayment
                  ? () => _runStoreAction(
                        action: (s) => s.confirmPayment(),
                        successMessage: 'Pembayaran berhasil dikonfirmasi.',
                      )
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: VemateColors.brandOrange,
                disabledBackgroundColor: VemateColors.lightPurple,
                foregroundColor: VemateColors.deepPurple,
                disabledForegroundColor: VemateColors.mutedPurple,
                shape: const StadiumBorder(),
                textStyle: VemateTextStyles.labelLarge.copyWith(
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
                  ? () => _runStoreAction(
                        action: (s) => s.rejectPayment(),
                        successMessage: 'Pembayaran ditolak.',
                      )
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: VemateColors.errorBackground,
                disabledBackgroundColor: VemateColors.lightPurple,
                foregroundColor: VemateColors.error,
                disabledForegroundColor: VemateColors.mutedPurple,
                shape: const StadiumBorder(),
                textStyle: VemateTextStyles.labelLarge.copyWith(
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
              onPressed: canCancel ? _handleCancelOrder : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: VemateColors.error,
                disabledForegroundColor: VemateColors.mutedPurple,
                side: BorderSide(
                  color: canCancel
                      ? VemateColors.error
                      : VemateColors.lightPurple,
                ),
                shape: const StadiumBorder(),
                textStyle: VemateTextStyles.labelLarge.copyWith(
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

  Widget _infoRow(String label, String value, {bool isBold = false}) {
    final labelStyle = isBold
        ? VemateTextStyles.titleSmall.copyWith(fontWeight: FontWeight.w600)
        : VemateTextStyles.bodySmall;
    final valueStyle = isBold
        ? VemateTextStyles.titleSmall.copyWith(fontWeight: FontWeight.w600)
        : VemateTextStyles.bodyMedium;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: labelStyle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: valueStyle,
            ),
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
