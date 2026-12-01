import 'package:flutter/material.dart';

import '../common/coming_soon.dart';

/// TODO Hanz/Aji (siapa selesai duluan): isi layar ini. Data hanya lewat `AppServices.of(context).<repo>`,
/// warna hanya lewat Theme.of(context).
class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScaffold(
      title: 'Riwayat Pesanan',
      owner: 'Hanz/Aji (siapa selesai duluan)',
    );
  }
}
