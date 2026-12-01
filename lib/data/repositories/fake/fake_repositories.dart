import 'dart:convert';

import 'package:flutter/services.dart';

import '../../models/admin_stats.dart';
import '../../models/app_user.dart';
import '../../models/order.dart';
import '../../models/package.dart';
import '../../models/review.dart';
import '../../models/vehicle.dart';
import '../../order_transitions.dart';
import '../admin_repository.dart';
import '../auth_repository.dart';
import '../order_repository.dart';
import '../review_repository.dart';
import '../vehicle_repository.dart';

/// SEMENTARA (fase A): semua repository v2 di memori, tanpa SQLite.
/// Data hilang saat app ditutup. Diganti implementasi SQLite di fase B.
class FakeRepositories {
  FakeRepositories({AssetBundle? bundle})
      : _db = _FakeDb(bundle ?? rootBundle) {
    auth = _FakeAuth(_db);
    vehicles = _FakeVehicles(_db);
    orders = _FakeOrders(_db);
    reviews = _FakeReviews(_db);
    admin = _FakeAdmin(_db);
  }

  final _FakeDb _db;
  late final AuthRepository auth;
  late final VehicleRepository vehicles;
  late final OrderRepository orders;
  late final ReviewRepository reviews;
  late final AdminRepository admin;
}

/// Akun demo (dipakai juga di fase B). Hanya untuk prototipe.
abstract final class DemoAccounts {
  static const adminPhone = '081100000001';
  static const adminPassword = 'admin123';
  static const mitraAPhone = '081100000002';
  static const mitraBPhone = '081100000003';
  static const mitraPassword = 'mitra123';
  static const pelangganPhone = '081100000004';
  static const pelangganPassword = 'pelanggan123';
}

// Parameter biaya, sama dengan assets/mock/packages.json.
const _visitFee = 10000;
const _feeRateBps = 1000;
const _feeMin = 5000;
const _feeRoundTo = 500;

const _statusLabels = {
  OrderTransitions.menungguMitra: 'Admin sedang mencarikan mitra',
  OrderTransitions.diterima: 'Mitra menerima, menyiapkan invoice',
  OrderTransitions.menungguPersetujuan: 'Menunggu persetujuan Anda',
  OrderTransitions.revisi: 'Mitra merevisi invoice',
  OrderTransitions.disetujui: 'Disetujui, mitra siap mulai kerja',
  OrderTransitions.dikerjakan: 'Sedang dikerjakan',
  OrderTransitions.menungguPembayaran: 'Siap dibayar',
  OrderTransitions.selesai: 'Selesai',
  OrderTransitions.dibatalkan: 'Dibatalkan',
};

class _Account {
  _Account(this.user, this.password);
  AppUser user;
  final String password;
}

class _Item {
  _Item(this.id, this.input);
  final int id;
  final InvoiceItemInput input;
  String status = 'pending';
  int get subtotal => input.qty * input.unitPrice;
}

class _OrderRow {
  _OrderRow({
    required this.id,
    required this.customerId,
    required this.vehicle,
    required this.packageCode,
    required this.complaint,
    required this.address,
    required this.createdAt,
  }) : updatedAt = createdAt;

  final int id;
  final int customerId;
  final Vehicle vehicle;
  final String packageCode;
  final String? complaint;
  final String address;
  final DateTime createdAt;
  DateTime updatedAt;
  String status = OrderTransitions.menungguMitra;
  int? partnerId;
  final Set<int> rejectedBy = {};
  int invoiceVersion = 0;
  List<_Item> items = [];
  DateTime? departedAt;
  String? paymentMethod;
  String? paymentStatus;
  String? cancelReason;

  /// Status untuk tabel transisi (lihat [OrderTransitions.pembayaranPending]).
  String get flowStatus =>
      status == OrderTransitions.menungguPembayaran && paymentStatus == 'pending'
          ? OrderTransitions.pembayaranPending
          : status;
}

