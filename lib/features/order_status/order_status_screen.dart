import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../data/models/order.dart';
import '../cancel/cancel_dialog.dart';

/// Status order dan hasil akhir pesanan.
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
          return _buildFinalStatus(
            order,
            isCancelled: isCancelled,
            isCancelledAfterDeparture: isCancelledAfterDeparture,
          );
        }

        return _buildActiveStatus(
          order,
          isLoading: isLoading,
          hasError: snapshot.hasError,
        );
      },
    );
  }

  Widget _buildFinalStatus(
    Order order, {
    required bool isCancelled,
    required bool isCancelledAfterDeparture,
  }) {
    final showCancelled = isCancelled || isCancelledAfterDeparture;
    final canPay = isCancelledAfterDeparture && order.actions.contains('pay');

    final fee = order.amounts.cancelFee.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

    return Scaffold(
      backgroundColor: VemateColors.paleLavender,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: VemateSpacing.pageHorizontal,
                vertical: VemateSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'vemate',
                      textAlign: TextAlign.center,
                      style: VemateTextStyles.logoWordmark,
                    ),
                    const SizedBox(height: VemateSpacing.xxl),

                    Container(
                      padding: const EdgeInsets.all(VemateSpacing.xl),
                      decoration: BoxDecoration(
                        color: VemateColors.warmOffWhite,
                        borderRadius: BorderRadius.circular(VemateRadius.xl),
                        boxShadow: const [VemateShadows.prominentCard],
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              color: showCancelled
                                  ? VemateColors.errorBackground
                                  : VemateColors.successBackground,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              showCancelled
                                  ? Icons.close_rounded
                                  : Icons.check_rounded,
                              size: 46,
                              color: showCancelled
                                  ? VemateColors.error
                                  : VemateColors.success,
                            ),
                          ),
                          const SizedBox(height: VemateSpacing.lg),

                          Text(
                            showCancelled
                                ? 'Pesanan Dibatalkan'
                                : 'Pesanan Selesai',
                            textAlign: TextAlign.center,
                            style: VemateTextStyles.headlineMedium,
                          ),
                          const SizedBox(height: VemateSpacing.sm),

                          Text(
                            isCancelledAfterDeparture
                                ? 'Pesanan dibatalkan setelah mitra berangkat.'
                                : isCancelled
                                ? 'Pesananmu dibatalkan tanpa biaya.'
                                : 'Terima kasih telah menggunakan Vemate!',
                            textAlign: TextAlign.center,
                            style: VemateTextStyles.bodyMedium.copyWith(
                              color: VemateColors.mutedPurple,
                            ),
                          ),

                          if (isCancelledAfterDeparture) ...[
                            const SizedBox(height: VemateSpacing.lg),
                            Container(
                              padding: const EdgeInsets.all(VemateSpacing.md),
                              decoration: BoxDecoration(
                                color: VemateColors.paleLavender,
                                borderRadius: BorderRadius.circular(
                                  VemateRadius.input,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.receipt_long_outlined,
                                    color: VemateColors.deepPurple,
                                  ),
                                  const SizedBox(width: VemateSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      'Biaya pembatalan',
                                      style: VemateTextStyles.bodyMedium,
                                    ),
                                  ),
                                  Text(
                                    'Rp$fee',
                                    style: VemateTextStyles.titleMedium
                                        .copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: VemateSpacing.xl),

                    if (!isCancelledAfterDeparture || canPay)
                      FilledButton(
                        onPressed: () {
                          if (canPay) {
                            _openStatusRoute(AppRoutes.payment);
                          } else {
                            Navigator.of(context).maybePop();
                          }
                        },
                        child: Text(
                          canPay
                              ? 'Bayar Biaya Pembatalan'
                              : 'Kembali ke Beranda',
                        ),
                      ),

                    if (isCancelledAfterDeparture) ...[
                      const SizedBox(height: VemateSpacing.sm),
                      OutlinedButton.icon(
                        onPressed: _refreshOrder,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Segarkan Status'),
                      ),
                      const SizedBox(height: VemateSpacing.sm),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).maybePop();
                        },
                        child: const Text('Kembali ke Beranda'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveStatus(
    Order? order, {
    required bool isLoading,
    required bool hasError,
  }) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Status Order'),
        actions: [
          TextButton.icon(
            onPressed: isLoading ? null : _refreshOrder,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Segarkan'),
          ),
          const SizedBox(width: VemateSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: _buildActiveContent(
              order,
              isLoading: isLoading,
              hasError: hasError,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveContent(
    Order? order, {
    required bool isLoading,
    required bool hasError,
  }) {
    if (isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: VemateSpacing.md),
            Text(
              'Memuat status pesanan...',
              style: VemateTextStyles.bodyMedium,
            ),
          ],
        ),
      );
    }

    if (hasError) {
      return _buildMessageState(
        icon: Icons.cloud_off_outlined,
        title: 'Gagal Memuat Pesanan',
        message: 'Periksa koneksi internetmu, lalu coba segarkan kembali.',
        actionLabel: 'Coba Lagi',
        onAction: _refreshOrder,
      );
    }

    if (order == null) {
      return _buildMessageState(
        icon: Icons.receipt_long_outlined,
        title: 'Pesanan Belum Tersedia',
        message: 'Data pesanan belum tersedia saat ini.',
        actionLabel: 'Segarkan',
        onAction: _refreshOrder,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(VemateSpacing.pageHorizontal),
      children: [
        Container(
          padding: const EdgeInsets.all(VemateSpacing.lg),
          decoration: BoxDecoration(
            color: VemateColors.warmOffWhite,
            borderRadius: BorderRadius.circular(VemateRadius.card),
            boxShadow: const [VemateShadows.card],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: VemateColors.paleLavender,
                      borderRadius: BorderRadius.circular(VemateRadius.input),
                    ),
                    child: const Icon(
                      Icons.two_wheeler_rounded,
                      color: VemateColors.deepPurple,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: VemateSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Status Pesanan',
                          style: VemateTextStyles.bodySmall,
                        ),
                        const SizedBox(height: VemateSpacing.xs),
                        Text(
                          order.statusLabel,
                          style: VemateTextStyles.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: VemateSpacing.lg),
              const Divider(),
              const SizedBox(height: VemateSpacing.md),
              Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: VemateColors.mediumPurple,
                    size: 20,
                  ),
                  const SizedBox(width: VemateSpacing.sm),
                  Expanded(
                    child: Text(
                      'Informasi status pesananmu akan diperbarui sesuai proses layanan.',
                      style: VemateTextStyles.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: VemateSpacing.xl),

        Text('Aksi Pesanan', style: VemateTextStyles.headlineMedium),
        const SizedBox(height: VemateSpacing.md),

        if (order.actions.contains('decide_invoice'))
          _buildActionButton(
            icon: Icons.receipt_long_outlined,
            label: 'Lihat Invoice',
            description: 'Periksa rincian pesanan dan tagihanmu.',
            onPressed: () => _openStatusRoute(AppRoutes.invoice),
          ),

        if (order.actions.contains('pay'))
          _buildActionButton(
            icon: Icons.payments_outlined,
            label: 'Bayar Pesanan',
            description: 'Lanjutkan pembayaran pesananmu.',
            onPressed: () => _openStatusRoute(AppRoutes.payment),
          ),

        if (order.actions.contains('cancel'))
          _buildActionButton(
            icon: Icons.cancel_outlined,
            label: 'Batalkan Pesanan',
            description: 'Ajukan pembatalan untuk pesanan ini.',
            isDestructive: true,
            onPressed: () => _openCancelDialog(order),
          ),

        if (order.actions.isEmpty)
          Container(
            padding: const EdgeInsets.all(VemateSpacing.md),
            decoration: BoxDecoration(
              color: VemateColors.paleLavender,
              borderRadius: BorderRadius.circular(VemateRadius.input),
            ),
            child: Text(
              'Belum ada aksi yang tersedia untuk status pesanan ini.',
              style: VemateTextStyles.bodySmall,
            ),
          ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required String description,
    required VoidCallback onPressed,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? VemateColors.error : VemateColors.deepPurple;

    return Padding(
      padding: const EdgeInsets.only(bottom: VemateSpacing.md),
      child: Material(
        color: VemateColors.warmOffWhite,
        borderRadius: BorderRadius.circular(VemateRadius.card),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(VemateRadius.card),
          child: Container(
            padding: const EdgeInsets.all(VemateSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(VemateRadius.card),
              border: Border.all(
                color: isDestructive
                    ? VemateColors.errorBackground
                    : VemateColors.lightPurple,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isDestructive
                        ? VemateColors.errorBackground
                        : VemateColors.paleLavender,
                    borderRadius: BorderRadius.circular(VemateRadius.input),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: VemateSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: VemateTextStyles.titleMedium.copyWith(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: VemateSpacing.xs),
                      Text(description, style: VemateTextStyles.bodySmall),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessageState({
    required IconData icon,
    required String title,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Padding(
      padding: const EdgeInsets.all(VemateSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: VemateColors.paleLavender,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 36, color: VemateColors.deepPurple),
          ),
          const SizedBox(height: VemateSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: VemateTextStyles.headlineMedium,
          ),
          const SizedBox(height: VemateSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: VemateTextStyles.bodyMedium.copyWith(
              color: VemateColors.mutedPurple,
            ),
          ),
          const SizedBox(height: VemateSpacing.lg),
          FilledButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
