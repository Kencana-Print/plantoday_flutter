import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/widgets/ui/detail_widgets.dart';
import 'package:plantoday_flutter/widgets/web_safe_network_image.dart';

void main() {
  test('hanya 404 yang dianggap foto tidak ada', () {
    NetworkImageLoadException e(int code) =>
        NetworkImageLoadException(statusCode: code, uri: Uri.parse('http://x'));

    expect(WebSafeNetworkImage.isMissing(e(404)), isTrue);
    expect(WebSafeNetworkImage.isMissing(e(500)), isFalse);
    expect(WebSafeNetworkImage.isMissing(Exception('offline')), isFalse);
  });

  testWidgets('memuat, lalu gagal dengan Coba Lagi tanpa lapisan ketuk', (
    tester,
  ) async {
    // HttpClient bawaan test selalu menjawab 400.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WebSafeNetworkImage(
            imageUrl: 'http://example.com/a.jpg',
            height: 120,
            overlay: Text('Lihat Foto'),
          ),
        ),
      ),
    );
    expect(find.text('Memuat foto...'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat foto'), findsOneWidget);
    expect(find.text('Lihat Foto'), findsNothing);

    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat foto'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('perbesar foto yang belum diunggah memakai bytes', (
    tester,
  ) async {
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showDetailImageZoom(context, '', 'Foto', bytes: png),
            child: const Text('buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byType(WebSafeNetworkImage), findsNothing);
  });

  testWidgets('URL kosong memakai missingBuilder', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: WebSafeNetworkImage(
          imageUrl: '',
          missingBuilder: (_) => const Text('Belum ada gambar'),
        ),
      ),
    );

    expect(find.text('Belum ada gambar'), findsOneWidget);
  });
}
