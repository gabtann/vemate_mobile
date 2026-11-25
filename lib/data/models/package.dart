/// Respons `GET /packages`.
class PackageCategory {
  const PackageCategory({
    required this.code,
    required this.label,
    required this.minItems,
    required this.isCheck,
    this.priceFrom,
  });

  final String code;
  final String label;
  final List<String> minItems;
  final bool isCheck;

  /// `null` bila belum ada harga; selalu `null` untuk `pengecekan`.
  final int? priceFrom;

  factory PackageCategory.fromJson(Map<String, dynamic> json) {
    return PackageCategory(
      code: json['code'] as String,
      label: json['label'] as String,
      minItems: (json['min_items'] as List).cast<String>(),
      isCheck: json['is_check'] as bool,
      priceFrom: json['price_from'] as int?,
    );
  }
}

class FeeConfig {
  const FeeConfig({
    required this.rateBps,
    required this.min,
    required this.roundTo,
  });

  final int rateBps;
  final int min;
  final int roundTo;

  factory FeeConfig.fromJson(Map<String, dynamic> json) {
    return FeeConfig(
      rateBps: json['rate_bps'] as int,
      min: json['min'] as int,
      roundTo: json['round_to'] as int,
    );
  }
}

class PackagesResponse {
  const PackagesResponse({
    required this.packages,
    required this.visitFee,
    required this.fee,
    required this.checkFee,
    required this.cancelFee,
  });

  final List<PackageCategory> packages;
  final int visitFee;
  final FeeConfig fee;
  final int checkFee;
  final int cancelFee;

  factory PackagesResponse.fromJson(Map<String, dynamic> json) {
    return PackagesResponse(
      packages: (json['packages'] as List)
          .map((e) => PackageCategory.fromJson(e as Map<String, dynamic>))
          .toList(),
      visitFee: json['visit_fee'] as int,
      fee: FeeConfig.fromJson(json['fee'] as Map<String, dynamic>),
      checkFee: json['check_fee'] as int,
      cancelFee: json['cancel_fee'] as int,
    );
  }
}
