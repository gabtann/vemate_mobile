import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../data/models/order.dart';
import '../../data/models/review.dart';
import '../../data/repositories/order_repository.dart';

/// Layar Ulasan Pelanggan (v2).
/// Menerima argumen `orderId` (`int`), menampilkan ulasan yang sudah ada
/// atau form kirim ulasan untuk order berstatus `selesai`.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  int? _orderId;
  Future<({Order order, Review? review})>? _dataFuture;
  int _rating = 5;
  final _commentController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is int && _orderId != arg) {
      _orderId = arg;
      _dataFuture = _loadData(arg);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<({Order order, Review? review})> _loadData(int orderId) async {
    final services = AppServices.of(context);
    final results = await Future.wait([
      services.orders.get(orderId),
      services.reviews.forOrder(orderId),
    ]);
    return (
      order: results[0] as Order,
      review: results[1] as Review?,
    );
  }

  void _refresh() {
    final orderId = _orderId;
    if (orderId == null) return;
    setState(() {
      _dataFuture = _loadData(orderId);
    });
  }

  Future<void> _submit(Order order) async {
    if (_isSubmitting) return;
    final comment = _commentController.text.trim();

    setState(() => _isSubmitting = true);

    try {
      final createdReview = await AppServices.of(context).reviews.add(
            orderId: order.orderId,
            rating: _rating,
            comment: comment.isEmpty ? null : comment,
          );

      if (!mounted) return;
      setState(() {
        _dataFuture = Future.value((order: order, review: createdReview));
      });
      _showMessage('Terima kasih atas ulasan Anda!');
    } on ArgumentError catch (error) {
      if (!mounted) return;
      _showMessage(error.message?.toString() ?? 'Rating tidak valid.');
    } on StateError catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } on OrderAccessException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal mengirim ulasan.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _ratingLabel(int rating) => switch (rating) {
        1 => 'Sangat Kurang',
        2 => 'Kurang',
        3 => 'Cukup',
        4 => 'Puas',
        _ => 'Sangat Puas',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    if (_orderId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ulasan')),
        body: Center(
          child: Text(
            'Argumen orderId tidak ditemukan.',
            style: textTheme.bodyMedium,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Ulasan Order #$_orderId')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: FutureBuilder<({Order order, Review? review})>(
            future: _dataFuture,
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
                          'Gagal memuat data ulasan.',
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

              final data = snapshot.data;
              if (data == null) {
                return const Center(child: Text('Data order tidak ditemukan.'));
              }

              final order = data.order;
              final review = data.review;

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _buildOrderCard(theme, order),
                  const SizedBox(height: 16),
                  if (review != null)
                    _buildExistingReviewCard(theme, review)
                  else if (order.status != 'selesai')
                    _buildNotCompletedCard(theme, order)
                  else
                    _buildReviewFormCard(theme, order),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildOrderCard(ThemeData theme, Order order) {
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
            children: [
              Text(
                'Order #${order.orderId}',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  order.statusLabel,
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${order.motor.brand} ${order.motor.model} • ${order.packageCode}',
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          Text(
            'Mitra: ${order.partner?.name ?? 'Belum ada mitra'}',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildExistingReviewCard(ThemeData theme, Review review) {
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final comment = review.comment?.trim();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ulasan Anda',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var star = 1; star <= 5; star++)
                Icon(
                  star <= review.rating
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  size: 30,
                  color: star <= review.rating
                      ? colorScheme.secondary
                      : colorScheme.outline,
                ),
              const SizedBox(width: 10),
              Text(
                '${review.rating}/5 • ${_ratingLabel(review.rating)}',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              comment != null && comment.isNotEmpty
                  ? comment
                  : 'Tidak ada komentar tambahan.',
              style: textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Dikirim pada ${_formatLocalTime(review.createdAt)}',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildNotCompletedCard(ThemeData theme, Order order) {
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Ulasan hanya dapat dikirim setelah order berstatus Selesai (status saat ini: ${order.statusLabel}).',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewFormCard(ThemeData theme, Order order) {
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Bagaimana layanan mitra kami?',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var star = 1; star <= 5; star++)
                IconButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() => _rating = star),
                  icon: Icon(
                    star <= _rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 36,
                    color: star <= _rating
                        ? colorScheme.secondary
                        : colorScheme.outline,
                  ),
                ),
            ],
          ),
          Text(
            '$_rating/5 • ${_ratingLabel(_rating)}',
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _commentController,
            enabled: !_isSubmitting,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Komentar (opsional)',
              hintText: 'Tulis pengalaman servis Anda di sini',
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: _isSubmitting ? null : () => _submit(order),
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.secondary,
                foregroundColor: colorScheme.onSecondary,
                shape: const StadiumBorder(),
                textStyle: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Kirim Ulasan'),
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
}
