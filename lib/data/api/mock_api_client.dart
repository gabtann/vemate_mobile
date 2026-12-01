import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../demo/demo_order_store.dart';
import '../models/api_error.dart';
import '../models/order.dart';
import '../models/package.dart';
import '../models/payment_info.dart';
import '../models/requests.dart';
import '../storage/token_storage.dart';
import 'api_client.dart';

/// Skenario `GET /order`: nama file di `assets/mock/` (tanpa `.json`).
class MockOrderScenarios {
  const MockOrderScenarios._();

  static const all = <String, String>{
    'order_menunggu_mitra': '1. menunggu_mitra',
    'order_diterima': '2. diterima',
    'order_menunggu_persetujuan': '3. menunggu_persetujuan',
    'order_revisi': '4. revisi',
    'order_disetujui': '5. disetujui',
    'order_dikerjakan': '6. dikerjakan',
    'order_dikerjakan_item_tambahan': '6b. dikerjakan (item tambahan)',
    'order_menunggu_pembayaran': '7. menunggu_pembayaran',
    'order_pembayaran_pending': '8. pembayaran pending',
    'order_selesai': '9. selesai',
    'order_dibatalkan_gratis': '10. dibatalkan (gratis)',
    'order_batal_setelah_berangkat': '11. batal setelah berangkat',
  };
}

/// Implementasi [ApiClient] dari `assets/mock/*.json`. Tidak ada jaringan.
/// State order dipegang [DemoOrderStore] (dipakai bersama layar Mitra dan
/// Admin). Aksi yang tidak sah untuk status sekarang dilempar sebagai
/// `ApiException(409, INVALID_STATE)`, sama seperti server.
class MockApiClient implements ApiClient {
  MockApiClient({
    required this.tokenStorage,
    AssetBundle? bundle,
    DemoOrderStore? store,
    this.simulateLatency = true,
    String? scenario,
  })  : _bundle = bundle ?? rootBundle,
        store = store ?? DemoOrderStore(bundle: bundle) {
    if (scenario != null) this.store.scenario = scenario;
  }

  final TokenStorage tokenStorage;
  final AssetBundle _bundle;
  final DemoOrderStore store;
  final bool simulateLatency;
  final _random = Random();

  /// Skenario aktif di [store]. Setter tidak divalidasi (dipakai Dev Menu).
  String get scenario => store.scenario;
  set scenario(String value) => store.scenario = value;

  Future<void> _delay() async {
    if (simulateLatency) {
      await Future<void>.delayed(
        Duration(milliseconds: 300 + _random.nextInt(201)),
      );
    }
  }

  /// Jalankan aksi store; transisi tidak sah menjadi 409 INVALID_STATE.
  Future<Order> _run(Future<Order> Function() action) async {
    await _delay();
    try {
      return await action();
    } on InvalidTransitionException catch (e) {
      throw ApiException(
        409,
        ApiError(
          code: 'INVALID_STATE',
          message: 'Aksi tidak diizinkan dari status ${e.current}.',
        ),
      );
    }
  }

  Future<Map<String, dynamic>> _load(String name) async {
    await _delay();
    final raw = await _bundle.loadString('assets/mock/$name.json');
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  @override
  Future<PackagesResponse> getPackages() async =>
      PackagesResponse.fromJson(await _load('packages'));

  @override
  Future<CreatedOrder> createOrder(CreateOrderRequest request) async {
    final created = CreatedOrder.fromJson(await _load('order_created'));
    await tokenStorage.write(created.token);
    await store.placeOrder();
    return created;
  }

  @override
  Future<Order> getOrder() async {
    await _delay();
    return store.current();
  }

  @override
  Future<Order> decideInvoice({
    required int invoiceVersion,
    required List<InvoiceDecision> decisions,
    bool confirmCheckRejection = false,
  }) =>
      _run(store.decideInvoice);

  @override
  Future<Order> cancelOrder({
    required String reason,
    required int expectedCancelCharge,
  }) =>
      _run(store.cancelByCustomer);

  @override
  Future<PaymentCreated> createPayment({
    required String method,
    required int expectedTotal,
  }) async {
    // Menunggu verifikasi admin; Admin yang mengonfirmasi lunas -> selesai.
    final order = await _run(store.notifyPayment);
    final created = PaymentCreated.fromJson(await _load('payment_created'));
    return PaymentCreated(payment: created.payment, order: order);
  }

  @override
  Future<PaymentInfo> getPaymentInfo() async =>
      PaymentInfo.fromJson(await _load('payment_info'));
}
