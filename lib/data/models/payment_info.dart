/// Respons `GET /payment-info`.
class Qris {
  const Qris({
    required this.merchantName,
    required this.imageUrl,
    required this.instructions,
  });

  final String merchantName;
  final String imageUrl;
  final String instructions;

  factory Qris.fromJson(Map<String, dynamic> json) {
    return Qris(
      merchantName: json['merchant_name'] as String,
      imageUrl: json['image_url'] as String,
      instructions: json['instructions'] as String,
    );
  }
}

class PaymentInfo {
  const PaymentInfo({required this.qris});

  final Qris qris;

  factory PaymentInfo.fromJson(Map<String, dynamic> json) {
    return PaymentInfo(
      qris: Qris.fromJson(json['qris'] as Map<String, dynamic>),
    );
  }
}