class _FakeDb {
  _FakeDb(this.bundle) {
    final now = DateTime.now();
    _addAccount('admin', 'Admin Vemate', DemoAccounts.adminPhone,
        DemoAccounts.adminPassword, now);
    _addAccount('mitra', 'Andi (Mitra A)', DemoAccounts.mitraAPhone,
        DemoAccounts.mitraPassword, now);
    _addAccount('mitra', 'Budi (Mitra B)', DemoAccounts.mitraBPhone,
        DemoAccounts.mitraPassword, now);
    final customer = _addAccount('pelanggan', 'Rina', DemoAccounts.pelangganPhone,
        DemoAccounts.pelangganPassword, now);
    vehicles[1] = Vehicle(
      id: 1,
      userId: customer.id,
      brand: 'Honda',
      model: 'Beat',
      plate: 'DD 1234 AB',
      year: 2020,
    );
  }

  final AssetBundle bundle;
  final accounts = <int, _Account>{};
  final vehicles = <int, Vehicle>{};
  final orders = <int, _OrderRow>{};
  final reviews = <int, Review>{};
  List<PackageCategory>? packages;
  int? sessionUserId;
  int _nextUser = 1, _nextVehicle = 2, _nextOrder = 1, _nextItem = 1;
  int _nextReview = 1;

  AppUser _addAccount(
      String role, String name, String phone, String password, DateTime now) {
    final user = AppUser(
      id: _nextUser++,
      role: role,
      name: name,
      phone: phone,
      isActive: true,
      createdAt: now,
    );
    accounts[user.id] = _Account(user, password);
    return user;
  }

  int nextVehicleId() => _nextVehicle++;
  int nextOrderId() => _nextOrder++;
  int nextItemId() => _nextItem++;
  int nextReviewId() => _nextReview++;

  AppUser? userById(int id) => accounts[id]?.user;

  _OrderRow row(int orderId) {
    final row = orders[orderId];
    if (row == null) throw OrderAccessException('Order $orderId tidak ada.');
    return row;
  }

  Future<List<PackageCategory>> loadPackages() async {
    if (packages != null) return packages!;
    final raw = await bundle.loadString('assets/mock/packages.json');
    return packages = PackagesResponse.fromJson(
            jsonDecode(raw) as Map<String, dynamic>)
        .packages;
  }

  Order toOrder(_OrderRow r) {
    int sum(String status) => r.items
        .where((i) => i.status == status)
        .fold(0, (total, i) => total + i.subtotal);
    final approved = sum('approved');
    final pending = sum('pending');
    final feeBase = (approved + _visitFee) * _feeRateBps ~/ 10000;
    final rounded = (feeBase + _feeRoundTo - 1) ~/ _feeRoundTo * _feeRoundTo;
    final serviceFee = rounded < _feeMin ? _feeMin : rounded;
    final hasInvoice = r.items.isNotEmpty;
    final cancelled = r.status == OrderTransitions.dibatalkan;
    final totalDue =
        hasInvoice && !cancelled ? approved + _visitFee + serviceFee : null;

    final actions = <String>[
      if (r.status == OrderTransitions.menungguPersetujuan) 'decide_invoice',
      if (OrderTransitions.preWork.contains(r.status)) 'cancel',
      if (r.status == OrderTransitions.menungguPembayaran &&
          r.paymentStatus != 'pending')
        'pay',
    ];

    final partner = r.partnerId == null ? null : userById(r.partnerId!);
    return Order(
      orderId: r.id,
      status: r.status,
      statusLabel: _statusLabels[r.status]!,
      actions: actions,
      packageCode: r.packageCode,
      problemNote: r.complaint,
      motor: Motor(
          brand: r.vehicle.brand, model: r.vehicle.model, year: r.vehicle.year),
      location: OrderLocation(type: 'rumah', address: r.address),
      scheduledAt: r.createdAt,
      partner: partner == null ? null : Partner(name: partner.name),
      invoice: !hasInvoice
          ? null
          : Invoice(
              version: r.invoiceVersion,
              status: switch (r.status) {
                OrderTransitions.menungguPersetujuan => 'pending',
                OrderTransitions.revisi => 'revision',
                _ => 'approved',
              },
              items: [
                for (final i in r.items)
                  InvoiceItem(
                    id: i.id,
                    description: i.input.description,
                    qty: i.input.qty,
                    unitPrice: i.input.unitPrice,
                    subtotal: i.subtotal,
                    status: i.status,
                    isAddition: false,
                  ),
              ],
            ),
      amounts: Amounts(
        itemsApproved: approved,
        itemsPending: pending,
        visitFee: _visitFee,
        checkFee: 0,
        cancelFee: 0,
        serviceFee: serviceFee,
        totalDue: totalDue,
      ),
      payment: r.paymentStatus == null
          ? null
          : Payment(
              method: r.paymentMethod!,
              status: r.paymentStatus!,
              totalDue: totalDue ?? 0,
            ),
      cancel: cancelled
          ? CancelInfo(kind: 'sebelum_berangkat', reason: r.cancelReason)
          : null,
      departedAt: r.departedAt,
      cancelWarning: false,
      cancelCharge: 0,
      updatedAt: r.updatedAt,
    );
  }
}

