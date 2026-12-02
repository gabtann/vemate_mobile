import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vemate_mobile/app/app.dart';
import 'package:vemate_mobile/data/api/mock_api_client.dart';
import 'package:vemate_mobile/data/demo/demo_order_store.dart';
import 'package:vemate_mobile/data/models/app_user.dart';
import 'package:vemate_mobile/data/repositories/fake/fake_repositories.dart';
import 'package:vemate_mobile/data/storage/token_storage.dart';
import 'package:vemate_mobile/features/order_v2/customer_order_detail_screen.dart';
import 'package:vemate_mobile/features/order_v2/order_create_screen.dart';

void main() {
  testWidgets('route /order-baru dan /order-detail terbuka', (tester) async {
    final storage = InMemoryTokenStorage();
    final store = DemoOrderStore();
    final repos = FakeRepositories();

    // Pelanggan demo login, punya motor seed dan satu order.
    final customer = await repos.auth.login(
        phone: DemoAccounts.pelangganPhone,
        password: DemoAccounts.pelangganPassword);
    expect(customer.role, AppUser.rolePelanggan);
    final vehicleId = (await repos.vehicles.listMine(customer.id)).first.id!;
    final orderId = await repos.orders.create(
      customerId: customer.id,
      vehicleId: vehicleId,
      packageCode: 'ganti_oli',
      address: 'Jl. Contoh No. 1',
    );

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
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));

    navigator.pushNamed(AppRoutes.orderCreate);
    await tester.pumpAndSettle();
    expect(find.byType(OrderCreateScreen), findsOneWidget);
    expect(find.text('1. Pilih Motor'), findsOneWidget);

    navigator.pop();
    await tester.pumpAndSettle();

    navigator.pushNamed(AppRoutes.customerOrderDetail, arguments: orderId);
    await tester.pumpAndSettle();
    expect(find.byType(CustomerOrderDetailScreen), findsOneWidget);
    expect(find.text('Pesanan #$orderId'), findsOneWidget);
    expect(find.text('Perjalanan Pesanan'), findsOneWidget);
  });
}
