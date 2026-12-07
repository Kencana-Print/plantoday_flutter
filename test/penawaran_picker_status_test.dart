import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/core/utils/penawaran_picker_status.dart';

Map<String, dynamic> _row({
  int open = 0,
  int close = 0,
  int batal = 0,
  int total = 0,
  int approved = 1,
  int usedByMap = 0,
  String mapNomor = '',
  bool includeAggregates = true,
}) {
  final data = <String, dynamic>{
    'pen_nomor': 'PEN-01',
    'is_approved': approved,
    'used_by_map': usedByMap,
    'map_nomor': mapNomor,
  };
  if (includeAggregates) {
    data['open_count'] = open;
    data['close_count'] = close;
    data['batal_count'] = batal;
    data['total_count'] = total == 0 ? open + close + batal : total;
  }
  return data;
}

void main() {
  group('resolvePenawaranPickerStatus', () {
    test('belum approval hanya diberi tanda', () {
      final status = resolvePenawaranPickerStatus(_row(approved: 0, open: 2, total: 2));
      expect(status.badge, 'Belum Approval');
      expect(status.tone, PenawaranPickerTone.warning);
    });

    test('item masih OPEN bisa dipilih tanpa badge', () {
      final status = resolvePenawaranPickerStatus(_row(open: 2, total: 2));
      expect(status.badge, isNull);
      expect(status.tone, PenawaranPickerTone.neutral);
    });

    test('sebagian item sudah dipakai MAP tetap bisa dipilih', () {
      final status = resolvePenawaranPickerStatus(
        _row(open: 1, close: 1, total: 2, usedByMap: 1, mapNomor: 'MAP-09'),
      );
      expect(status.badge, 'Sebagian Dipakai MAP');
      expect(status.tone, PenawaranPickerTone.info);
      expect(status.hint, contains('MAP-09'));
    });

    test('semua item CLOSE karena dipakai MAP diberi label MAP, bukan BATAL', () {
      final status = resolvePenawaranPickerStatus(
        _row(close: 2, total: 2, usedByMap: 1, mapNomor: 'MAP-10'),
      );
      expect(status.badge, 'Sudah Dipakai MAP');
      expect(status.tone, PenawaranPickerTone.info);
      expect(status.hint, contains('MAP-10'));
      expect(status.hint.toLowerCase(), isNot(contains('batal')));
    });

    test('semua item BATAL diberi label Dibatalkan', () {
      final status = resolvePenawaranPickerStatus(_row(batal: 2, total: 2));
      expect(status.badge, 'Dibatalkan');
      expect(status.tone, PenawaranPickerTone.danger);
    });

    test('semua item CLOSE tanpa jejak MAP diberi label netral', () {
      final status = resolvePenawaranPickerStatus(_row(close: 2, total: 2));
      expect(status.badge, 'Semua Item CLOSE');
      expect(status.tone, PenawaranPickerTone.neutral);
    });

    test('campuran CLOSE dan BATAL tanpa item open', () {
      final status = resolvePenawaranPickerStatus(
        _row(close: 1, batal: 1, total: 2),
      );
      expect(status.badge, 'Tidak Ada Item Aktif');
      expect(status.tone, PenawaranPickerTone.neutral);
    });

    test('penawaran tanpa item diberi tanda', () {
      final status = resolvePenawaranPickerStatus(_row(total: 0));
      expect(status.badge, 'Tidak Ada Item');
      expect(status.tone, PenawaranPickerTone.danger);
    });

    test('kompatibel dengan payload lama tanpa agregat', () {
      final status = resolvePenawaranPickerStatus({
        'pen_nomor': 'PEN-02',
        'is_approved': 1,
        'has_open_item': 1,
      });
      expect(status.badge, isNull);
      expect(status.tone, PenawaranPickerTone.neutral);
    });

    test('belum approval tidak menutupi peringatan pemakaian MAP', () {
      final status = resolvePenawaranPickerStatus(
        _row(approved: 0, close: 2, total: 2, usedByMap: 1, mapNomor: 'MAP-11'),
      );
      expect(status.badge, 'Sudah Dipakai MAP');
    });
  });
}
