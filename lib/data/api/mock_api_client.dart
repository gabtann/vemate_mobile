import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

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
    'order_dikerjakan_item_tambahan': '6. dikerjakan (item tambahan)',
    'order_menunggu_pembayaran': '7. menunggu_pembayaran',
    'order_pembayaran_pending': '8. pembayaran pending',
    'order_selesai': '9. selesai',
    'order_dibatalkan_gratis': '10. dibatalkan (gratis)',
    'order_batal_setelah_berangkat': '11. batal setelah berangkat',
  };
}

/// Implementasi [ApiClient] dari `assets/mock/*.json`. Tidak ada jaringan.
/// Respons aksi (decisions/cancel/payment) mengembalikan contoh tetap dari
/// API.md. Tiap aksi juga memindahkan [scenario] ke status berikutnya supaya
/// `getOrder()` berikutnya ikut berubah (demo alur end-to-end).
class MockApiClient implements ApiClient {
  MockApiClient({
    required this.tokenStorage,
    AssetBundle? bundle,
    this.simulateLatency = true,
    this.scenario = 'order_menunggu_mitra',
  }) : _bundle = bundle ?? rootBundle;

  final TokenStorage tokenStorage;
  final AssetBundle _bundle;
  final bool simulateLatency;
  final _random = Random();

  /// File mock yang dikembalikan `getOrder()`.
  String scenario;

  Future<Map<String, dynamic>> _load(String name) async {
    if (simulateLatency) {
      await Future<void>.delayed(
        Duration(milliseconds: 300 + _random.nextInt(201)),
      );
    }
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
    scenario = 'order_menunggu_mitra';
    return created;
  }

  @override
  Future<Order> getOrder() async => Order.fromJson(await _load(scenario));

  @override
  Future<Order> decideInvoice({
    required int invoiceVersion,
    required List<InvoiceDecision> decisions,
    bool confirmCheckRejection = false,
  }) async {
    final order = Order.fromJson(await _load('order_disetujui'));
    scenario = 'order_disetujui';
    return order;
  }

  @override
  Future<Order> cancelOrder({
    required String reason,
    required int expectedCancelCharge,
  }) async {
    final order = Order.fromJson(await _load('order_dibatalkan_gratis'));
    scenario = 'order_dibatalkan_gratis';
    return order;
  }

  @override
  Future<PaymentCreated> createPayment({
    required String method,
    required int expectedTotal,
  }) async {
    final created = PaymentCreated.fromJson(await _load('payment_created'));
    // Demo ringkas: langsung "selesai", tanpa mampir ke pembayaran pending.
    scenario = 'order_selesai';
    return created;
  }

  @override
  Future<PaymentInfo> getPaymentInfo() async =>
      PaymentInfo.fromJson(await _load('payment_info'));
}
