import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vemate_mobile/data/api/mock_api_client.dart';
import 'package:vemate_mobile/data/demo/demo_order_store.dart';
import 'package:vemate_mobile/data/models/api_error.dart';
import 'package:vemate_mobile/data/models/order.dart';
import 'package:vemate_mobile/data/models/package.dart';
import 'package:vemate_mobile/data/models/payment_info.dart';
import 'package:vemate_mobile/data/models/requests.dart';
import 'package:vemate_mobile/data/storage/token_storage.dart';

Map<String, dynamic> readMock(String name) =>
    jsonDecode(File('assets/mock/$name.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('semua file mock bisa di-parse', () {
    test('order per skenario', () {
      for (final name in MockOrderScenarios.all.keys) {
        final order = Order.fromJson(readMock(name));
        expect(order.orderId, 123, reason: name);
      }
    });

    test('packages', () {
      final p = PackagesResponse.fromJson(readMock('packages'));
      expect(p.packages, hasLength(7));
      expect(p.packages.last.isCheck, isTrue);
      expect(p.packages.last.priceFrom, isNull);
      expect(p.checkFee, 15000);
    });

    test('order_created', () {
      final c = CreatedOrder.fromJson(readMock('order_created'));
      expect(c.order.status, 'menunggu_mitra');
      expect(c.token, hasLength(43));
      expect(c.toString(), isNot(contains(c.token)));
    });

    test('payment_created dan payment_info', () {
      final p = PaymentCreated.fromJson(readMock('payment_created'));
      expect(p.payment.status, 'pending');
      expect(p.order.actions, isEmpty);
      final i = PaymentInfo.fromJson(readMock('payment_info'));
      expect(i.qris.merchantName, 'Vemate');
    });

    test('semua file di errors/', () {
      final files = Directory('assets/mock/errors')
          .listSync()
          .whereType<File>()
          .toList();
      expect(files, isNotEmpty);
      for (final f in files) {
        final e = ApiError.fromJson(
            jsonDecode(f.readAsStringSync()) as Map<String, dynamic>);
        expect(e.code, isNotEmpty, reason: f.path);
      }
      final fields = ApiError.fromJson(
          readMock('errors/error_422_validation_fields'));
      expect(fields.errors!['customer.wa_number'], hasLength(1));
      expect(ApiError.fromJson(readMock('errors/error_422_business_rule'))
          .errors, isNull);
    });

    test('ApiError menerima message dan errors null', () {
      final e = ApiError.fromJson({'code': 'STALE_INVOICE'});
      expect(e.message, isNull);
      expect(e.errors, isNull);
    });
  });

  group('field nullable', () {
    test('menunggu_mitra: partner, invoice, total_due null', () {
      final o = Order.fromJson(readMock('order_menunggu_mitra'));
      expect(o.partner, isNull);
      expect(o.invoice, isNull);
      expect(o.amounts.totalDue, isNull);
      expect(o.departedAt, isNull);
    });

    test('batal setelah berangkat: invoice null, cancel terisi', () {
      final o = Order.fromJson(readMock('order_batal_setelah_berangkat'));
      expect(o.invoice, isNull);
      expect(o.cancel!.kind, 'setelah_berangkat');
      expect(o.amounts.totalDue, 10000);
      expect(o.departedAt, isNotNull);
    });
  });

  group('MockApiClient', () {
    late InMemoryTokenStorage storage;
    late MockApiClient api;

    setUp(() {
      storage = InMemoryTokenStorage();
      api = MockApiClient(tokenStorage: storage, simulateLatency: false);
    });

    test('getPackages', () async {
      expect((await api.getPackages()).packages.first.code, 'ganti_oli');
    });

    test('createOrder menyimpan token', () async {
      final created = await api.createOrder(CreateOrderRequest(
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
      expect(created.order.orderId, 123);
      expect(await storage.read(), created.token);
    });

    test('getOrder mengikuti skenario', () async {
      api.scenario = 'order_selesai';
      expect((await api.getOrder()).status, 'selesai');
      api.scenario = 'order_menunggu_pembayaran';
      expect((await api.getOrder()).actions, ['pay']);
    });

    test('tiap aksi memindahkan skenario getOrder()', () async {
      expect(api.scenario, 'order_menunggu_mitra');

      api.scenario = 'order_menunggu_persetujuan';
      await api.decideInvoice(invoiceVersion: 1, decisions: const [
        InvoiceDecision(itemId: 11, decision: 'approve'),
      ]);
      expect((await api.getOrder()).status, 'disetujui');

      api.scenario = 'order_menunggu_pembayaran';
      await api.createPayment(method: 'qris', expectedTotal: 77000);
      final paid = await api.getOrder();
      expect(api.scenario, 'order_pembayaran_pending');
      expect(paid.status, 'menunggu_pembayaran');
      expect(paid.payment!.status, 'pending');
      expect(paid.actions, isEmpty);

      api.scenario = 'order_menunggu_mitra';
      await api.cancelOrder(reason: 'x', expectedCancelCharge: 0);
      expect((await api.getOrder()).status, 'dibatalkan');

      api.scenario = 'order_selesai';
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
    });

    test('aksi tidak sah menjadi ApiException 409 INVALID_STATE', () async {
      // Skenario awal menunggu_mitra: belum ada invoice untuk diputuskan.
      await expectLater(
        api.decideInvoice(invoiceVersion: 1, decisions: const [
          InvoiceDecision(itemId: 11, decision: 'approve'),
        ]),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 409)
            .having((e) => e.error.code, 'code', 'INVALID_STATE')),
      );
      expect(api.scenario, 'order_menunggu_mitra');
    });

    test('MockApiClient memakai store yang disuntikkan', () async {
      final shared = DemoOrderStore(scenario: 'order_diterima');
      final withStore = MockApiClient(
          tokenStorage: storage, store: shared, simulateLatency: false);
      expect(withStore.scenario, 'order_diterima');
      await shared.submitInvoice();
      expect((await withStore.getOrder()).status, 'menunggu_persetujuan');
    });

    test('scenario manual (Dev Menu) tetap bisa diatur', () async {
      api.scenario = 'order_revisi';
      expect((await api.getOrder()).status, 'revisi');
    });

    test('aksi dan payment-info', () async {
      api.scenario = 'order_menunggu_persetujuan';
      expect(
          (await api.decideInvoice(invoiceVersion: 1, decisions: const [
            InvoiceDecision(itemId: 11, decision: 'approve'),
          ]))
              .status,
          'disetujui');
      expect(
          (await api.cancelOrder(reason: 'x', expectedCancelCharge: 0)).status,
          'dibatalkan');
      api.scenario = 'order_menunggu_pembayaran';
      final created =
          await api.createPayment(method: 'qris', expectedTotal: 77000);
      expect(created.payment.method, 'qris');
      expect(created.order.payment!.status, 'pending');
      expect((await api.getPaymentInfo()).qris.imageUrl, startsWith('https://'));
    });
  });

  test('CreateOrderRequest.toJson mengirim scheduled_at UTC', () {
    final json = CreateOrderRequest(
      customerName: 'Rina',
      waNumber: '081234567890',
      motorBrand: 'Honda',
      motorModel: 'Beat',
      motorYear: 2020,
      packageCode: 'ganti_oli',
      locationType: 'kos',
      address: 'Jl. Contoh No. 1, Makassar',
      scheduledAt: DateTime.parse('2026-11-26T09:00:00+08:00'),
    ).toJson();
    expect(json['scheduled_at'], '2026-11-26T01:00:00.000Z');
  });
}