class _FakeAuth implements AuthRepository {
  _FakeAuth(this._db);
  final _FakeDb _db;

  @override
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    if (name.trim().isEmpty || phone.trim().isEmpty || password.length < 6) {
      throw const AuthException(AuthException.invalidInput,
          'Nama, nomor HP, dan password (minimal 6 karakter) wajib diisi.');
    }
    if (_db.accounts.values.any((a) => a.user.phone == phone.trim())) {
      throw const AuthException(
          AuthException.phoneTaken, 'Nomor HP sudah terdaftar.');
    }
    final user = _db._addAccount(AppUser.rolePelanggan, name.trim(),
        phone.trim(), password, DateTime.now());
    _db.sessionUserId = user.id;
    return user;
  }

  @override
  Future<AppUser> login({required String phone, required String password}) async {
    final account = _db.accounts.values
        .where((a) => a.user.phone == phone.trim() && a.password == password)
        .firstOrNull;
    if (account == null) {
      throw const AuthException(
          AuthException.invalidCredentials, 'Nomor HP atau password salah.');
    }
    if (!account.user.isActive) {
      throw const AuthException(AuthException.inactive, 'Akun dinonaktifkan.');
    }
    _db.sessionUserId = account.user.id;
    return account.user;
  }

  @override
  Future<void> logout() async => _db.sessionUserId = null;

  @override
  Future<AppUser?> restoreSession() async {
    final id = _db.sessionUserId;
    return id == null ? null : _db.userById(id);
  }
}

class _FakeVehicles implements VehicleRepository {
  _FakeVehicles(this._db);
  final _FakeDb _db;

  @override
  Future<List<Vehicle>> listMine(int userId) async =>
      _db.vehicles.values.where((v) => v.userId == userId).toList();

  @override
  Future<Vehicle> add(Vehicle v) async {
    final saved = v.copyWith(id: _db.nextVehicleId());
    _db.vehicles[saved.id!] = saved;
    return saved;
  }

  @override
  Future<Vehicle> update(Vehicle v) async {
    if (v.id == null || !_db.vehicles.containsKey(v.id)) {
      throw StateError('Motor ${v.id} tidak ada.');
    }
    _db.vehicles[v.id!] = v;
    return v;
  }

  @override
  Future<void> delete(int id) async => _db.vehicles.remove(id);
}

class _FakeOrders implements OrderRepository {
  _FakeOrders(this._db);
  final _FakeDb _db;

  _OrderRow _move(int orderId, Set<String> from, String to) {
    final r = _db.row(orderId);
    OrderTransitions.ensure(current: r.flowStatus, from: from, to: to);
    r.updatedAt = DateTime.now();
    return r;
  }

  void _ensurePartner(_OrderRow r, int partnerId) {
    if (r.partnerId != partnerId) {
      throw OrderAccessException(
          'Order ${r.id} bukan milik mitra $partnerId.');
    }
  }

  List<Order> _list(bool Function(_OrderRow r) test) {
    final rows = _db.orders.values.where(test).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return rows.map(_db.toOrder).toList();
  }

  @override
  Future<int> create({
    required int customerId,
    required int vehicleId,
    required String packageCode,
    String? complaint,
    required String address,
  }) async {
    final vehicle = _db.vehicles[vehicleId];
    if (vehicle == null || vehicle.userId != customerId) {
      throw OrderAccessException('Motor $vehicleId bukan milik pelanggan.');
    }
    final id = _db.nextOrderId();
    _db.orders[id] = _OrderRow(
      id: id,
      customerId: customerId,
      vehicle: vehicle,
      packageCode: packageCode,
      complaint: complaint,
      address: address,
      createdAt: DateTime.now(),
    );
    return id;
  }

