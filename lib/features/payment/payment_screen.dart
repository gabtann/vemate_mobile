import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../data/models/api_error.dart';
import '../../data/models/order.dart';
import '../../data/models/payment_info.dart';

const _deepPurple = Color(0xFF321C5E);
const _mediumPurple = Color(0xFF9C80D4);
const _lightPurple = Color(0xFFCFC6E4);
const _paleLavender = Color(0xFFEBE5F1);
const _warmOffWhite = Color(0xFFFFFFEE);
const _brandOrange = Color(0xFFFFA003);
const _errorRed = Color(0xFF9B2C2C);

/// Langkah 7: pembayaran.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  Future<({Order order, PaymentInfo paymentInfo})>? _dataFuture;
  String _selectedMethod = 'qris';
  bool _isSubmitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dataFuture ??= _loadData();
  }

  Future<({Order order, PaymentInfo paymentInfo})> _loadData() async {
    final api = AppServices.apiOf(context);
    final results = await Future.wait([
      api.getOrder(),
      api.getPaymentInfo(),
    ]);
    return (
      order: results[0] as Order,
      paymentInfo: results[1] as PaymentInfo,
    );
  }

  void _refresh() {
    setState(() {
      _dataFuture = _loadData();
    });
  }

  Future<void> _submit(Order order, PaymentInfo paymentInfo) async {
    final totalDue = order.amounts.totalDue;
    if (totalDue == null || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      final created = await AppServices.apiOf(context).createPayment(
        method: _selectedMethod,
        expectedTotal: totalDue,
      );

      if (!mounted) return;

      _showMessage('Pembayaran berhasil dikirim.');
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
        return;
      }

      setState(() {
        _dataFuture = Future.value((
          order: created.order,
          paymentInfo: paymentInfo,
        ));
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      final code = error.error.code.toUpperCase();
      if (code == 'INVALID_STATE' || code.contains('TOTAL')) {
        _refresh();
      }
      _showMessage(
        error.error.message ?? 'Pembayaran belum bisa diproses.',
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage('Terjadi kesalahan saat mengirim pembayaran.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<({Order order, PaymentInfo paymentInfo})>(
      future: _dataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: _paleLavender,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: _paleLavender,
            appBar: AppBar(title: const Text('Pembayaran')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Gagal memuat data pembayaran.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _deepPurple,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(height: 12),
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

        final data = snapshot.data;
        if (data == null) {
          return const Scaffold(
            backgroundColor: _paleLavender,
            body: Center(child: Text('Data pembayaran tidak tersedia.')),
          );
        }

        final order = data.order;
        final paymentInfo = data.paymentInfo;
        final canPay =
            order.actions.contains('pay') && order.amounts.totalDue != null;

        return Scaffold(
          backgroundColor: _paleLavender,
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
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (order.payment != null) ...[
                                _buildPaymentStatusCard(order, order.payment!),
                                const SizedBox(height: 16),
                              ] else if (!canPay) ...[
                                _buildUnavailableCard(order),
                                const SizedBox(height: 16),
                              ],
                              _buildAmountsCard(order.amounts),
                              if (canPay) ...[
                                const SizedBox(height: 16),
                                _buildMethodSelector(paymentInfo),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildBottomBar(
                    order,
                    paymentInfo,
                    canPay: canPay,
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
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_deepPurple, _mediumPurple],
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, color: _warmOffWhite),
                tooltip: 'Kembali',
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _brandOrange,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  order.statusLabel,
                  style: const TextStyle(
                    color: _deepPurple,
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Pembayaran',
            style: TextStyle(
              color: _warmOffWhite,
              fontFamily: 'Clash Display',
              fontSize: 34,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Order #${order.orderId} • ${order.motor.brand} ${order.motor.model}',
            style: const TextStyle(
              color: _warmOffWhite,
              fontFamily: 'Poppins',
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentStatusCard(Order order, Payment payment) {
    final (label, bgColor, textColor, icon) = switch (payment.status) {
      'confirmed' => (
          'Pembayaran Lunas',
          const Color(0xFFE5F6EC),
          const Color(0xFF1E6B3A),
          Icons.check_circle_outline_rounded,
        ),
      'rejected' => (
          'Pembayaran Ditolak',
          const Color(0xFFF8E5E5),
          _errorRed,
          Icons.error_outline_rounded,
        ),
      _ => (
          'Menunggu Verifikasi',
          const Color(0xFFFFF4E0),
          const Color(0xFF8A5200),
          Icons.hourglass_top_rounded,
        ),
    };

    final methodLabel = payment.method == 'qris' ? 'QRIS' : 'Tunai';
    final note = payment.note?.trim();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _warmOffWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _lightPurple),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14321C5E),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: textColor),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: TextStyle(
                        color: textColor,
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                methodLabel,
                style: const TextStyle(
                  color: _deepPurple,
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _rupiah(payment.totalDue),
            style: const TextStyle(
              color: _deepPurple,
              fontFamily: 'Clash Display',
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Diperbarui ${_formatLocalTime(order.updatedAt)}',
            style: const TextStyle(
              color: Color(0xFF503A7D),
              fontFamily: 'Poppins',
              fontSize: 12,
            ),
          ),
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _paleLavender,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Catatan: $note',
                style: const TextStyle(
                  color: _deepPurple,
                  fontFamily: 'Poppins',
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUnavailableCard(Order order) {
    final message = order.amounts.totalDue == null
        ? 'Tagihan belum tersedia untuk order ini.'
        : 'Pembayaran saat ini belum dapat dilakukan pada status "${order.statusLabel}".';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _warmOffWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lightPurple),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: _deepPurple),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: _deepPurple,
                fontFamily: 'Poppins',
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountsCard(Amounts amounts) {
    final total = amounts.totalDue;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _warmOffWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _lightPurple),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rincian Tagihan',
            style: TextStyle(
              color: _deepPurple,
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          if (amounts.itemsApproved > 0)
            _amountRow('Item disetujui', _rupiah(amounts.itemsApproved)),
          if (amounts.itemsPending > 0)
            _amountRow('Item menunggu', _rupiah(amounts.itemsPending)),
          if (amounts.visitFee > 0)
            _amountRow('Biaya kunjungan', _rupiah(amounts.visitFee)),
          if (amounts.checkFee > 0)
            _amountRow('Biaya cek', _rupiah(amounts.checkFee)),
          if (amounts.cancelFee > 0)
            _amountRow('Biaya pembatalan', _rupiah(amounts.cancelFee)),
          if (amounts.serviceFee > 0)
            _amountRow('Biaya layanan', _rupiah(amounts.serviceFee)),
          const Divider(height: 20, color: _lightPurple),
          _amountRow(
            'Total tagihan',
            total == null ? 'Belum tersedia' : _rupiah(total),
            isBold: true,
          ),
        ],
      ),
    );
  }

  Widget _amountRow(String label, String value, {bool isBold = false}) {
    final style = TextStyle(
      color: isBold ? _deepPurple : const Color(0xFF503A7D),
      fontFamily: 'Poppins',
      fontSize: isBold ? 14 : 13,
      fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }

  Widget _buildMethodSelector(PaymentInfo paymentInfo) {
    final qris = paymentInfo.qris;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _warmOffWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14321C5E),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pilih Metode Pembayaran',
            style: TextStyle(
              color: _deepPurple,
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _methodOption(
                value: 'qris',
                label: 'QRIS',
                icon: Icons.qr_code_2_rounded,
              ),
              const SizedBox(width: 10),
              _methodOption(
                value: 'cash',
                label: 'Tunai',
                icon: Icons.payments_outlined,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_selectedMethod == 'qris')
            _buildQrisDetails(qris)
          else
            _buildCashDetails(),
        ],
      ),
    );
  }

  Widget _methodOption({
    required String value,
    required String label,
    required IconData icon,
  }) {
    final selected = _selectedMethod == value;
    return Expanded(
      child: InkWell(
        onTap: _isSubmitting
            ? null
            : () => setState(() => _selectedMethod = value),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? _deepPurple : _warmOffWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _deepPurple : _lightPurple,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? _warmOffWhite : _deepPurple,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: selected ? _warmOffWhite : _deepPurple,
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQrisDetails(Qris qris) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _paleLavender,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            qris.merchantName,
            style: const TextStyle(
              color: _deepPurple,
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              color: _warmOffWhite,
              width: 200,
              height: 200,
              child: Image.network(
                qris.imageUrl,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(child: CircularProgressIndicator());
                },
                errorBuilder: (context, error, stackTrace) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 64,
                          color: _deepPurple,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Gambar QRIS belum dapat dimuat.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF503A7D),
                            fontFamily: 'Poppins',
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            qris.instructions,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _deepPurple,
              fontFamily: 'Poppins',
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashDetails() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _paleLavender,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.payments_outlined, color: _deepPurple),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Siapkan uang pas sesuai total tagihan dan serahkan langsung kepada mitra di lokasi, lalu tekan tombol konfirmasi di bawah.',
              style: TextStyle(
                color: _deepPurple,
                fontFamily: 'Poppins',
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(
    Order order,
    PaymentInfo paymentInfo, {
    required bool canPay,
  }) {
    final total = order.amounts.totalDue;
    final buttonLabel = _selectedMethod == 'qris'
        ? 'Saya Sudah Bayar'
        : 'Konfirmasi Bayar Tunai';

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
        decoration: const BoxDecoration(
          color: _warmOffWhite,
          border: Border(top: BorderSide(color: _lightPurple)),
          boxShadow: [
            BoxShadow(
              color: Color(0x1F321C5E),
              blurRadius: 20,
              offset: Offset(0, -5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total tagihan',
                  style: TextStyle(
                    color: Color(0xFF503A7D),
                    fontFamily: 'Poppins',
                  ),
                ),
                Text(
                  total == null ? 'Belum tersedia' : _rupiah(total),
                  style: const TextStyle(
                    color: _deepPurple,
                    fontFamily: 'Clash Display',
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            if (canPay) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => _submit(order, paymentInfo),
                  style: FilledButton.styleFrom(
                    backgroundColor: _brandOrange,
                    disabledBackgroundColor: _lightPurple,
                    foregroundColor: _deepPurple,
                    disabledForegroundColor: _deepPurple,
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(buttonLabel),
                ),
              ),
            ],
          ],
        ),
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
