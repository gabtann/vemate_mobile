import '../models/review.dart';

/// Ulasan order. Nama method FINAL (dipakai tim).
abstract class ReviewRepository {
  /// Hanya untuk order `selesai`, satu ulasan per order, `rating` 1..5.
  /// Lempar [ArgumentError] (rating) atau [StateError] (order/ulasan).
  Future<Review> add({required int orderId, required int rating, String? comment});

  Future<Review?> forOrder(int orderId);
}
