import 'package:flutter/material.dart';

import '../data/api/api_client.dart';
import '../data/demo/demo_order_store.dart';
import '../data/models/app_user.dart';
import '../data/repositories/admin_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/fake/fake_repositories.dart';
import '../data/repositories/order_repository.dart';
import '../data/repositories/review_repository.dart';
import '../data/repositories/vehicle_repository.dart';
import '../data/storage/token_storage.dart';
import '../features/admin/admin_order_screen.dart';
import '../features/admin_v2/admin_dashboard_screen.dart';
import '../features/admin_v2/admin_order_detail_screen.dart';
import '../features/admin_v2/admin_order_list_screen.dart';
import '../features/admin_v2/admin_package_screen.dart';
import '../features/admin_v2/admin_partner_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/cancel/cancel_dialog.dart';
import '../features/dev_menu/dev_menu_screen.dart';
import '../features/invoice/invoice_screen.dart';
import '../features/mitra/mitra_order_screen.dart';
import '../features/mitra_v2/mitra_history_screen.dart';
import '../features/mitra_v2/mitra_home_screen.dart';
import '../features/mitra_v2/mitra_invoice_form_screen.dart';
import '../features/mitra_v2/mitra_order_detail_screen.dart';
import '../features/order_form/order_form_screen.dart';
import '../features/order_status/order_status_screen.dart';
import '../features/order_v2/customer_order_detail_screen.dart';
import '../features/order_v2/order_create_screen.dart';
import '../features/paket/paket_screen.dart';
import '../features/payment/payment_screen.dart';
import '../features/pelanggan/order_history_screen.dart';
import '../features/pelanggan/pelanggan_home_screen.dart';
import '../features/pelanggan/profile_screen.dart';
import '../features/pelanggan/review_screen.dart';
import '../features/pelanggan/vehicle_form_screen.dart';
import '../features/pelanggan/vehicle_list_screen.dart';
import '../features/role_picker/role_picker_screen.dart';
import 'app_services.dart';
import 'theme.dart';

class AppRoutes {
  const AppRoutes._();

  // v2: login dan beranda per peran.
  static const login = '/';
  static const register = '/daftar';

  // v2 Pelanggan (Nadhif, kecuali riwayat & ulasan: Hanz/Aji).
  static const pelangganHome = '/pelanggan';
  static const profile = '/profil';
  static const vehicles = '/motor';
  static const vehicleForm = '/motor/form';
  static const orderHistory = '/riwayat';
  static const review = '/ulasan'; // arguments: orderId (int)

  // v2 Order pelanggan.
  static const orderCreate = '/order-baru'; // Aji
  static const customerOrderDetail = '/order-detail'; // Hanz, arguments: orderId (int)

  // v2 Mitra (Hanz).
  static const mitraHome = '/mitra-v2';
  static const mitraOrderDetail = '/mitra-v2/order'; // arguments: orderId
  static const mitraInvoiceForm = '/mitra-v2/invoice'; // arguments: orderId
  static const mitraHistory = '/mitra-v2/riwayat';

  // v2 Admin (Aji).
  static const adminDashboard = '/admin-v2';
  static const adminOrders = '/admin-v2/orders';
  static const adminOrderDetail = '/admin-v2/order'; // arguments: orderId
  static const adminPartners = '/admin-v2/mitra';
  static const adminPackages = '/admin-v2/paket';

  // Prototipe lama (tetap ada).
  static const rolePicker = '/pilih-peran';
  static const mitra = '/mitra';
  static const admin = '/admin';
  static const devMenu = '/dev-menu';
  static const paket = '/paket';
  static const orderForm = '/order-form';
  static const orderStatus = '/order-status';
  static const invoice = '/invoice';
  static const payment = '/payment';

  /// Beranda v2 untuk peran pengguna.
  static String homeFor(String role) => switch (role) {
        AppUser.roleMitra => mitraHome,
        AppUser.roleAdmin => adminDashboard,
        _ => pelangganHome,
      };
}

