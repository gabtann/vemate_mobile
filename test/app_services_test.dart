import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vemate_mobile/app/app_services.dart';
import 'package:vemate_mobile/data/api/api_client.dart';
import 'package:vemate_mobile/data/api/mock_api_client.dart';
import 'package:vemate_mobile/data/demo/demo_order_store.dart';
import 'package:vemate_mobile/data/models/requests.dart';
import 'package:vemate_mobile/data/storage/token_storage.dart';

void main() {
  testWidgets('AppServices.of(context) mengembalikan instance yang di-inject',
      (tester) async {
    final storage = InMemoryTokenStorage();
    final store = DemoOrderStore();
    final ApiClient api = MockApiClient(
        tokenStorage: storage, store: store, simulateLatency: false);
    late AppServices found;

    await tester.pumpWidget(
      AppServices(
        api: api,
        tokenStorage: storage,
        store: store,
        child: Builder(builder: (context) {
          found = AppServices.of(context);
          return const SizedBox();
        }),
      ),
    );

    expect(found.api, same(api));
    expect(found.tokenStorage, same(storage));
    expect(found.store, same(store));
  });

  testWidgets('store di AppServices sama dengan store di dalam api',
      (tester) async {
    final storage = InMemoryTokenStorage();
    final store = DemoOrderStore();
    final api = MockApiClient(
        tokenStorage: storage, store: store, simulateLatency: false);
    late AppServices found;

    await tester.pumpWidget(
      AppServices(
        api: api,
        tokenStorage: storage,
        store: store,
        child: Builder(builder: (context) {
          found = AppServices.of(context);
          return const SizedBox();
        }),
      ),
    );

    expect((found.api as MockApiClient).store, same(found.store));
  });

  test('aksi mitra lewat store terlihat oleh api.getOrder()', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final storage = InMemoryTokenStorage();
    final store = DemoOrderStore();
    final api = MockApiClient(
        tokenStorage: storage, store: store, simulateLatency: false);

    await api.createOrder(CreateOrderRequest(
      customerName: 'Rina',
      waNumber: '081234567890',
      motorBrand: 'Honda',
      motorModel: 'Beat',
      motorYear: 2020,
      packageCode: 'ganti_oli',
      locationType: 'kos',
      address: 'Jl. Contoh No. 1, Makassar',
      scheduledAt: DateTime.utc(2026, 11, 26, 1),
    ));
    expect((await api.getOrder()).status, 'menunggu_mitra');

    await store.acceptByPartner();
    expect((await api.getOrder()).status, 'diterima');

    await store.submitInvoice();
    expect((await api.getOrder()).status, 'menunggu_persetujuan');
  });
}
