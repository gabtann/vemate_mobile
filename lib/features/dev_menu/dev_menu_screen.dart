import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/app.dart';
import '../../app/app_services.dart';
import '../../data/api/mock_api_client.dart';

/// SEMENTARA: layar awal untuk mendemokan tiap layar secara terpisah.
class DevMenuScreen extends StatelessWidget {
  const DevMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void go(String route, [Object? args]) =>
        Navigator.of(context).pushNamed(route, arguments: args);

    return Scaffold(
      appBar: AppBar(title: const Text('Dev Menu')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton(
            onPressed: () => go(AppRoutes.paket),
            child: const Text('Langkah 1 - Paket (Nadhif)'),
          ),
          FilledButton(
            onPressed: () => go(AppRoutes.orderForm),
            child: const Text('Langkah 2 - Form Order (Nadhif)'),
          ),
          FilledButton(
            onPressed: () => go(AppRoutes.invoice),
            child: const Text('Langkah 5 - Invoice (Aji)'),
          ),
          FilledButton(
            onPressed: () => showCancelDialog(context),
            child: const Text('Langkah 6 - Dialog Batal (Hanz)'),
          ),
          FilledButton(
            onPressed: () => go(AppRoutes.payment),
            child: const Text('Langkah 7 - Pembayaran (Aji)'),
          ),
          const Divider(height: 32),
          const Text('Langkah 4 + 8 - Status Order (Hanz), pilih mock:'),
          for (final entry in MockOrderScenarios.all.entries)
            OutlinedButton(
              onPressed: () {
                final api = AppServices.apiOf(context);
                if (api is MockApiClient) api.scenario = entry.key;
                go(AppRoutes.orderStatus);
              },
              child: Text(entry.value),
            ),
        ],
      ),
    );
  }
}
