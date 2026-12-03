import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/models/map_model.dart';

void main() {
  group('MapModel serialization & flags', () {
    test('MapListItem parses PascalCase fields and boolean getters', () {
      final item = MapListItem.fromJson({
        'Nomor': 'MAP-2611-001',
        'Tanggal': '2026-11-26',
        'Dateline': '2026-12-03',
        'Berita_Acara': 'SUDAH',
        'Surat_Jalan': 'SJ-001',
        'CMO': 'Y',
        'CloseStatus': 'Y',
        'Nama': 'Kaos Polo Event',
        'Divisi': '4 - Garmen',
        'DivisiKode': 4,
        'Nominal': 2500000,
      });

      expect(item.nomor, 'MAP-2611-001');
      expect(item.isBastDone, isTrue);
      expect(item.hasSuratJalan, isTrue);
      expect(item.isCmoApproved, isTrue);
      expect(item.isClosed, isTrue);
      expect(item.divisiKode, 4);
      expect(item.nominal, 2500000.0);
    });

    test('MapDetailData parses nested Sizes and Komponen', () {
      final detail = MapDetailData.fromJson({
        'mspk_nomor': 'MAP-2611-002',
        'StatusEdit': 'ACC',
        'UrutPin': 2,
        'isTutupBuku': 1,
        'nopo_acc': 'ACC',
        'Sizes': [
          {'no': '1', 'size': 'L', 'qty': 50, 'lb': 52.5, 'pb': 72.0},
        ],
        'Komponen': [
          {'kode': 'K01', 'nama': 'Kerah', 'pakai': true, 'ket': 'Rib Hitam'},
        ],
      });

      expect(detail.statusEdit, 'ACC');
      expect(detail.urutPin, 2);
      expect(detail.isTutupBuku, isTrue);
      expect(detail.nopoAcc, 'ACC');
      expect(detail.nomor, 'MAP-2611-002');
      expect(detail.totalSizeQty, 50);
      expect(detail.sizes.length, 1);
      expect(detail.sizes.first.size, 'L');
      expect(detail.sizes.first.qty, 50);
      expect(detail.sizes.first.toJson()['lb'], 52.5);
      expect(detail.komponen.length, 1);
      expect(detail.komponen.first.pakai, isTrue);
      expect(detail.komponen.first.ket, 'Rib Hitam');
    });

    test('MapDetailData aligns with BE getById payload aliases & fallbacks', () {
      final detail = MapDetailData.fromJson({
        'mspk_nomor': 'MAP-01-01-000123',
        'mspk_nama': 'Seragam Kantor',
        'mspk_nama2': 'Batch 2',
        'mspk_statuskerja': 'Kilat',
        'mspk_kain': 'American Drill',
        'mspk_nomor_po': 'PO-999',
        'mspk_pen_nomor': 'PEN-001',
        'spk_nomor': 'SO-2611-005',
        'mspk_sublim': 'Y',
        'user_create': 'BUDI',
        'CreatedFormatted': '2026-11-26',
        'sizes': [
          {'mspks_no': '1', 'mspks_size': 'XL', 'mspks_qty': 20, 'mspks_a': 56, 'mspks_b': 74},
        ],
        'komponen': [
          {'mkk_kode': 'K02', 'mkk_nama': 'Saku', 'mkk_pakai': 'Y', 'mkk_ket': 'Saku Bobok'},
        ],
      });

      expect(detail.nomor, 'MAP-01-01-000123');
      expect(detail.nama2, 'Batch 2');
      expect(detail.statusKerja, 'Kilat');
      expect(detail.bahan, 'American Drill');
      expect(detail.nomorPo, 'PO-999');
      expect(detail.penNomor, 'PEN-001');
      expect(detail.spkNomor, 'SO-2611-005');
      expect(detail.sublim, isTrue);
      expect(detail.userCreate, 'BUDI');
      expect(detail.dateCreate, '2026-11-26');
      expect(detail.sizes.first.size, 'XL');
      expect(detail.sizes.first.qty, 20);
      expect(detail.komponen.first.pakai, isTrue);
      expect(detail.komponen.first.ket, 'Saku Bobok');
    });

    test('MapDetailData falls back when Tanggal/DateLine empty and keys use Pascal/mixed DB case', () {
      final detail = MapDetailData.fromJson({
        'MSPK_Nomor': 'MAP-SM-KO-000826',
        'Mspk_nama': 'KAOSAN JERSEY PENDEK',
        'Tanggal': '',
        'DateLine': '',
        'Mspk_Tanggal': '2026-11-26',
        'Mspk_dateline': '2026-12-04',
        'Mspk_kain': 'DRYFIT',
        'Mspk_jumlah': 10,
      });

      expect(detail.nomor, 'MAP-SM-KO-000826');
      expect(detail.nama, 'KAOSAN JERSEY PENDEK');
      expect(detail.tanggal, '2026-11-26');
      expect(detail.dateline, '2026-12-04');
      expect(detail.bahan, 'DRYFIT');
      expect(detail.jumlah, 10);
    });

    test('MapSizeItem.deduplicate keeps one row per size and preserves non-zero qty', () {
      final list = MapSizeItem.deduplicate([
        MapSizeItem(no: '02', size: 'S', qty: 0),
        MapSizeItem(no: '02', size: 'S', qty: 12, lb: 48, pb: 68),
        MapSizeItem(no: '03', size: 'M', qty: 5),
        MapSizeItem(no: '03', size: 'M', qty: 0),
      ]);

      expect(list.length, 2);
      expect(list[0].size, 'S');
      expect(list[0].qty, 12);
      expect(list[1].size, 'M');
      expect(list[1].qty, 5);
    });
  });
}
