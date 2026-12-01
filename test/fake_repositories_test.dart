import 'package:flutter_test/flutter_test.dart';
import 'package:vemate_mobile/data/models/app_user.dart';
import 'package:vemate_mobile/data/repositories/auth_repository.dart';
import 'package:vemate_mobile/data/repositories/fake/fake_repositories.dart';
import 'package:vemate_mobile/data/repositories/order_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeRepositories repos;
  setUp(() => repos = FakeRepositories());

  Future<AppUser> login(String phone, String password) =>
      repos.auth.login(phone: phone, password: password);

  group('auth', () {
    test('login akun demo tiap peran', () async {
      expect((await login(DemoAccounts.adminPhone, DemoAccounts.adminPassword))
          .role, AppUser.roleAdmin);
      expect((await login(DemoAccounts.mitraAPhone, DemoAccounts.mitraPassword))
          .role, AppUser.roleMitra);
      expect((await login(DemoAccounts.mitraBPhone, DemoAccounts.mitraPassword))
          .role, AppUser.roleMitra);
      final customer = await login(
          DemoAccounts.pelangganPhone, DemoAccounts.pelangganPassword);
      expect(customer.role, AppUser.rolePelanggan);
      expect((await repos.auth.restoreSession())!.id, customer.id);
      await repos.auth.logout();
      expect(await repos.auth.restoreSession(), isNull);
    });

    test('login salah ditolak', () async {
      await expectLater(
        login(DemoAccounts.adminPhone, 'salah'),
        throwsA(isA<AuthException>().having(
            (e) => e.code, 'code', AuthException.invalidCredentials)),
      );
      await expectLater(
        login('089999999999', 'admin123'),
        throwsA(isA<AuthException>()),
      );
    });

    test('register selalu pelanggan, nomor ganda ditolak', () async {
      final user = await repos.auth
          .register(name: 'Sari', phone: '081200000009', password: 'rahasia1');
      expect(user.role, AppUser.rolePelanggan);
      await expectLater(
        repos.auth.register(
            name: 'X', phone: DemoAccounts.adminPhone, password: 'rahasia1'),
        throwsA(isA<AuthException>()
            .having((e) => e.code, 'code', AuthException.phoneTaken)),
      );
    });

    test('mitra nonaktif tidak bisa login', () async {
      final mitra =
          await login(DemoAccounts.mitraBPhone, DemoAccounts.mitraPassword);
      await repos.admin.setPartnerActive(mitra.id, false);
      await expectLater(
        login(DemoAccounts.mitraBPhone, DemoAccounts.mitraPassword),
        throwsA(isA<AuthException>()
            .having((e) => e.code, 'code', AuthException.inactive)),
      );
    });
  });

  group('order', () {
    late AppUser customer, mitraA, mitraB, admin;
    late int vehicleId;

    setUp(() async {
      admin = await login(DemoAccounts.adminPhone, DemoAccounts.adminPassword);
      mitraA = await login(DemoAccounts.mitraAPhone, DemoAccounts.mitraPassword);
      mitraB = await login(DemoAccounts.mitraBPhone, DemoAccounts.mitraPassword);
      customer = await login(
          DemoAccounts.pelangganPhone, DemoAccounts.pelangganPassword);
      vehicleId = (await repos.vehicles.listMine(customer.id)).single.id!;
    });

    Future<int> create() => repos.orders.create(
          customerId: customer.id,
          vehicleId: vehicleId,
          packageCode: 'ganti_oli',
          address: 'Jl. Contoh No. 1',
        );

    const items = [
      InvoiceItemInput(description: 'Ganti Oli', qty: 1, unitPrice: 60000),
    ];

    test('alur penuh create sampai confirm', () async {
      final o = repos.orders;
      final id = await create();
      expect((await o.get(id)).status, 'menunggu_mitra');
      expect((await o.listIncomingForPartner(mitraA.id)).map((e) => e.orderId),
          contains(id));

      final accepted = await o.acceptByPartner(id, mitraA.id);
      expect(accepted.status, 'diterima');
      expect(accepted.partner!.name, mitraA.name);

      final invoiced = await o.submitInvoice(id, mitraA.id, items);
      expect(invoiced.status, 'menunggu_persetujuan');
      expect(invoiced.actions, containsAll(['decide_invoice', 'cancel']));

      expect((await o.decideInvoice(id, approve: true)).status, 'disetujui');
      expect((await o.startWork(id, mitraA.id)).status, 'dikerjakan');

      final unpaid = await o.finishWork(id, mitraA.id);
      expect(unpaid.status, 'menunggu_pembayaran');
      expect(unpaid.actions, ['pay']);
      // 60000 + ongkos datang 10000 + fee 10% (7000) = 77000, sama dengan mock.
      expect(unpaid.amounts.totalDue, 77000);

      final pending = await o.pay(id, 'qris');
      expect(pending.payment!.status, 'pending');
      expect(pending.actions, isEmpty);

      final done = await o.confirmPayment(id, admin.id);
      expect(done.status, 'selesai');
      expect(done.payment!.status, 'confirmed');

      expect((await o.listHistoryForPartner(mitraA.id)).single.orderId, id);
      expect(await o.listByCustomer(customer.id, activeOnly: true), isEmpty);

      final stats = await repos.admin.stats();
      expect(stats.completedOrders, 1);
      expect(stats.grossRevenue, 77000);
      expect(stats.vemateFee, 7000);

      final review =
          await repos.reviews.add(orderId: id, rating: 5, comment: 'Mantap');
      expect((await repos.reviews.forOrder(id))!.id, review.id);
    });

    test('transisi tidak sah melempar InvalidTransitionException', () async {
      final o = repos.orders;
      final id = await create();

      await expectLater(o.decideInvoice(id, approve: true),
          throwsA(isA<InvalidTransitionException>()));
      await expectLater(
          o.pay(id, 'cash'), throwsA(isA<InvalidTransitionException>()));
      await expectLater(o.confirmPayment(id, admin.id),
          throwsA(isA<InvalidTransitionException>()));

      await o.acceptByPartner(id, mitraA.id);
      // Sudah diterima mitra A: mitra B tidak bisa menerima lagi.
      await expectLater(o.acceptByPartner(id, mitraB.id),
          throwsA(isA<InvalidTransitionException>()));
      // Mitra B bukan pemilik order.
      await expectLater(o.submitInvoice(id, mitraB.id, items),
          throwsA(isA<OrderAccessException>()));

      await o.submitInvoice(id, mitraA.id, items);
      await o.decideInvoice(id, approve: true);
      await o.startWork(id, mitraA.id);
      // Sudah dikerjakan: tidak bisa dibatalkan.
      await expectLater(o.cancel(id, actorId: customer.id),
          throwsA(isA<InvalidTransitionException>()));
      // rejectPayment tidak lolos dari dikerjakan.
      await expectLater(o.rejectPayment(id, admin.id),
          throwsA(isA<InvalidTransitionException>()));
    });

    test('tolak invoice -> revisi -> kirim ulang versi 2', () async {
      final o = repos.orders;
      final id = await create();
      await o.acceptByPartner(id, mitraA.id);
      await o.submitInvoice(id, mitraA.id, items);
      expect((await o.decideInvoice(id, approve: false)).status, 'revisi');
      final v2 = await o.submitInvoice(id, mitraA.id, items);
      expect(v2.status, 'menunggu_persetujuan');
      expect(v2.invoice!.version, 2);
    });

    test('rejectByPartner menyembunyikan order dari mitra itu saja', () async {
      final id = await create();
      await repos.orders.rejectByPartner(id, mitraA.id);
      expect(await repos.orders.listIncomingForPartner(mitraA.id), isEmpty);
      expect((await repos.orders.listIncomingForPartner(mitraB.id)).single
          .orderId, id);
    });

    test('rejectPayment lalu bayar lagi; batal oleh pelanggan', () async {
      final o = repos.orders;
      final id = await create();
      await o.acceptByPartner(id, mitraA.id);
      await o.submitInvoice(id, mitraA.id, items);
      await o.decideInvoice(id, approve: true);
      await o.startWork(id, mitraA.id);
      await o.finishWork(id, mitraA.id);
      await o.pay(id, 'cash');
      final rejected = await o.rejectPayment(id, admin.id);
      expect(rejected.payment!.status, 'rejected');
      expect(rejected.actions, ['pay']);
      expect((await o.pay(id, 'qris')).payment!.status, 'pending');

      final other = await create();
      final cancelled =
          await o.cancel(other, actorId: customer.id, reason: 'Batal');
      expect(cancelled.status, 'dibatalkan');
      expect(cancelled.cancel!.reason, 'Batal');
    });
  });

  test('admin: paket dari aset dan ubah harga', () async {
    final packages = await repos.admin.packages();
    expect(packages, hasLength(7));
    await repos.admin.setPackagePrice('servis_ringan', 90000);
    final updated = (await repos.admin.packages())
        .firstWhere((p) => p.code == 'servis_ringan');
    expect(updated.priceFrom, 90000);
    expect((await repos.admin.partners()), hasLength(2));
  });
}
