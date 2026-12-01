import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/order.dart';

/// Dilempar saat aksi tidak sah untuk skenario sekarang (meniru 409
/// `INVALID_STATE` dari server).
class InvalidTransitionException implements Exception {
  const InvalidTransitionException({
    required this.current,
    required this.from,
    required this.to,
  });

  /// Skenario aktif saat aksi dicoba.
  final String current;
  final String from;
  final String to;

  @override
  String toString() =>
      'InvalidTransitionException: transisi tidak sah $from -> $to '
      '(skenario sekarang: $current)';
}

/// State order bersama untuk prototipe 3 peran (Pelanggan, Mitra, Admin).
///
/// State = nama file skenario di `assets/mock/` (tanpa `.json`), karena model
/// immutable. Transisi sah mengikuti SPESIFIKASI-PILOT §5 (subset demo).
/// Nama method mengikuti service backend (`OrderStatusService`) supaya mudah
/// diganti ke API asli.
class DemoOrderStore {
  DemoOrderStore({
    AssetBundle? bundle,
    this.scenario = menungguMitra,
  }) : _bundle = bundle ?? rootBundle;

  static const menungguMitra = 'order_menunggu_mitra';
  static const diterima = 'order_diterima';
  static const menungguPersetujuan = 'order_menunggu_persetujuan';
  static const disetujui = 'order_disetujui';
  static const dikerjakan = 'order_dikerjakan';
  static const menungguPembayaran = 'order_menunggu_pembayaran';
  static const pembayaranPending = 'order_pembayaran_pending';
  static const selesai = 'order_selesai';
  static const dibatalkanGratis = 'order_dibatalkan_gratis';
  static const batalSetelahBerangkat = 'order_batal_setelah_berangkat';

  /// Status pra-kerja yang boleh dibatalkan (subset demo).
  static const preWork = {
    menungguMitra,
    diterima,
    menungguPersetujuan,
    disetujui,
  };

  /// Pasangan (from, to) yang sah. `placeOrder` tidak lewat tabel ini.
  static final Set<(String, String)> allowedTransitions = {
    (menungguMitra, diterima), // Mitra: acceptByPartner
    (diterima, menungguPersetujuan), // Mitra: submitInvoice
    (menungguPersetujuan, disetujui), // Pelanggan: decideInvoice
    (disetujui, dikerjakan), // Mitra: startWork
    (dikerjakan, menungguPembayaran), // Mitra: finishWork
    (menungguPembayaran, pembayaranPending), // Pelanggan: notifyPayment
    (pembayaranPending, selesai), // Admin: confirmPayment
    (pembayaranPending, menungguPembayaran), // Admin: rejectPayment
    for (final s in preWork) (s, dibatalkanGratis), // Pelanggan/Admin batal
    for (final s in preWork) (s, batalSetelahBerangkat), // Admin batal + tagihan
  };

  final AssetBundle _bundle;

  bool _hasPlacedOrder = false;

  /// True setelah [placeOrder] dipanggil. Mengubah [scenario] langsung
  /// (Dev Menu) tidak memengaruhinya.
  bool get hasPlacedOrder => _hasPlacedOrder;

  /// Skenario aktif. Setter langsung (Dev Menu) sengaja TIDAK divalidasi.
  String scenario;

  /// Order untuk skenario aktif.
  Future<Order> current() async {
    final raw = await _bundle.loadString('assets/mock/$scenario.json');
    return Order.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  /// Pindah skenario. Lempar [InvalidTransitionException] bila skenario
  /// sekarang bukan [from] atau pasangan (from, to) tidak ada di tabel.
  void move(String from, String to) {
    if (scenario != from || !allowedTransitions.contains((from, to))) {
      throw InvalidTransitionException(current: scenario, from: from, to: to);
    }
    scenario = to;
  }

  /// Tiap aksi menyebut status asalnya sendiri, supaya mis. `rejectPayment`
  /// tidak lolos dari `dikerjakan` hanya karena pasangan
  /// `dikerjakan -> menunggu_pembayaran` sah untuk `finishWork`.
  Future<Order> _action(Set<String> from, String to) {
    final source = from.contains(scenario) ? scenario : from.first;
    move(source, to);
    return current();
  }

  // Pelanggan

  /// Order baru selalu mulai dari `menunggu_mitra` (menggantikan order demo).
  Future<Order> placeOrder() {
    _hasPlacedOrder = true;
    scenario = menungguMitra;
    return current();
  }

  Future<Order> decideInvoice() => _action({menungguPersetujuan}, disetujui);
  Future<Order> notifyPayment() =>
      _action({menungguPembayaran}, pembayaranPending);
  Future<Order> cancelByCustomer() => _action(preWork, dibatalkanGratis);

  // Mitra

  Future<Order> acceptByPartner() => _action({menungguMitra}, diterima);
  Future<Order> submitInvoice() => _action({diterima}, menungguPersetujuan);
  Future<Order> startWork() => _action({disetujui}, dikerjakan);
  Future<Order> finishWork() => _action({dikerjakan}, menungguPembayaran);

  // Admin

  Future<Order> confirmPayment() => _action({pembayaranPending}, selesai);
  Future<Order> rejectPayment() =>
      _action({pembayaranPending}, menungguPembayaran);
  Future<Order> cancelByAdmin({bool charge = false}) =>
      _action(preWork, charge ? batalSetelahBerangkat : dibatalkanGratis);
}
