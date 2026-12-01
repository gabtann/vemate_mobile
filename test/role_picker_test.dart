import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vemate_mobile/app/app.dart';
import 'package:vemate_mobile/data/api/mock_api_client.dart';
import 'package:vemate_mobile/data/storage/token_storage.dart';

void main() {
  testWidgets('pemilih peran membuka layar Mitra dan Admin', (tester) async {
    final storage = InMemoryTokenStorage();
    final api = MockApiClient(tokenStorage: storage, simulateLatency: false);

    await tester.pumpWidget(App(api: api, tokenStorage: storage));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('role_pelanggan')), findsOneWidget);
    expect(find.byKey(const Key('role_mitra')), findsOneWidget);
    expect(find.byKey(const Key('role_admin')), findsOneWidget);

    await tester.tap(find.byKey(const Key('role_mitra')));
    await tester.pumpAndSettle();
    expect(find.text('Mitra (simulasi)'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('role_admin')));
    await tester.pumpAndSettle();
    expect(find.text('Admin (simulasi)'), findsOneWidget);
  });
}
