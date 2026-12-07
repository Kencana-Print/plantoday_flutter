import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/core/network/api_client.dart';
import 'package:plantoday_flutter/providers/auth_provider.dart';
import 'package:plantoday_flutter/screens/permintaan_harga/permintaan_harga_form_screen.dart';

void main() {
  setUpAll(
    () => dotenv.testLoad(mergeWith: {'API_BASE_URL': 'http://localhost'}),
  );

  testWidgets('pilihan hanya dari master, gagal muat bisa dicoba lagi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Peringatan lama dari radio ongkir (efek ketuk tertutup latar), di luar
    // yang diuji di sini.
    final report = FlutterError.onError!;
    FlutterError.onError = (details) {
      if (!'${details.exception}'.contains('ListTile background color')) {
        report(details);
      }
    };

    var online = false;
    final api = ApiClient();
    api.dio.interceptors
      ..clear()
      ..add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            if (!online) return h.reject(DioException(requestOptions: o));
            h.resolve(
              Response(
                requestOptions: o,
                data: {
                  'success': true,
                  'data': {
                    'spanduk': [
                      {
                        'metode': 'MACHINE',
                        'jenis_kain': 'KAIN MASTER',
                        'lebar': '120',
                      },
                    ],
                    'mmt': [
                      {
                        'kategori': 'VYNIL',
                        'bahan_kode': 'X1',
                        'nama_bahan': 'Bahan Master',
                      },
                    ],
                  },
                },
              ),
            );
          },
        ),
      );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const MaterialApp(home: PermintaanHargaFormScreen()),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    // Tab Spanduk (bawaan) tidak boleh menampilkan daftar karangan.
    expect(find.textContaining('Gagal memuat data Spanduk'), findsOneWidget);
    for (final palsu in ['POLYESTER 50/36', 'TC 60/44', 'Obras']) {
      expect(find.text(palsu), findsNothing);
    }

    await tester.tap(find.text('5 - MMT'));
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('Gagal memuat bahan MMT'), findsOneWidget);
    expect(find.textContaining('Frontlite'), findsNothing);

    online = true;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Bahan Master'), findsOneWidget);
    expect(find.textContaining('Gagal memuat bahan MMT'), findsNothing);

    await tester.tap(find.text('1 - SPANDUK'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('KAIN MASTER'), findsOneWidget);

    // Garmen: daftar kain yang gagal dimuat menawarkan Coba Lagi.
    online = false;
    await tester.tap(find.text('4 - GARMEN'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Pilih jenis kain garmen...'));
    // Dua kali pump: satu memulai animasi lembar bawah, satu menuntaskannya.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Gagal memuat jenis kain'), findsOneWidget);

    online = true;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Gagal memuat jenis kain'), findsNothing);

    // Habiskan timer permintaan jaringan sebelum test selesai.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    FlutterError.onError = report;
  });
}
