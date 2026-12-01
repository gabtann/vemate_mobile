import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vemate_mobile/app/app.dart';
import 'package:vemate_mobile/data/api/mock_api_client.dart';
import 'package:vemate_mobile/data/demo/demo_order_store.dart';
import 'package:vemate_mobile/data/storage/token_storage.dart';
import 'package:vemate_mobile/features/order_v2/customer_order_detail_screen.dart';
import 'package:vemate_mobile/features/order_v2/order_create_screen.dart';

void main() {
  testWidgets('route /order-baru dan /order-detail terbuka', (tester) async {
    final storage = InMemoryTokenStorage();
    final store = DemoOrderStore();
    await tester.pumpWidget(App(
      api: MockApiClient(
          tokenStorage: storage, store: store, simulateLatency: false),
      tokenStorage: storage,
      store: store,
    ));
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));

    navigator.pushNamed(AppRoutes.orderCreate);
    await tester.pumpAndSettle();
    expect(find.byType(OrderCreateScreen), findsOneWidget);

    navigator.pop();
    await tester.pumpAndSettle();

    navigator.pushNamed(AppRoutes.customerOrderDetail, arguments: 7);
    await tester.pumpAndSettle();
    expect(find.byType(CustomerOrderDetailScreen), findsOneWidget);
    expect(find.text('orderId: 7'), findsOneWidget);
  });
}
