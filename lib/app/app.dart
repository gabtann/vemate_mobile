import 'package:flutter/material.dart';

import '../data/api/api_client.dart';
import '../data/demo/demo_order_store.dart';
import '../data/storage/token_storage.dart';
import '../features/admin/admin_order_screen.dart';
import '../features/cancel/cancel_dialog.dart';
import '../features/dev_menu/dev_menu_screen.dart';
import '../features/invoice/invoice_screen.dart';
import '../features/mitra/mitra_order_screen.dart';
import '../features/order_form/order_form_screen.dart';
import '../features/order_status/order_status_screen.dart';
import '../features/paket/paket_screen.dart';
import '../features/payment/payment_screen.dart';
import '../features/role_picker/role_picker_screen.dart';
import 'app_services.dart';
import 'theme.dart';

class AppRoutes {
  const AppRoutes._();

  static const rolePicker = '/';
  static const mitra = '/mitra';
  static const admin = '/admin';
  static const devMenu = '/dev-menu';
  static const paket = '/paket';
  static const orderForm = '/order-form';

  static const orderStatus = '/order-status';
  static const invoice = '/invoice';
  static const payment = '/payment';
}

class App extends StatelessWidget {
  const App({
    super.key,
    required this.api,
    required this.tokenStorage,
    required this.store,
  });

  final ApiClient api;
  final TokenStorage tokenStorage;
  final DemoOrderStore store;

  @override
  Widget build(BuildContext context) {
    return AppServices(
      api: api,
      tokenStorage: tokenStorage,
      store: store,
      child: MaterialApp(
        title: 'Vemate',
        theme: buildAppTheme(),
        initialRoute: AppRoutes.rolePicker,
        routes: {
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