  @override
  Future<Order> get(int orderId) async => _db.toOrder(_db.row(orderId));

  @override
  Future<List<Order>> listByCustomer(int customerId,
          {bool activeOnly = false}) async =>
      _list((r) =>
          r.customerId == customerId &&
          (!activeOnly || !OrderTransitions.finals.contains(r.status)));

  @override
  Future<List<Order>> listIncomingForPartner(int partnerId) async =>
      _list((r) =>
          (r.status == OrderTransitions.menungguMitra &&
              !r.rejectedBy.contains(partnerId)) ||
          (r.partnerId == partnerId &&
              !OrderTransitions.finals.contains(r.status)));

  @override
  Future<List<Order>> listHistoryForPartner(int partnerId) async => _list(
      (r) => r.partnerId == partnerId &&
          OrderTransitions.finals.contains(r.status));

  @override
  Future<List<Order>> listAll({String? status}) async =>
      _list((r) => status == null || r.status == status);

  @override
  Future<Order> acceptByPartner(int orderId, int partnerId) async {
    final r = _move(orderId, {OrderTransitions.menungguMitra},
        OrderTransitions.diterima);
    r
      ..status = OrderTransitions.diterima
      ..partnerId = partnerId;
    return _db.toOrder(r);
  }

  @override
  Future<Order> rejectByPartner(int orderId, int partnerId) async {
    final r = _db.row(orderId);
    if (r.status != OrderTransitions.menungguMitra) {
      throw InvalidTransitionException(
          current: r.status,
          from: OrderTransitions.menungguMitra,
          to: OrderTransitions.menungguMitra);
    }
    r.rejectedBy.add(partnerId);
    return _db.toOrder(r);
  }

  @override
  Future<Order> submitInvoice(
      int orderId, int partnerId, List<InvoiceItemInput> items) async {
    if (items.isEmpty) throw ArgumentError('Invoice minimal satu item.');
    _ensurePartner(_db.row(orderId), partnerId);
    final r = _move(
        orderId,
        {OrderTransitions.diterima, OrderTransitions.revisi},
        OrderTransitions.menungguPersetujuan);
    r
      ..status = OrderTransitions.menungguPersetujuan
      ..invoiceVersion += 1
      ..items = [for (final i in items) _Item(_db.nextItemId(), i)]
      ..departedAt ??= DateTime.now();
    return _db.toOrder(r);
  }

  @override
  Future<Order> decideInvoice(int orderId, {required bool approve}) async {
    final to = approve ? OrderTransitions.disetujui : OrderTransitions.revisi;
    final r = _move(orderId, {OrderTransitions.menungguPersetujuan}, to);
    r.status = to;
    for (final i in r.items) {
      i.status = approve ? 'approved' : 'rejected';
    }
    return _db.toOrder(r);
  }

  @override
  Future<Order> startWork(int orderId, int partnerId) async {
    _ensurePartner(_db.row(orderId), partnerId);
    final r = _move(orderId, {OrderTransitions.disetujui},
        OrderTransitions.dikerjakan);
    r.status = OrderTransitions.dikerjakan;
    return _db.toOrder(r);
  }

  @override
  Future<Order> finishWork(int orderId, int partnerId) async {
    _ensurePartner(_db.row(orderId), partnerId);
    final r = _move(orderId, {OrderTransitions.dikerjakan},
        OrderTransitions.menungguPembayaran);
    r.status = OrderTransitions.menungguPembayaran;
    return _db.toOrder(r);
  }

  @override
  Future<Order> pay(int orderId, String method) async {
    if (method != 'qris' && method != 'cash') {
      throw ArgumentError.value(method, 'method', 'harus qris atau cash');
    }
    final r = _move(orderId, {OrderTransitions.menungguPembayaran},
        OrderTransitions.pembayaranPending);
    r
      ..paymentMethod = method
      ..paymentStatus = 'pending';
    return _db.toOrder(r);
  }

  @override
  Future<Order> confirmPayment(int orderId, int adminId) async {
    final r = _move(orderId, {OrderTransitions.pembayaranPending},
        OrderTransitions.selesai);
    r
      ..status = OrderTransitions.selesai
      ..paymentStatus = 'confirmed';
    return _db.toOrder(r);
  }

