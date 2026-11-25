import '../models/order.dart';
import '../models/package.dart';
import '../models/payment_info.dart';
import '../models/requests.dart';

/// Satu method per endpoint di API.md. Error server dilempar sebagai
/// `ApiException`. Endpoint bertoken mengambil token dari `TokenStorage`.
abstract class ApiClient {
  /// `GET /packages` (tanpa token).
  Future<PackagesResponse> getPackages();

  /// `POST /orders` (tanpa token). Menyimpan token dari respons 201.
  Future<CreatedOrder> createOrder(CreateOrderRequest request);

  /// `GET /order`.
  Future<Order> getOrder();

  /// `POST /order/invoice/decisions`.
  Future<Order> decideInvoice({
    required int invoiceVersion,
    required List<InvoiceDecision> decisions,
    bool confirmCheckRejection = false,
  });

  /// `POST /order/cancel`.
  Future<Order> cancelOrder({
    required String reason,
    required int expectedCancelCharge,
  });

  /// `POST /order/payment`. `method`: `qris` atau `cash`.
  Future<PaymentCreated> createPayment({
    required String method,
    required int expectedTotal,
  });

  /// `GET /payment-info` (tanpa token).
  Future<PaymentInfo> getPaymentInfo();
}
