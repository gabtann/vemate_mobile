import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vemate_mobile/app/app.dart';
import 'package:vemate_mobile/data/api/mock_api_client.dart';
import 'package:vemate_mobile/data/demo/demo_order_store.dart';
import 'package:vemate_mobile/data/storage/token_storage.dart';
import 'package:vemate_mobile/features/admin/admin_order_screen.dart';
import 'package:vemate_mobile/features/mitra/mitra_order_screen.dart';
import 'package:vemate_mobile/features/order_status/order_status_screen.dart';

void main() {
  testWidgets('pemilih peran membuka layar Mitra dan Admin', (tester) async {
    final storage = InMemoryTokenStorage();
    final store = DemoOrderStore();
    final api = MockApiClient(
        tokenStorage: storage, store: store, simulateLatency: false);

    await tester.pumpWidget(App(
        api: api,
        tokenStorage: storage,
        store: store,
        initialRoute: AppRoutes.rolePicker));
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

  testWidgets('tombol lihat pesanan berjalan muncul setelah order dibuat',
      (tester) async {
    // Layar tinggi supaya tombol di bawah kartu ikut dibangun oleh ListView.
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final storage = InMemoryTokenStorage();
    final store = DemoOrderStore();
    final api = MockApiClient(
        tokenStorage: storage, store: store, simulateLatency: false);

    await tester.pumpWidget(App(
        api: api,
        tokenStorage: storage,
        store: store,
        initialRoute: AppRoutes.rolePicker));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('role_lihat_pesanan')), findsNothing);

    // hasPlacedOrder diset sinkron; pemuatan aset selesai lewat pump di bawah.
    unawaited(store.placeOrder());

    // Layar dibangun ulang saat kembali dari layar lain (mis. Mitra).
    await tester.tap(find.byKey(const Key('role_mitra')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final button = find.byKey(const Key('role_lihat_pesanan'));
    expect(button, findsOneWidget);

    await tester.tap(button);
    // pump biasa: layar Status menampilkan spinner yang tidak pernah "settle".
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(OrderStatusScreen), findsOneWidget);
  });
}
