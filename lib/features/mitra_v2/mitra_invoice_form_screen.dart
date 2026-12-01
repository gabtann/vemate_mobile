import 'package:flutter/material.dart';

import '../common/coming_soon.dart';

/// TODO Hanz: isi layar ini. Data hanya lewat `AppServices.of(context).<repo>`,
/// warna hanya lewat Theme.of(context).
class MitraInvoiceFormScreen extends StatelessWidget {
  const MitraInvoiceFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScaffold(
      title: 'Form Invoice',
      owner: 'Hanz (argumen: orderId)',
    );
  }
}
