import 'package:flutter/widgets.dart';

import '../data/api/api_client.dart';
import '../data/demo/demo_order_store.dart';
import '../data/storage/token_storage.dart';

/// Menyediakan [ApiClient], [TokenStorage], dan [DemoOrderStore] bersama
/// ke seluruh layar (Pelanggan, Mitra, Admin memegang store yang sama).
/// Implementasi dipilih di satu tempat saja: `lib/main.dart`.
class AppServices extends InheritedWidget {
  const AppServices({
    super.key,
    required this.api,
    required this.tokenStorage,
    required this.store,
    required super.child,
  });

  final ApiClient api;
  final TokenStorage tokenStorage;
  final DemoOrderStore store;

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
      store != oldWidget.store;
}
