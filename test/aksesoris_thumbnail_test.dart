import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/widgets/aksesoris_thumbnail.dart';

// Nama persis di master tmintaharga_tambahan.
const _master = [
  'KRAH BIASA DAN KANCING',
  'KRAH SANGHAI DAN KANCING',
  'KRAH Y DAN KANCING',
  'LENGAN PANJANG 3/4',
  'LENGAN PANJANG ATAU 7/8',
  'MANSET',
  'PONCO',
  'RAGLAN PER PCS',
  'RIB LENGAN',
  'SAKU DEPAN',
  'SAKU SAMPING',
  'VARIASI JAHIT BODI BEDA WARNA',
  'VARIASI JAHIT LIST LENGAN BAWAH',
];

void main() {
  test('setiap item master punya file gambar', () {
    for (final ket in _master) {
      expect(File(aksesorisAssetPath(ket)).existsSync(), isTrue, reason: ket);
    }
  });

  testWidgets('ketuk gambar membuka perbesaran tanpa memilih baris', (
    tester,
  ) async {
    var dipilih = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: ListTile(
            leading: const AksesorisThumbnail(ket: 'MANSET'),
            title: const Text('baris'),
            onTap: () => dipilih = true,
          ),
        ),
      ),
    );
    // Gambar aset baru selesai dimuat di luar waktu palsu test.
    await tester.runAsync(
      () => precacheImage(
        AssetImage(aksesorisAssetPath('MANSET')),
        tester.element(find.byType(AksesorisThumbnail)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AksesorisThumbnail));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(dipilih, isFalse);
  });
}
