import 'package:flutter/material.dart';

import '../common/coming_soon.dart';

/// TODO Nadhif: isi layar ini. Data hanya lewat `AppServices.of(context).<repo>`,
/// warna hanya lewat Theme.of(context).
class VehicleFormScreen extends StatelessWidget {
  const VehicleFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScaffold(
      title: 'Form Motor',
      owner: 'Nadhif',
    );
  }
}
