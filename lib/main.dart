import 'package:flutter/material.dart';

import 'app/app.dart';
import 'data/api/mock_api_client.dart';
import 'data/demo/demo_order_store.dart';
import 'data/models/app_user.dart';
import 'data/repositories/fake/fake_repositories.dart';
import 'data/storage/token_storage.dart';

void main() {
  // Satu-satunya tempat memilih implementasi.
  // Versi lama: satu store dipakai bersama api dan AppServices.
  final tokenStorage = InMemoryTokenStorage();
  final store = DemoOrderStore();
  final api = MockApiClient(tokenStorage: tokenStorage, store: store);

  // v2 fase A: repository di memori. Fase B: ganti dengan SQLite.
  final repos = FakeRepositories();

  runApp(App(
    api: api,
    tokenStorage: tokenStorage,
    store: store,
    auth: repos.auth,
    vehicles: repos.vehicles,
    orders: repos.orders,
    reviews: repos.reviews,
    admin: repos.admin,
    currentUser: ValueNotifier<AppUser?>(null),
  ));
}
