import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vemate_mobile/app/app.dart';
import 'package:vemate_mobile/data/api/mock_api_client.dart';
import 'package:vemate_mobile/data/demo/demo_order_store.dart';
import 'package:vemate_mobile/data/models/app_user.dart';
import 'package:vemate_mobile/data/repositories/fake/fake_repositories.dart';
import 'package:vemate_mobile/data/storage/token_storage.dart';
import 'package:vemate_mobile/features/pelanggan/vehicle_form_screen.dart';

void main() {
  testWidgets('tap "Tambah motor" membuka VehicleFormScreen', (tester) async {
    final storage = InMemoryTokenStorage();
    final store = DemoOrderStore();
    final repos = FakeRepositories();
    final customer = await repos.auth.login(
        phone: DemoAccounts.pelangganPhone,
        password: DemoAccounts.pelangganPassword);

    await tester.pumpWidget(App(
      api: MockApiClient(
          tokenStorage: storage, store: store, simulateLatency: false),
      tokenStorage: storage,
      store: store,
      auth: repos.auth,
      vehicles: repos.vehicles,
      orders: repos.orders,
      reviews: repos.reviews,
      admin: repos.admin,
      currentUser: ValueNotifier<AppUser?>(customer),
    ));
    await tester.pumpAndSettle();
    tester.state<NavigatorState>(find.byType(Navigator)).pushNamed(
        AppRoutes.vehicles);
    await tester.pumpAndSettle();

    // Tap di label (bukan di tengah lingkaran) membuktikan seluruh pil aktif.
    await tester.tap(find.text('Tambah motor'));
    await tester.pumpAndSettle();
    expect(find.byType(VehicleFormScreen), findsOneWidget);
  });
}
