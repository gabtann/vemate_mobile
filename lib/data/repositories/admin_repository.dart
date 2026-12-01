import '../models/admin_stats.dart';
import '../models/package.dart';

/// Paket layanan = model paket yang sudah ada (`GET /packages`).
/// `priceFrom` adalah harga yang diatur admin.
typedef ServicePackage = PackageCategory;

/// Data dan pengaturan admin. Nama method FINAL (dipakai tim).
abstract class AdminRepository {
  Future<AdminStats> stats();

  Future<List<PartnerSummary>> partners();

  /// Mitra nonaktif tidak bisa login.
  Future<void> setPartnerActive(int userId, bool active);

  Future<List<ServicePackage>> packages();

  Future<void> setPackagePrice(String code, int price);
}
