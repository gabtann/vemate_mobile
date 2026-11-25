/// Objek `order` (CustomerOrderResource) dari API.md.
/// Respons order tidak dibungkus `data`.
class Motor {
  const Motor({required this.brand, required this.model, required this.year});

  final String brand;
  final String model;
  final int year;

  factory Motor.fromJson(Map<String, dynamic> json) => Motor(
        brand: json['brand'] as String,
        model: json['model'] as String,
        year: json['year'] as int,
      );
}

class OrderLocation {
  const OrderLocation({
    required this.type,
    required this.address,
    this.landmark,
  });

  /// `rumah`, `kos`, `kantor_kampus`.
  final String type;
  final String address;
  final String? landmark;

  factory OrderLocation.fromJson(Map<String, dynamic> json) => OrderLocation(
        type: json['type'] as String,
        address: json['address'] as String,
        landmark: json['landmark'] as String?,
      );
}

class Partner {
  const Partner({required this.name});

  final String name;

  factory Partner.fromJson(Map<String, dynamic> json) =>
      Partner(name: json['name'] as String);
}

class InvoiceItem {
  const InvoiceItem({
    required this.id,
    required this.description,
    required this.qty,
    required this.unitPrice,
    required this.subtotal,
    required this.status,
    required this.isAddition,
    this.customerNote,
  });

  final int id;
  final String description;
  final int qty;
  final int unitPrice;
  final int subtotal;

  /// `pending`, `approved`, `rejected`, `removed`.
  final String status;
  final bool isAddition;
  final String? customerNote;

  factory InvoiceItem.fromJson(Map<String, dynamic> json) => InvoiceItem(
        id: json['id'] as int,
        description: json['description'] as String,
        qty: json['qty'] as int,
        unitPrice: json['unit_price'] as int,
        subtotal: json['subtotal'] as int,
        status: json['status'] as String,
        isAddition: json['is_addition'] as bool,
        customerNote: json['customer_note'] as String?,
      );
}

class Invoice {
  const Invoice({
    required this.version,
    required this.status,
    required this.items,
  });

  final int version;

  /// `pending`, `approved`, `revision`.
  final String status;
  final List<InvoiceItem> items;

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
        version: json['version'] as int,
        status: json['status'] as String,
        items: (json['items'] as List)
            .map((e) => InvoiceItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Amounts {
  const Amounts({
    required this.itemsApproved,
    required this.itemsPending,
    required this.visitFee,
    required this.checkFee,
    required this.cancelFee,
    required this.serviceFee,
    this.totalDue,
  });

  final int itemsApproved;
  final int itemsPending;
  final int visitFee;
  final int checkFee;
  final int cancelFee;
  final int serviceFee;

  /// `null` bila belum ada invoice dan order tidak dibatalkan.
  final int? totalDue;

  factory Amounts.fromJson(Map<String, dynamic> json) => Amounts(
        itemsApproved: json['items_approved'] as int,
        itemsPending: json['items_pending'] as int,
        visitFee: json['visit_fee'] as int,
        checkFee: json['check_fee'] as int,
        cancelFee: json['cancel_fee'] as int,
        serviceFee: json['service_fee'] as int,
        totalDue: json['total_due'] as int?,
      );
}

class Payment {
  const Payment({
    required this.method,
    required this.status,
    required this.totalDue,
    this.note,
  });

  /// `qris` atau `cash`.
  final String method;

  /// `pending`, `confirmed`, `rejected`.
  final String status;
  final int totalDue;
  final String? note;

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
        method: json['method'] as String,
        status: json['status'] as String,
        totalDue: json['total_due'] as int,
        note: json['note'] as String?,
      );
}

class CancelInfo {
  const CancelInfo({required this.kind, this.reason});

  /// `sebelum_berangkat`, `setelah_berangkat`, `cek_ditolak`.
  final String kind;
  final String? reason;

  factory CancelInfo.fromJson(Map<String, dynamic> json) => CancelInfo(
        kind: json['kind'] as String,
        reason: json['reason'] as String?,
      );
}

class Order {
  const Order({
    required this.orderId,
    required this.status,
    required this.statusLabel,
    required this.actions,
    required this.packageCode,
    this.problemNote,
    required this.motor,
    required this.location,
    required this.scheduledAt,
    this.partner,
    this.invoice,
    required this.amounts,
    this.payment,
    this.cancel,
    this.departedAt,
    required this.cancelWarning,
    required this.cancelCharge,
    required this.updatedAt,
  });

  final int orderId;
  final String status;
  final String statusLabel;

  /// Tombol yang boleh tampil: `decide_invoice`, `cancel`, `pay`.
  final List<String> actions;
  final String packageCode;
  final String? problemNote;
  final Motor motor;
  final OrderLocation location;
  final DateTime scheduledAt;
  final Partner? partner;
  final Invoice? invoice;
  final Amounts amounts;
  final Payment? payment;
  final CancelInfo? cancel;
  final DateTime? departedAt;
  final bool cancelWarning;
  final int cancelCharge;
  final DateTime updatedAt;

  factory Order.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? obj(String key) =>
        json[key] as Map<String, dynamic>?;
    final departed = json['departed_at'] as String?;
    return Order(
      orderId: json['order_id'] as int,
      status: json['status'] as String,
      statusLabel: json['status_label'] as String,
      actions: (json['actions'] as List).cast<String>(),
      packageCode: json['package_code'] as String,
      problemNote: json['problem_note'] as String?,
      motor: Motor.fromJson(json['motor'] as Map<String, dynamic>),
      location:
          OrderLocation.fromJson(json['location'] as Map<String, dynamic>),
      scheduledAt: DateTime.parse(json['scheduled_at'] as String),
      partner: obj('partner') == null ? null : Partner.fromJson(obj('partner')!),
      invoice: obj('invoice') == null ? null : Invoice.fromJson(obj('invoice')!),
      amounts: Amounts.fromJson(json['amounts'] as Map<String, dynamic>),
      payment: obj('payment') == null ? null : Payment.fromJson(obj('payment')!),
      cancel: obj('cancel') == null ? null : CancelInfo.fromJson(obj('cancel')!),
      departedAt: departed == null ? null : DateTime.parse(departed),
      cancelWarning: json['cancel_warning'] as bool,
      cancelCharge: json['cancel_charge'] as int,
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}

/// Respons 201 `POST /orders`. `token` hanya muncul sekali.
/// `toString` sengaja menyembunyikan token.
class CreatedOrder {
  const CreatedOrder({required this.order, required this.token});

  final Order order;
  final String token;

  factory CreatedOrder.fromJson(Map<String, dynamic> json) => CreatedOrder(
        order: Order.fromJson(json['order'] as Map<String, dynamic>),
        token: json['token'] as String,
      );

  @override
  String toString() => 'CreatedOrder(orderId: ${order.orderId}, token: ***)';
}

/// Respons 201 `POST /order/payment`.
class PaymentCreated {
  const PaymentCreated({required this.payment, required this.order});

  final Payment payment;
  final Order order;

  factory PaymentCreated.fromJson(Map<String, dynamic> json) => PaymentCreated(
        payment: Payment.fromJson(json['payment'] as Map<String, dynamic>),
        order: Order.fromJson(json['order'] as Map<String, dynamic>),
      );
}
