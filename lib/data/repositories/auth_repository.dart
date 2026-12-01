import '../models/app_user.dart';

/// Gagal masuk/daftar. Pakai [code] untuk logika, [message] untuk tampilan.
class AuthException implements Exception {
  const AuthException(this.code, this.message);

  /// Kode: [invalidCredentials], [phoneTaken], [inactive], [invalidInput].
  final String code;
  final String message;

  static const invalidCredentials = 'INVALID_CREDENTIALS';
  static const phoneTaken = 'PHONE_TAKEN';
  static const inactive = 'INACTIVE';
  static const invalidInput = 'INVALID_INPUT';

  @override
  String toString() => 'AuthException($code): $message';
}

/// Login per peran. Nama method FINAL (dipakai tim).
abstract class AuthRepository {
  /// Daftar akun baru, selalu peran `pelanggan`. Lempar [AuthException].
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  });

  /// Lempar [AuthException] bila nomor/password salah atau akun nonaktif.
  Future<AppUser> login({required String phone, required String password});

  Future<void> logout();

  /// Pengguna dari sesi tersimpan, atau `null`.
  Future<AppUser?> restoreSession();
}
