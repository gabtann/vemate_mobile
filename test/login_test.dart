import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vemate_mobile/app/app.dart';
import 'package:vemate_mobile/data/api/mock_api_client.dart';
import 'package:vemate_mobile/data/demo/demo_order_store.dart';
import 'package:vemate_mobile/data/storage/token_storage.dart';
import 'package:vemate_mobile/features/admin_v2/admin_dashboard_screen.dart';
import 'package:vemate_mobile/features/auth/login_screen.dart';
import 'package:vemate_mobile/features/mitra_v2/mitra_home_screen.dart';
import 'package:vemate_mobile/features/pelanggan/pelanggan_home_screen.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    final storage = InMemoryTokenStorage();
    final store = DemoOrderStore();
    await tester.pumpWidget(App(
      api: MockApiClient(
          tokenStorage: storage, store: store, simulateLatency: false),
      tokenStorage: storage,
      store: store,
    ));
    await tester.pumpAndSettle();
  }

  testWidgets("'/' menampilkan layar login", (tester) async {
    await pumpApp(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  final cases = {
    'login_demo_pelanggan': PelangganHomeScreen,
    'login_demo_mitra': MitraHomeScreen,
    'login_demo_admin': AdminDashboardScreen,
  };

  for (final entry in cases.entries) {
    testWidgets('${entry.key} membuka ${entry.value}', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(Key(entry.key)));
      await tester.pumpAndSettle();
      expect(find.byType(entry.value), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);

      // Keluar kembali ke login.
      await tester.tap(find.byKey(const Key('logout')));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  }

  testWidgets('prototipe lama tetap bisa dibuka dari login', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('login_prototipe_lama')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('role_mitra')), findsOneWidget);
  });
}
