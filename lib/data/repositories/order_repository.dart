import '../models/order.dart';

// Transisi tidak sah: InvalidTransitionException dari order_transitions.dart.
export '../order_transitions.dart' show InvalidTransitionException;

/// Satu baris invoice yang diisi mitra.
class InvoiceItemInput {
  const InvoiceItemInput({
    required this.description,
    required this.qty,
    required this.unitPrice,
  });

  final String description;
  final int qty;
  final int unitPrice;
}

/// Order tidak ada, atau pelaku bukan pemilik/mitra order itu.
class OrderAccessException implements Exception {
  const OrderAccessException(this.message);

  final String message;

  @override
  String toString() => 'OrderAccessException: $message';
}

/// Order v2 (banyak order, 3 peran). Semua mengembalikan [Order] yang sudah
/// ada (bentuk API.md v1.2). Transisi tidak sah melempar
/// `InvalidTransitionException`; order/pelaku salah melempar
/// [OrderAccessException]. Nama method FINAL (dipakai tim).
abstract class OrderRepository {
  /// Buat order baru (`menunggu_mitra`), kembalikan `orderId`.
  Future<int> create({
    required int customerId,
    required int vehicleId,
    required String packageCode,
    String? complaint,
    required String address,
  });

  Future<Order> get(int orderId);

  Future<List<Order>> listByCustomer(int customerId, {bool activeOnly = false});

  /// `menunggu_mitra` yang belum ditolak mitra ini, ditambah order milik
  /// mitra ini yang belum selesai/dibatalkan.
  Future<List<Order>> listIncomingForPartner(int partnerId);

  /// Order milik mitra ini yang sudah selesai/dibatalkan.
  Future<List<Order>> listHistoryForPartner(int partnerId);

  Future<List<Order>> listAll({String? status});

  Future<Order> acceptByPartner(int orderId, int partnerId);

  /// Order tetap `menunggu_mitra`, tetapi tidak lagi muncul untuk mitra ini.
  Future<Order> rejectByPartner(int orderId, int partnerId);

  Future<Order> submitInvoice(
    int orderId,
    int partnerId,
    List<InvoiceItemInput> items,
  );

  /// `approve: true` -> `disetujui`; `false` -> `revisi` (mitra kirim ulang).
  Future<Order> decideInvoice(int orderId, {required bool approve});

  Future<Order> startWork(int orderId, int partnerId);

  Future<Order> finishWork(int orderId, int partnerId);

  /// `method`: `qris` | `cash`. Hasil: pembayaran `pending`.
  Future<Order> pay(int orderId, String method);

  /// Pembayaran pending -> `selesai`.
  Future<Order> confirmPayment(int orderId, int adminId);

  /// Pembayaran pending -> `rejected`, order kembali bisa dibayar.
  Future<Order> rejectPayment(int orderId, int adminId);

  /// Batal dari status pra-kerja oleh pelanggan pemilik atau admin.
  Future<Order> cancel(int orderId, {required int actorId, String? reason});
}
