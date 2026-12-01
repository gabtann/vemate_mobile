import 'package:flutter/widgets.dart';

import '../data/api/api_client.dart';
import '../data/demo/demo_order_store.dart';
import '../data/models/app_user.dart';
import '../data/repositories/admin_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/order_repository.dart';
import '../data/repositories/review_repository.dart';
import '../data/repositories/vehicle_repository.dart';
import '../data/storage/token_storage.dart';

/// Menyediakan services ke seluruh layar. Implementasi dipilih di satu
/// tempat saja: `lib/main.dart`.
///
/// - Versi lama (prototipe 3 peran, satu order): [api], [tokenStorage],
///   [store].
/// - Versi v2 (login, banyak order): [auth], [vehicles], [orders], [reviews],
///   [admin], dan [currentUser] (pengguna yang sedang login).
class AppServices extends InheritedWidget {
  const AppServices({
    super.key,
    required this.api,
    required this.tokenStorage,
    required this.store,
    required this.auth,
    required this.vehicles,
    required this.orders,
    required this.reviews,
    required this.admin,
    required this.currentUser,
    required super.child,
  });

  final ApiClient api;
  final TokenStorage tokenStorage;
  final DemoOrderStore store;

  final AuthRepository auth;
  final VehicleRepository vehicles;
  final OrderRepository orders;
  final ReviewRepository reviews;
  final AdminRepository admin;

  /// Pengguna yang sedang login (`null` = belum login). Dengarkan dengan
  /// `ValueListenableBuilder` bila layar perlu ikut berubah.
  final ValueNotifier<AppUser?> currentUser;

  /// Ambil services terdekat. Error bila belum dipasang di atas widget tree.
  static AppServices of(BuildContext context) {
    final services = context.dependOnInheritedWidgetOfExactType<AppServices>();
    assert(services != null, 'AppServices tidak ditemukan di widget tree.');
    return services!;
  }

  /// Pintasan: `AppServices.apiOf(context).getOrder()`.
  static ApiClient apiOf(BuildContext context) => of(context).api;

  @override
  bool updateShouldNotify(AppServices oldWidget) =>
      api != oldWidget.api ||
      tokenStorage != oldWidget.tokenStorage ||
      store != oldWidget.store ||
      auth != oldWidget.auth ||
      vehicles != oldWidget.vehicles ||
      orders != oldWidget.orders ||
      reviews != oldWidget.reviews ||
      admin != oldWidget.admin ||
      currentUser != oldWidget.currentUser;
}
