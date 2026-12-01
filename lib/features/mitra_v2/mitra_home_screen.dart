import 'package:flutter/material.dart';

import '../common/coming_soon.dart';

/// TODO Hanz: isi layar ini. Data hanya lewat `AppServices.of(context).<repo>`,
/// warna hanya lewat Theme.of(context).
class MitraHomeScreen extends StatelessWidget {
  const MitraHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScaffold(
      title: 'Order Masuk',
      owner: 'Hanz',
      showLogout: true,
    );
  }
}
