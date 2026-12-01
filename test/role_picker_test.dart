import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vemate_mobile/app/app.dart';
import 'package:vemate_mobile/data/api/mock_api_client.dart';
import 'package:vemate_mobile/data/demo/demo_order_store.dart';
import 'package:vemate_mobile/data/storage/token_storage.dart';
import 'package:vemate_mobile/features/admin/admin_order_screen.dart';
import 'package:vemate_mobile/features/mitra/mitra_order_screen.dart';

void main() {
  testWidgets('pemilih peran membuka layar Mitra dan Admin', (tester) async {
    final storage = InMemoryTokenStorage();
    final store = DemoOrderStore();
    final api = MockApiClient(
        tokenStorage: storage, store: store, simulateLatency: false);

    await tester.pumpWidget(App(api: api, tokenStorage: storage, store: store));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('role_pelanggan')), findsOneWidget);
    expect(find.byKey(const Key('role_mitra')), findsOneWidget);
    expect(find.byKey(const Key('role_admin')), findsOneWidget);

    await tester.tap(find.byKey(const Key('role_mitra')));
    await tester.pumpAndSettle();
    expect(find.byType(MitraOrderScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('role_admin')));
    await tester.pumpAndSettle();
    expect(find.byType(AdminOrderScreen), findsOneWidget);
  });
}
