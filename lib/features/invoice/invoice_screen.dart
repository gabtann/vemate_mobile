import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../data/models/api_error.dart';
import '../../data/models/order.dart';
import '../../data/models/requests.dart';

const _deepPurple = Color(0xFF321C5E);
const _mediumPurple = Color(0xFF9C80D4);
const _lightPurple = Color(0xFFCFC6E4);
const _paleLavender = Color(0xFFEBE5F1);
const _warmOffWhite = Color(0xFFFFFFEE);
const _brandOrange = Color(0xFFFFA003);
const _errorRed = Color(0xFF9B2C2C);

class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({super.key});

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  Future<Order>? _orderFuture;
  final Map<int, String> _decisions = {};
  final Map<int, TextEditingController> _noteControllers = {};
  bool _isSubmitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _orderFuture ??= AppServices.apiOf(context).getOrder();
  }

  @override
  void dispose() {
    for (final controller in _noteControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _noteControllerFor(int itemId) {
    return _noteControllers.putIfAbsent(
      itemId,
      TextEditingController.new,
    );
  }

  Future<void> _submit(
    Order order, {
    bool confirmCheckRejection = false,
  }) async {
    final invoice = order.invoice;
    if (invoice == null || _isSubmitting) return;

    final pendingItems = invoice.items
        .where((item) => item.status == 'pending')
        .where((item) => _decisions.containsKey(item.id))
        .toList();

    if (pendingItems.isEmpty) {
      _showMessage('Pilih keputusan untuk setidaknya satu item.');
      return;
    }

    for (final item in pendingItems) {
      if (_decisions[item.id] == 'change' &&
          (_noteControllers[item.id]?.text.trim().isEmpty ?? true)) {
        _showMessage('Catatan wajib diisi untuk meminta perubahan.');
        return;
      }
    }

    final hasApprovedItem =
        invoice.items.any((item) => item.status == 'approved');
    final allPendingRejected = pendingItems.length ==
            invoice.items.where((item) => item.status == 'pending').length &&
        pendingItems.every((item) => _decisions[item.id] == 'reject');

    var shouldConfirmRejection = confirmCheckRejection;
    if (!shouldConfirmRejection && !hasApprovedItem && allPendingRejected) {
      final confirmed = await _confirmCheckRejectionDialog(order);
      if (!confirmed || !mounted) return;
      shouldConfirmRejection = true;
    }

    setState(() => _isSubmitting = true);

    try {
      final updatedOrder = await AppServices.apiOf(context).decideInvoice(
        invoiceVersion: invoice.version,
        decisions: [
          for (final item in pendingItems)
            InvoiceDecision(
              itemId: item.id,
              decision: _decisions[item.id]!,
              note: _decisions[item.id] == 'change'
                  ? _noteControllers[item.id]!.text.trim()
                  : null,
            ),
        ],
        confirmCheckRejection: shouldConfirmRejection,
      );

      if (!mounted) return;

      _showMessage('Keputusan berhasil dikirim.');
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
        return;
      }

      setState(() {
        _orderFuture = Future.value(updatedOrder);
        _decisions.clear();
        for (final controller in _noteControllers.values) {
          controller.clear();
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      if (!shouldConfirmRejection &&
          error.error.code.toUpperCase().contains('CHECK_REJECTION')) {
        setState(() => _isSubmitting = false);
        final confirmed = await _confirmCheckRejectionDialog(order);
        if (confirmed && mounted) {
          await _submit(order, confirmCheckRejection: true);
        }
        return;
      }
      _showMessage(
        error.error.message ?? 'Keputusan invoice belum bisa dikirim.',
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage('Terjadi kesalahan saat mengirim keputusan.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<bool> _confirmCheckRejectionDialog(Order order) async {
    final totalCheckCost = order.amounts.visitFee + order.amounts.checkFee;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _warmOffWhite,
        title: const Text(
          'Tolak Semua Item?',
          style: TextStyle(
            color: _deepPurple,
            fontFamily: 'Clash Display',
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          totalCheckCost > 0
              ? 'Menolak seluruh item akan membatalkan pengerjaan dan tetap dikenakan biaya kunjungan/cek sebesar ${_rupiah(totalCheckCost)}.'
              : 'Menolak seluruh item akan membatalkan pengerjaan order ini. Lanjutkan?',
          style: const TextStyle(
            color: _deepPurple,
            fontFamily: 'Poppins',
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: _errorRed,
              foregroundColor: _warmOffWhite,
            ),
            child: const Text('Ya, Tolak Semua'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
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
            backgroundColor: _paleLavender,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: _paleLavender,
            appBar: AppBar(title: const Text('Invoice')),
            body: const Center(
              child: Text('Gagal memuat invoice. Coba buka kembali layar ini.'),
            ),
          );
        }

        final order = snapshot.data;
        if (order == null) {
          return const Scaffold(
            backgroundColor: _paleLavender,
            body: Center(child: Text('Data order tidak tersedia.')),
          );
        }

        final invoice = order.invoice;
        if (invoice == null) {
          return Scaffold(
            backgroundColor: _paleLavender,
            appBar: AppBar(title: const Text('Invoice')),
            body: const Center(
              child: Text('Belum ada invoice untuk order ini.'),
            ),
          );
        }

        final canDecide = order.actions.contains('decide_invoice');
        final hasPendingItems =
            invoice.items.any((item) => item.status == 'pending');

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
                        _buildHeader(invoice.version),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                          child: Column(
                            children: [
                              if (!canDecide || invoice.status == 'revision')
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _buildStatusBanner(order, invoice),
                                ),
                              for (final item in invoice.items)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _buildItemCard(
                                    item,
                                    canDecide:
                                        canDecide && item.status == 'pending',
                                  ),
                                ),
                              _buildAmountsCard(order.amounts),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildBottomBar(
                    order,
                    canDecide: canDecide && hasPendingItems,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(int invoiceVersion) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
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
                  horizontal: 20,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _brandOrange,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Versi $invoiceVersion',
                  style: const TextStyle(
                    color: _deepPurple,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Tinjau Invoice',
            style: TextStyle(
              color: _warmOffWhite,
              fontFamily: 'Clash Display',
              fontSize: 28,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pilih keputusan untuk setiap item pekerjaan',
            style: TextStyle(
              color: _warmOffWhite,
              fontFamily: 'Poppins',
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(Order order, Invoice invoice) {
    final isRevision = invoice.status == 'revision';
    final subtitle = switch (invoice.status) {
      'revision' => 'Menunggu mitra memperbarui invoice sesuai catatan Anda.',
      'approved' => 'Seluruh item pada versi invoice ini telah diputuskan.',
      _ => 'Saat ini belum ada keputusan invoice yang perlu dikirim.',
    };
    final updatedLocal = order.updatedAt.toLocal();
    final updatedText =
        '${updatedLocal.day.toString().padLeft(2, '0')}/${updatedLocal.month.toString().padLeft(2, '0')}/${updatedLocal.year} '
        '${updatedLocal.hour.toString().padLeft(2, '0')}:${updatedLocal.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isRevision ? const Color(0xFFFFF4E0) : _warmOffWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRevision ? _brandOrange : _lightPurple,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isRevision ? Icons.edit_note_rounded : Icons.info_outline_rounded,
            color: _deepPurple,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.statusLabel,
                  style: const TextStyle(
                    color: _deepPurple,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF503A7D),
                    fontFamily: 'Poppins',
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Diperbarui $updatedText',
                  style: const TextStyle(
                    color: Color(0xFF6B5794),
                    fontFamily: 'Poppins',
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemCard(
    InvoiceItem item, {
    required bool canDecide,
  }) {
    final noteController = _noteControllerFor(item.id);
    final decision = _decisions[item.id];
    final existingNote = item.customerNote?.trim();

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
          _buildItemBadges(item),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.description,
                  style: const TextStyle(
                    color: _deepPurple,
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _rupiah(item.subtotal),
                style: const TextStyle(
                  color: _deepPurple,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${item.qty}x • ${_rupiah(item.unitPrice)} / item',
            style: const TextStyle(
              color: Color(0xFF503A7D),
              fontFamily: 'Poppins',
              fontSize: 13,
            ),
          ),
          if (existingNote != null && existingNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _paleLavender,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Catatan Anda: $existingNote',
                style: const TextStyle(
                  color: _deepPurple,
                  fontFamily: 'Poppins',
                  fontSize: 12,
                ),
              ),
            ),
          ],
          if (canDecide) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                _decisionButton(item, 'approve', 'Setuju', canDecide),
                const SizedBox(width: 6),
                _decisionButton(item, 'reject', 'Tolak', canDecide),
                const SizedBox(width: 6),
                _decisionButton(item, 'change', 'Minta Ganti', canDecide),
              ],
            ),
          ],
          if (canDecide && decision == 'change') ...[
            const SizedBox(height: 12),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Catatan penggantian',
                  style: TextStyle(
                    color: _deepPurple,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Wajib',
                  style: TextStyle(
                    color: _errorRed,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              controller: noteController,
              enabled: !_isSubmitting,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(
                color: _deepPurple,
                fontFamily: 'Poppins',
                fontSize: 13,
              ),
              decoration: InputDecoration(
                hintText: 'Tulis merek atau spesifikasi yang diinginkan',
                hintStyle: const TextStyle(
                  color: Color(0xFF503A7D),
                  fontFamily: 'Poppins',
                  fontSize: 12,
                ),
                filled: true,
                fillColor: _warmOffWhite,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _lightPurple),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: _mediumPurple,
                    width: 2,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemBadges(InvoiceItem item) {
    final (statusLabel, bgColor, textColor) = switch (item.status) {
      'approved' => (
          'Disetujui',
          const Color(0xFFE5F6EC),
          const Color(0xFF1E6B3A),
        ),
      'rejected' => (
          'Ditolak',
          const Color(0xFFF8E5E5),
          _errorRed,
        ),
      'removed' => (
          'Dihapus',
          const Color(0xFFECE9F2),
          const Color(0xFF503A7D),
        ),
      _ => (
          'Menunggu',
          const Color(0xFFFFF4E0),
          const Color(0xFF8A5200),
        ),
    };

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _statusChip(statusLabel, bgColor, textColor),
        if (item.isAddition)
          _statusChip(
            'Item Tambahan',
            _paleLavender,
            _deepPurple,
          ),
      ],
    );
  }

  Widget _statusChip(String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontFamily: 'Poppins',
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _decisionButton(
    InvoiceItem item,
    String value,
    String label,
    bool canDecide,
  ) {
    final selected = _decisions[item.id] == value;
    final selectedColor = switch (value) {
      'approve' => _deepPurple,
      'reject' => const Color(0xFFF8E5E5),
      _ => _brandOrange,
    };
    final selectedTextColor = value == 'reject' && selected
        ? _errorRed
        : selected
            ? _warmOffWhite
            : _deepPurple;

    return Expanded(
      child: SizedBox(
        height: 40,
        child: OutlinedButton(
          onPressed: !canDecide || _isSubmitting
              ? null
              : () => setState(() => _decisions[item.id] = value),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            backgroundColor:
                selected ? selectedColor : _warmOffWhite,
            foregroundColor: selectedTextColor,
            side: BorderSide(
              color: selected ? selectedColor : _lightPurple,
            ),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label),
          ),
        ),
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
            'Rincian Biaya',
            style: TextStyle(
              color: _deepPurple,
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          _amountRow('Item disetujui', _rupiah(amounts.itemsApproved)),
          if (amounts.itemsPending > 0)
            _amountRow('Item menunggu', _rupiah(amounts.itemsPending)),
          _amountRow('Biaya kunjungan', _rupiah(amounts.visitFee)),
          if (amounts.checkFee > 0)
            _amountRow('Biaya cek', _rupiah(amounts.checkFee)),
          if (amounts.cancelFee > 0)
            _amountRow('Biaya pembatalan', _rupiah(amounts.cancelFee)),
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

  Widget _buildBottomBar(Order order, {required bool canDecide}) {
    final total = order.amounts.totalDue;
    final pendingItems = order.invoice!.items
        .where((item) => item.status == 'pending')
        .toList();
    final allPendingDecided = pendingItems.isNotEmpty &&
        pendingItems.every((item) => _decisions.containsKey(item.id));
    final allChangeNotesFilled = pendingItems
        .where((item) => _decisions[item.id] == 'change')
        .every(
          (item) =>
              _noteControllers[item.id]?.text.trim().isNotEmpty ?? false,
        );
    final canSubmit = canDecide &&
        allPendingDecided &&
        allChangeNotesFilled &&
        !_isSubmitting;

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
                  'Tagihan saat ini',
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
            if (canDecide) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: canSubmit ? () => _submit(order) : null,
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
                      : const Text('Kirim Keputusan'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _rupiah(int amount) {
    final grouped = amount.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        );
    return 'Rp$grouped';
  }
}