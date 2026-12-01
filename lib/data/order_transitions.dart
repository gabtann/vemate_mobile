/// Status order dan transisi yang sah (SPESIFIKASI-PILOT §5, subset v2).
/// Dipakai bersama oleh repository v2; [InvalidTransitionException] juga
/// dipakai `DemoOrderStore` (versi prototipe lama).
library;

/// Dilempar saat aksi tidak sah untuk status sekarang (meniru 409
/// `INVALID_STATE` dari server).
class InvalidTransitionException implements Exception {
  const InvalidTransitionException({
    required this.current,
    required this.from,
    required this.to,
  });

  /// Status (atau skenario) saat aksi dicoba.
  final String current;
  final String from;
  final String to;

  @override
  String toString() =>
      'InvalidTransitionException: transisi tidak sah $from -> $to '
      '(skenario sekarang: $current)';
}

/// Nilai `status` order (API.md v1.2) dan tabel transisi.
///
/// [pembayaranPending] bukan nilai `status` di API: ia status turunan
/// `menunggu_pembayaran` + `payment.status == pending`, supaya bayar,
/// konfirmasi, dan tolak bayar bisa dijaga oleh tabel yang sama.
abstract final class OrderTransitions {
  static const menungguMitra = 'menunggu_mitra';
  static const diterima = 'diterima';
  static const menungguPersetujuan = 'menunggu_persetujuan';
  static const revisi = 'revisi';
  static const disetujui = 'disetujui';
  static const dikerjakan = 'dikerjakan';
  static const menungguPembayaran = 'menunggu_pembayaran';
  static const pembayaranPending = 'pembayaran_pending';
  static const selesai = 'selesai';
  static const dibatalkan = 'dibatalkan';

  /// Status pra-kerja: boleh dibatalkan.
  static const preWork = {
    menungguMitra,
    diterima,
    menungguPersetujuan,
    revisi,
    disetujui,
  };

  /// Status akhir.
  static const finals = {selesai, dibatalkan};

  /// Pasangan (from, to) yang sah.
  static final Set<(String, String)> allowed = {
    (menungguMitra, diterima), // Mitra: acceptByPartner
    (diterima, menungguPersetujuan), // Mitra: submitInvoice
    (revisi, menungguPersetujuan), // Mitra: submitInvoice (versi baru)
    (menungguPersetujuan, disetujui), // Pelanggan: decideInvoice(approve)
    (menungguPersetujuan, revisi), // Pelanggan: decideInvoice(tolak)
    (disetujui, dikerjakan), // Mitra: startWork
    (dikerjakan, menungguPembayaran), // Mitra: finishWork
    (menungguPembayaran, pembayaranPending), // Pelanggan: pay
    (pembayaranPending, selesai), // Admin: confirmPayment
    (pembayaranPending, menungguPembayaran), // Admin: rejectPayment
    for (final s in preWork) (s, dibatalkan), // Pelanggan/Admin: cancel
  };

  /// Pastikan [current] termasuk [from] dan pasangan (current, to) sah.
  /// Tiap aksi menyebut status asalnya sendiri, supaya aksi lain yang kebetulan
  /// punya pasangan sama tidak ikut lolos.
  static void ensure({
    required String current,
    required Set<String> from,
    required String to,
  }) {
    if (!from.contains(current) || !allowed.contains((current, to))) {
      throw InvalidTransitionException(
        current: current,
        from: from.contains(current) ? current : from.first,
        to: to,
      );
    }
  }
}
