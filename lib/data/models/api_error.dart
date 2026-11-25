/// Format error API.md ("Format error (semua endpoint)").
/// `code` dipakai untuk logika, `message` hanya untuk tampilan.
/// `message` dan `errors` dibuat nullable karena tidak semua respons error
/// punya body lengkap di kontrak.
class ApiError {
  const ApiError({required this.code, this.message, this.errors});

  final String code;
  final String? message;

  /// Key memakai titik untuk objek bersarang, contoh `customer.wa_number`.
  /// `null` bila 422 berasal dari aturan bisnis.
  final Map<String, List<String>>? errors;

  factory ApiError.fromJson(Map<String, dynamic> json) {
    final rawErrors = json['errors'] as Map<String, dynamic>?;
    return ApiError(
      code: json['code'] as String,
      message: json['message'] as String?,
      errors: rawErrors?.map(
        (key, value) => MapEntry(key, (value as List).cast<String>()),
      ),
    );
  }
}

/// Dilempar oleh [ApiClient] saat server membalas error.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.error);

  final int statusCode;
  final ApiError error;

  @override
  String toString() => 'ApiException($statusCode, ${error.code})';
}