class App extends StatelessWidget {
  /// Repository v2 dan [currentUser] opsional: bila kosong dipakai
  /// [FakeRepositories] baru (memudahkan tes). [initialRoute] default login.
  factory App({
    Key? key,
    required ApiClient api,
    required TokenStorage tokenStorage,
    required DemoOrderStore store,
    AuthRepository? auth,
    VehicleRepository? vehicles,
    OrderRepository? orders,
    ReviewRepository? reviews,
    AdminRepository? admin,
    ValueNotifier<AppUser?>? currentUser,
    String initialRoute = AppRoutes.login,
  }) {
    final fake = (auth == null ||
            vehicles == null ||
            orders == null ||
            reviews == null ||
            admin == null)
        ? FakeRepositories()
        : null;
    return App._(
      key: key,
      api: api,
      tokenStorage: tokenStorage,
      store: store,
      auth: auth ?? fake!.auth,
      vehicles: vehicles ?? fake!.vehicles,
      orders: orders ?? fake!.orders,
      reviews: reviews ?? fake!.reviews,
      admin: admin ?? fake!.admin,
      currentUser: currentUser ?? ValueNotifier<AppUser?>(null),
      initialRoute: initialRoute,
    );
  }

  const App._({
    super.key,
    required this.api,
    required this.tokenStorage,
    required this.store,
    required this.auth,
    required this.vehicles,
    required this.orders,
    required this.reviews,
    required this.admin,
    required this.currentUser,
    required this.initialRoute,
  });

  final ApiClient api;
  final TokenStorage tokenStorage;
  final DemoOrderStore store;
  final AuthRepository auth;
  final VehicleRepository vehicles;
  final OrderRepository orders;
  final ReviewRepository reviews;
  final AdminRepository admin;
  final ValueNotifier<AppUser?> currentUser;
  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return AppServices(
      api: api,
      tokenStorage: tokenStorage,
      store: store,
      auth: auth,
      vehicles: vehicles,
      orders: orders,
      reviews: reviews,
      admin: admin,
      currentUser: currentUser,
      child: MaterialApp(
        title: 'Vemate',
        theme: buildAppTheme(),
        initialRoute: initialRoute,
        routes: {
          // v2
          AppRoutes.login: (_) => const LoginScreen(),
          AppRoutes.register: (_) => const RegisterScreen(),
          AppRoutes.pelangganHome: (_) => const PelangganHomeScreen(),
          AppRoutes.profile: (_) => const ProfileScreen(),
          AppRoutes.vehicles: (_) => const VehicleListScreen(),
          AppRoutes.vehicleForm: (_) => const VehicleFormScreen(),
          AppRoutes.orderHistory: (_) => const OrderHistoryScreen(),
          AppRoutes.review: (_) => const ReviewScreen(),
          AppRoutes.orderCreate: (_) => const OrderCreateScreen(),
          AppRoutes.customerOrderDetail: (_) =>
              const CustomerOrderDetailScreen(),
          AppRoutes.mitraHome: (_) => const MitraHomeScreen(),
          AppRoutes.mitraOrderDetail: (_) => const MitraOrderDetailScreen(),
          AppRoutes.mitraInvoiceForm: (_) => const MitraInvoiceFormScreen(),
          AppRoutes.mitraHistory: (_) => const MitraHistoryScreen(),
          AppRoutes.adminDashboard: (_) => const AdminDashboardScreen(),
          AppRoutes.adminOrders: (_) => const AdminOrderListScreen(),
          AppRoutes.adminOrderDetail: (_) => const AdminOrderDetailScreen(),
          AppRoutes.adminPartners: (_) => const AdminPartnerScreen(),
          AppRoutes.adminPackages: (_) => const AdminPackageScreen(),
          // Prototipe lama
          AppRoutes.rolePicker: (_) => const RolePickerScreen(),
          AppRoutes.mitra: (_) => const MitraOrderScreen(),
          AppRoutes.admin: (_) => const AdminOrderScreen(),
          AppRoutes.devMenu: (_) => const DevMenuScreen(),
          AppRoutes.paket: (_) => const PaketScreen(),
          AppRoutes.orderForm: (_) => const OrderFormScreen(),
          AppRoutes.orderStatus: (_) => const OrderStatusScreen(),
          AppRoutes.invoice: (_) => const InvoiceScreen(),
          AppRoutes.payment: (_) => const PaymentScreen(),
        },
      ),
    );
  }
}

/// Dialog pembatalan (Langkah 6), dibuka dari layar lain.
Future<void> showCancelDialog(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const CancelDialog());
