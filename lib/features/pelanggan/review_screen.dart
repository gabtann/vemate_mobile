import 'package:flutter/material.dart';

import '../common/coming_soon.dart';

/// TODO Gabriel: isi layar ini. Data hanya lewat `AppServices.of(context).<repo>`,
/// warna hanya lewat Theme.of(context).
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScaffold(
      title: 'Ulasan',
      owner: 'Gabriel (argumen: orderId)',
    );
  }
}
