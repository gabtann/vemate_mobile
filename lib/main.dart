import 'package:flutter/material.dart';

import 'app/app.dart';
import 'data/api/mock_api_client.dart';
import 'data/storage/token_storage.dart';

void main() {
  // Satu-satunya tempat memilih implementasi (mock sekarang, API asli nanti).
  final tokenStorage = InMemoryTokenStorage();
  final api = MockApiClient(tokenStorage: tokenStorage);
  runApp(App(api: api, tokenStorage: tokenStorage));
}
