import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/models/penawaran_model.dart';

void main() {
  test('PenawaranDetailItem parses kalkulasi reference fields', () {
    final item = PenawaranDetailItem.fromJson({
      'id': '01',
      'minta': 'MH.2026.4686',
      'nama_barang': 'Spanduk',
      'qty': 10,
      'harga': 0,
      'harga_kalkulasi': 83500,
      'nomor_kalkulasi': 'KAL-26110215',
      'ket_kalkulasi': 'EXCPPN',
    });

    expect(item.minta, 'MH.2026.4686');
    expect(item.harga, 0.0);
    expect(item.hargaKalkulasi, 83500.0);
    expect(item.nomorKalkulasi, 'KAL-26110215');
    expect(item.ketKalkulasi, 'EXCPPN');
  });
}
