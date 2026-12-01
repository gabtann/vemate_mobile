import 'app_user.dart';

/// Ringkasan untuk dasbor admin. Uang dalam rupiah (int).
class AdminStats {
  const AdminStats({
    required this.totalOrders,
    required this.activeOrders,
    required this.completedOrders,
    required this.grossRevenue,
    required this.vemateFee,
  });

  final int totalOrders;

  /// Order yang belum `selesai`/`dibatalkan`.
  final int activeOrders;
  final int completedOrders;

  /// Jumlah `total_due` order `selesai`.
  final int grossRevenue;

  /// Jumlah `service_fee` order `selesai`.
  final int vemateFee;

  factory AdminStats.fromMap(Map<String, Object?> map) => AdminStats(
        totalOrders: map['total_orders'] as int,
        activeOrders: map['active_orders'] as int,
        completedOrders: map['completed_orders'] as int,
        grossRevenue: map['gross_revenue'] as int,
        vemateFee: map['vemate_fee'] as int,
      );

  Map<String, Object?> toMap() => {
        'total_orders': totalOrders,
        'active_orders': activeOrders,
        'completed_orders': completedOrders,
        'gross_revenue': grossRevenue,
        'vemate_fee': vemateFee,
      };
}

/// Ringkasan per mitra untuk admin. `earnings` = bagian mitra (tanpa fee).
class PartnerSummary {
  const PartnerSummary({
    required this.user,
    required this.completedOrders,
    required this.earnings,
  });

  final AppUser user;
  final int completedOrders;
  final int earnings;

  factory PartnerSummary.fromMap(Map<String, Object?> map) => PartnerSummary(
        user: AppUser.fromMap(map),
        completedOrders: map['completed_orders'] as int,
        earnings: map['earnings'] as int,
      );

  Map<String, Object?> toMap() => {
        ...user.toMap(),
        'completed_orders': completedOrders,
        'earnings': earnings,
      };
}
