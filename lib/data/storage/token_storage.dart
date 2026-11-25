/// Penyimpanan token `X-Order-Token`.
/// Token tidak boleh di-print, di-log, atau masuk URL (API.md catatan #12).
abstract class TokenStorage {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

/// Implementasi sementara (hilang saat app ditutup).
/// Ganti ke penyimpanan aman perangkat nanti, lewat Gabriel.
class InMemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;

  @override
  String toString() => 'InMemoryTokenStorage(hasToken: ${_token != null})';
}
