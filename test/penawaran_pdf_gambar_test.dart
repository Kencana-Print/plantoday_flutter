import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/models/penawaran_model.dart';
import 'package:plantoday_flutter/services/penawaran_pdf_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );
  final header = PenawaranHeader.fromJson({
    'nomor': '00001/KP/2026',
    'tanggal': '2026-12-24',
    'cetak_total': 1,
  });
  // Cukup banyak baris supaya tabel pindah halaman.
  final details = [
    for (var i = 0; i < 25; i++)
      PenawaranDetailItem.fromJson({
        'id': '$i',
        'nama_barang': 'Kaos $i',
        'qty': 1,
        'harga': 1000,
        'total': 1000,
        'gambar_url': i == 0 ? '' : '/api/gambar?f=$i',
      }),
  ];

  for (final mode in PenawaranPdfImage.values) {
    test('PDF jadi untuk mode ${mode.name} walau ada gambar gagal', () async {
      final asked = <String>[];
      final bytes = await PenawaranPdfService.buildPdf(
        header: header,
        details: details,
        imageMode: mode,
        imageLoader: (url) async {
          asked.add(url);
          if (url.endsWith('=1')) throw Exception('404');
          return url.endsWith('=2') ? utf8.encode('bukan gambar') : png;
        },
      );
      expect(utf8.decode(bytes.sublist(0, 4)), '%PDF');
      expect(asked.length, mode == PenawaranPdfImage.none ? 0 : 24);
    });
  }
}
