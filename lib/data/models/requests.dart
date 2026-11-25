/// Body request sesuai API.md (nama field persis).
class CreateOrderRequest {
  const CreateOrderRequest({
    required this.customerName,
    required this.waNumber,
    required this.motorBrand,
    required this.motorModel,
    required this.motorYear,
    required this.packageCode,
    this.problemNote,
    required this.locationType,
    required this.address,
    this.landmark,
    required this.scheduledAt,
  });

  final String customerName;
  final String waNumber;
  final String motorBrand;
  final String motorModel;
  final int motorYear;
  final String packageCode;
  final String? problemNote;
  final String locationType;
  final String address;
  final String? landmark;
  final DateTime scheduledAt;

  /// `scheduled_at` dikirim UTC supaya selalu memuat zona waktu (catatan #1).
  Map<String, dynamic> toJson() => {
        'customer': {'name': customerName, 'wa_number': waNumber},
        'motor': {
          'brand': motorBrand,
          'model': motorModel,
          'year': motorYear,
        },
        'package_code': packageCode,
        'problem_note': problemNote,
        'location': {
          'type': locationType,
          'address': address,
          'landmark': landmark,
        },
        'scheduled_at': scheduledAt.toUtc().toIso8601String(),
      };
}

/// `decision`: `approve`, `reject`, `change`. `note` wajib hanya untuk `change`.
class InvoiceDecision {
  const InvoiceDecision({
    required this.itemId,
    required this.decision,
    this.note,
  });

  final int itemId;
  final String decision;
  final String? note;

  Map<String, dynamic> toJson() => {
        'item_id': itemId,
        'decision': decision,
        if (note != null) 'note': note,
      };
}
