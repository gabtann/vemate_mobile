import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vemate_mobile/app/app_services.dart';
import 'package:vemate_mobile/data/api/api_client.dart';
import 'package:vemate_mobile/data/api/mock_api_client.dart';
import 'package:vemate_mobile/data/storage/token_storage.dart';

void main() {
  testWidgets('AppServices.of(context) mengembalikan instance yang di-inject',
      (tester) async {
    final storage = InMemoryTokenStorage();
    final ApiClient api =
        MockApiClient(tokenStorage: storage, simulateLatency: false);
    late AppServices found;

    await tester.pumpWidget(
      AppServices(
        api: api,
        tokenStorage: storage,
        child: Builder(builder: (context) {
          found = AppServices.of(context);
          return const SizedBox();
        }),
      ),
    );

    expect(found.api, same(api));
    expect(found.tokenStorage, same(storage));
  });
}
