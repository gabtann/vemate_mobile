/// Ulasan pelanggan untuk order yang selesai. `rating` 1..5.
class Review {
  const Review({
    required this.id,
    required this.orderId,
    required this.rating,
    this.comment,
    required this.createdAt,
  });

  final int id;
  final int orderId;
  final int rating;
  final String? comment;
  final DateTime createdAt;

  factory Review.fromMap(Map<String, Object?> map) => Review(
        id: map['id'] as int,
        orderId: map['order_id'] as int,
        rating: map['rating'] as int,
        comment: map['comment'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'order_id': orderId,
        'rating': rating,
        'comment': comment,
        'created_at': createdAt.toIso8601String(),
      };
}
