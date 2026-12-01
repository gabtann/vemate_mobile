import 'package:flutter/material.dart';

import 'app/app.dart';
import 'data/api/mock_api_client.dart';
import 'data/demo/demo_order_store.dart';
import 'data/storage/token_storage.dart';

void main() {
  // Satu-satunya tempat memilih implementasi (mock sekarang, API asli nanti).
  // Satu store dipakai bersama api dan AppServices (Pelanggan/Mitra/Admin).
  final tokenStorage = InMemoryTokenStorage();
  final store = DemoOrderStore();
  final api = MockApiClient(tokenStorage: tokenStorage, store: store);
  runApp(App(api: api, tokenStorage: tokenStorage, store: store));
}
