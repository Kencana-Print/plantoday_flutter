import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/core/network/api_client.dart';
import 'package:plantoday_flutter/providers/auth_provider.dart';
import 'package:plantoday_flutter/screens/permintaan_harga/permintaan_harga_form_screen.dart';

void main() {
  setUpAll(() => dotenv.testLoad(mergeWith: {'API_BASE_URL': 'http://localhost'}));

  testWidgets('Reset mengosongkan isian setelah dikonfirmasi', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final api = ApiClient();
    api.dio.interceptors
      ..clear()
      ..add(
        InterceptorsWrapper(
          onRequest: (o, h) => h.resolve(
            Response(requestOptions: o, data: {'success': true, 'data': []}),
          ),
        ),
      );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const MaterialApp(home: PermintaanHargaFormScreen()),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    final field = find.byType(TextFormField).first;
    await tester.enterText(field, 'ISIAN UJI');
    expect(find.text('ISIAN UJI'), findsOneWidget);

    // Batal tidak menghapus apa pun.
    await tester.tap(find.text('Reset'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Batal'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('ISIAN UJI'), findsOneWidget);

    await tester.tap(find.text('Reset'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Reset').last);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('ISIAN UJI'), findsNothing);

    // Habiskan timer permintaan jaringan sebelum test selesai.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
