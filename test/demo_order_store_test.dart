import 'package:flutter_test/flutter_test.dart';
import 'package:vemate_mobile/data/demo/demo_order_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DemoOrderStore store;

  setUp(() => store = DemoOrderStore());

  Matcher invalid(String from, String to) =>
      throwsA(isA<InvalidTransitionException>()
          .having((e) => e.from, 'from', from)
          .having((e) => e.to, 'to', to)
          .having((e) => e.toString(), 'toString',
              allOf(contains(from), contains(to))));

  test('order_dikerjakan ter-parse: dikerjakan tanpa item tambahan', () async {
    store.scenario = DemoOrderStore.dikerjakan;
    final o = await store.current();
    expect(o.status, 'dikerjakan');
    expect(o.actions, isEmpty);
    expect(o.invoice!.items.where((i) => i.isAddition), isEmpty);
    expect(o.amounts.itemsPending, 0);
    expect(o.amounts.totalDue,
        o.amounts.itemsApproved + o.amounts.visitFee + o.amounts.serviceFee);
  });

  test('(a) happy path 3 peran sampai selesai', () async {
    store.scenario = DemoOrderStore.selesai; // sisa order lama
    expect((await store.placeOrder()).status, 'menunggu_mitra');
    expect((await store.acceptByPartner()).status, 'diterima');
    expect((await store.submitInvoice()).status, 'menunggu_persetujuan');
    expect((await store.decideInvoice()).status, 'disetujui');
    expect((await store.startWork()).status, 'dikerjakan');
    final unpaid = await store.finishWork();
    expect(unpaid.status, 'menunggu_pembayaran');
    expect(unpaid.actions, ['pay']);
    final pending = await store.notifyPayment();
    expect(pending.payment!.status, 'pending');
    expect(pending.actions, isEmpty);
    expect((await store.confirmPayment()).status, 'selesai');
    expect(store.scenario, DemoOrderStore.selesai);
  });

  test('(b) transisi tidak sah melempar error dan state tidak berubah', () {
    expect(() => store.startWork(),
        invalid(DemoOrderStore.disetujui, DemoOrderStore.dikerjakan));
    expect(store.scenario, DemoOrderStore.menungguMitra);

    expect(
        () => store.move(DemoOrderStore.menungguMitra, DemoOrderStore.selesai),
        invalid(DemoOrderStore.menungguMitra, DemoOrderStore.selesai));

    // from cocok dengan tabel tapi bukan skenario sekarang.
    expect(() => store.move(DemoOrderStore.diterima,
            DemoOrderStore.menungguPersetujuan),
        invalid(DemoOrderStore.diterima, DemoOrderStore.menungguPersetujuan));

    // Pasangan dikerjakan -> menunggu_pembayaran sah untuk finishWork,
    // tetapi rejectPayment tetap ditolak dari dikerjakan.
    store.scenario = DemoOrderStore.dikerjakan;
    expect(() => store.rejectPayment(),
        invalid(DemoOrderStore.pembayaranPending,
            DemoOrderStore.menungguPembayaran));
    expect(store.scenario, DemoOrderStore.dikerjakan);

    // Selesai tidak bisa dibatalkan.
    store.scenario = DemoOrderStore.selesai;
    expect(() => store.cancelByAdmin(), throwsA(isA<InvalidTransitionException>()));
  });

  test('(c) rejectPayment kembali ke menunggu_pembayaran dan bisa bayar lagi',
      () async {
    store.scenario = DemoOrderStore.pembayaranPending;
    final o = await store.rejectPayment();
    expect(o.status, 'menunggu_pembayaran');
    expect(o.actions, ['pay']);
    expect((await store.notifyPayment()).payment!.status, 'pending');
  });

  test('(d) cancelByAdmin tanpa dan dengan tagihan', () async {
    for (final s in DemoOrderStore.preWork) {
      store.scenario = s;
      final free = await store.cancelByAdmin();
      expect(free.status, 'dibatalkan', reason: s);
      expect(free.cancel!.kind, 'sebelum_berangkat', reason: s);
    }

    store.scenario = DemoOrderStore.diterima;
    final charged = await store.cancelByAdmin(charge: true);
    expect(charged.status, 'menunggu_pembayaran');
    expect(charged.cancel!.kind, 'setelah_berangkat');

    store.scenario = DemoOrderStore.dikerjakan;
    expect(() => store.cancelByAdmin(charge: true),
        throwsA(isA<InvalidTransitionException>()));
  });

  test('(e) set skenario langsung (Dev Menu) tidak divalidasi', () async {
    store.scenario = 'order_revisi';
    expect((await store.current()).status, 'revisi');
    store.scenario = DemoOrderStore.selesai;
    expect((await store.current()).status, 'selesai');
  });

  test('hasPlacedOrder: false di awal, true setelah placeOrder', () async {
    expect(store.hasPlacedOrder, isFalse);
    await store.placeOrder();
    expect(store.hasPlacedOrder, isTrue);
  });

  test('hasPlacedOrder tidak berubah oleh set skenario langsung', () {
    store.scenario = DemoOrderStore.dikerjakan;
    expect(store.hasPlacedOrder, isFalse);
  });
}
