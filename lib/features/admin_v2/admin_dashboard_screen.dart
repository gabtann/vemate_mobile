import 'package:flutter/material.dart';

import '../common/coming_soon.dart';

/// TODO Aji: isi layar ini. Data hanya lewat `AppServices.of(context).<repo>`,
/// warna hanya lewat Theme.of(context).
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScaffold(
      title: 'Dasbor Admin',
      owner: 'Aji',
      showLogout: true,
    );
  }
}