  @override
  Future<Order> rejectPayment(int orderId, int adminId) async {
    final r = _move(orderId, {OrderTransitions.pembayaranPending},
        OrderTransitions.menungguPembayaran);
    r.paymentStatus = 'rejected';
    return _db.toOrder(r);
  }

  @override
  Future<Order> cancel(int orderId,
      {required int actorId, String? reason}) async {
    final row = _db.row(orderId);
    final actor = _db.userById(actorId);
    final allowed = actor != null &&
        (actor.role == AppUser.roleAdmin || row.customerId == actorId);
    if (!allowed) {
      throw OrderAccessException('Pengguna $actorId tidak boleh membatalkan.');
    }
    final r = _move(orderId, OrderTransitions.preWork, OrderTransitions.dibatalkan);
    r
      ..status = OrderTransitions.dibatalkan
      ..cancelReason = reason;
    return _db.toOrder(r);
  }
}

class _FakeReviews implements ReviewRepository {
  _FakeReviews(this._db);
  final _FakeDb _db;

  @override
  Future<Review> add(
      {required int orderId, required int rating, String? comment}) async {
    if (rating < 1 || rating > 5) {
      throw ArgumentError.value(rating, 'rating', 'harus 1..5');
    }
    final r = _db.orders[orderId];
    if (r == null || r.status != OrderTransitions.selesai) {
      throw StateError('Ulasan hanya untuk order yang selesai.');
    }
    if (_db.reviews.values.any((v) => v.orderId == orderId)) {
      throw StateError('Order $orderId sudah diulas.');
    }
    final review = Review(
      id: _db.nextReviewId(),
      orderId: orderId,
      rating: rating,
      comment: comment,
      createdAt: DateTime.now(),
    );
    _db.reviews[review.id] = review;
    return review;
  }

  @override
  Future<Review?> forOrder(int orderId) async =>
      _db.reviews.values.where((v) => v.orderId == orderId).firstOrNull;
}

class _FakeAdmin implements AdminRepository {
  _FakeAdmin(this._db);
  final _FakeDb _db;

  @override
  Future<AdminStats> stats() async {
    final all = _db.orders.values.map(_db.toOrder).toList();
    final done = all.where((o) => o.status == OrderTransitions.selesai);
    return AdminStats(
      totalOrders: all.length,
      activeOrders:
          all.where((o) => !OrderTransitions.finals.contains(o.status)).length,
      completedOrders: done.length,
      grossRevenue: done.fold(0, (t, o) => t + (o.amounts.totalDue ?? 0)),
      vemateFee: done.fold(0, (t, o) => t + o.amounts.serviceFee),
    );
  }

  @override
  Future<List<PartnerSummary>> partners() async => [
        for (final a in _db.accounts.values)
          if (a.user.role == AppUser.roleMitra)
            () {
              final done = _db.orders.values
                  .where((r) =>
                      r.partnerId == a.user.id &&
                      r.status == OrderTransitions.selesai)
                  .map(_db.toOrder)
                  .toList();
              return PartnerSummary(
                user: a.user,
                completedOrders: done.length,
                earnings: done.fold(
                    0, (t, o) => t + o.amounts.itemsApproved + o.amounts.visitFee),
              );
            }(),
      ];

  @override
  Future<void> setPartnerActive(int userId, bool active) async {
    final account = _db.accounts[userId];
    if (account == null || account.user.role != AppUser.roleMitra) {
      throw StateError('Mitra $userId tidak ada.');
    }
    account.user = account.user.copyWith(isActive: active);
  }

  @override
  Future<List<ServicePackage>> packages() => _db.loadPackages();

  @override
  Future<void> setPackagePrice(String code, int price) async {
    if (price < 0) throw ArgumentError.value(price, 'price', 'tidak boleh negatif');
    final list = await _db.loadPackages();
    final index = list.indexWhere((p) => p.code == code);
    if (index < 0) throw StateError('Paket $code tidak ada.');
    final p = list[index];
    list[index] = PackageCategory(
      code: p.code,
      label: p.label,
      minItems: p.minItems,
      isCheck: p.isCheck,
      priceFrom: price,
    );
  }
}
