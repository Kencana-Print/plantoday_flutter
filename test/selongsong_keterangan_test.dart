import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/core/utils/selongsong_keterangan.dart';

void main() {
  group('buildSelongsongKeterangan', () {
    test('keterangan kosong + vertikal', () {
      expect(
        buildSelongsongKeterangan('', vert: true, horiz: false),
        'Plus Selongsong Vertikal',
      );
    });

    test('keterangan kosong + horizontal', () {
      expect(
        buildSelongsongKeterangan('', vert: false, horiz: true),
        'Plus Selongsong Horizontal',
      );
    });

    test('keterangan kosong + keduanya', () {
      expect(
        buildSelongsongKeterangan('', vert: true, horiz: true),
        'Plus Selongsong Vertikal & Horizontal',
      );
    });

    test('menambahkan setelah keterangan yang sudah ada', () {
      expect(
        buildSelongsongKeterangan('Tanpa Ongkir', vert: true, horiz: false),
        'Tanpa Ongkir, Plus Selongsong Vertikal',
      );
    });

    test('ganti Vertikal -> Horizontal tanpa menumpuk', () {
      expect(
        buildSelongsongKeterangan(
          'Tanpa Ongkir, Plus Selongsong Vertikal',
          vert: false,
          horiz: true,
        ),
        'Tanpa Ongkir, Plus Selongsong Horizontal',
      );
    });

    test('ganti Vertikal -> keduanya tanpa menumpuk', () {
      expect(
        buildSelongsongKeterangan(
          'Tanpa Ongkir, Plus Selongsong Vertikal',
          vert: true,
          horiz: true,
        ),
        'Tanpa Ongkir, Plus Selongsong Vertikal & Horizontal',
      );
    });

    test('uncheck semua menghapus penanda dan separator', () {
      expect(
        buildSelongsongKeterangan(
          'Tanpa Ongkir; Plus Selongsong Vertikal & Horizontal',
          vert: false,
          horiz: false,
        ),
        'Tanpa Ongkir',
      );
    });

    test('mempertahankan catatan lain setelah penanda', () {
      expect(
        buildSelongsongKeterangan(
          'Plus Selongsong Vertikal, Include kirim ke Bandung',
          vert: false,
          horiz: false,
        ),
        'Include kirim ke Bandung',
      );
    });
  });
}
