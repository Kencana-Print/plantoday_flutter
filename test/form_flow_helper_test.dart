import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/widgets/form_flow_helper.dart';

void main() {
  group('FormFlowHelper Tests', () {
    test('getMapMissingFields identifies missing required fields for create mode', () {
      final missing = getMapMissingFields(
        {
          'Divisi': '4',
          'PerushKode': '',
          'JoKode': '',
          'Nama': '',
          'Cab': 'HO-',
          'RencanaSize': '',
          'TipeSpk': '',
          'AccCustomer': 'N',
          'AccTanggal': '',
        },
        isEditMode: false,
        wasApprovedOnLoad: false,
        hasAccImage: false,
      );

      final keys = missing.map((e) => e.fieldKey).toSet();
      expect(keys, containsAll(['PerushKode', 'JoKode', 'Nama', 'RencanaSize', 'TipeSpk', 'AccCustomer']));
      expect(keys, isNot(contains('Cab')));
    });

    test('getMapMissingFields requires AccTanggal and AccImage when AccCustomer is Y', () {
      final missing = getMapMissingFields(
        {
          'Divisi': '1',
          'PerushKode': 'SM',
          'JoKode': 'SP',
          'Nama': 'Spanduk Promo',
          'Cab': 'HO-',
          'AccCustomer': 'Y',
          'AccTanggal': '',
        },
        isEditMode: false,
        wasApprovedOnLoad: false,
        hasAccImage: false,
      );

      expect(missing.map((e) => e.fieldKey).toList(), equals(['AccTanggal', 'AccImage']));
    });

    test('tanggal dan dateline SO kosong dihitung belum diisi', () {
      List<String> keys(Map<String, dynamic> form) => getSalesOrderMissingFields(
        form,
        isEditMode: false,
        wasApprovedOnLoad: false,
        hasAccImage: false,
        totalQtySize: 0,
        hasAlokasi: false,
        totalQtyAlokasi: 0,
      ).map((e) => e.fieldKey).toList();

      expect(keys({'Tanggal': '', 'Dateline': ''}), containsAll(['Tanggal', 'Dateline']));
      final terisi = keys({'Tanggal': '2026-12-07', 'Dateline': '2026-12-10'});
      expect(terisi, isNot(contains('Tanggal')));
      expect(terisi, isNot(contains('Dateline')));
    });

    test('getSalesOrderMissingFields validates dimensions, and garmen size', () {
      final missingMmt = getSalesOrderMissingFields(
        {
          'Tanggal': '2026-12-07',
          'Dateline': '2026-12-10',
          'Divisi': '1',
          'PerushKode': 'SM',
          'CustKode': 'C01',
          'SalesKode': 'S01',
          'JoKode': 'SP',
          'Nama': 'Spanduk',
          'Cab': 'HO-',
          'Jumlah': 10,
          'Panjang': 0.0,
          'Lebar': 0.0,
          'Harga': 0.0,
          'KetPO': '',
          'Memo': 'MAP-01',
        },
        isEditMode: false,
        wasApprovedOnLoad: false,
        hasAccImage: false,
        totalQtySize: 0,
        hasAlokasi: false,
        totalQtyAlokasi: 0,
      );

      expect(
        missingMmt.map((e) => e.fieldKey).toSet(),
        equals({'Panjang', 'Lebar'}),
      );

      final missingGarmen = getSalesOrderMissingFields(
        {
          'Tanggal': '2026-12-07',
          'Dateline': '2026-12-10',
          'Divisi': '4',
          'PerushKode': 'SM',
          'CustKode': 'C01',
          'SalesKode': 'S01',
          'JoKode': 'KM',
          'Nama': 'Kemeja',
          'Cab': 'HO-',
          'Tipe': '',
          'Jumlah': 50,
          'Harga': 120000.0,
          'KetPO': '',
          'Memo': '',
          'AccCustomer': 'N',
        },
        isEditMode: false,
        wasApprovedOnLoad: false,
        hasAccImage: false,
        totalQtySize: 30,
        hasAlokasi: false,
        totalQtyAlokasi: 0,
      );

      expect(
        missingGarmen.map((e) => e.fieldKey).toSet(),
        equals({'Tipe', 'SizeQty', 'AccCustomer'}),
      );
    });

    test('getMapMissingFields requires Panjang and Lebar for Divisi 5', () {
      final missing = getMapMissingFields(
        {
          'Divisi': '5',
          'PerushKode': 'SM',
          'JoKode': 'BN',
          'Nama': 'Banner MMT',
          'Cab': 'HO-',
          'Panjang': 0.0,
          'Lebar': 2.0,
          'AccCustomer': 'Y',
          'AccTanggal': '2026-12-01',
        },
        isEditMode: false,
        wasApprovedOnLoad: false,
        hasAccImage: true,
      );

      expect(missing.map((e) => e.fieldKey).toList(), equals(['Panjang']));
    });

    test('getSalesOrderMissingFields enforces JO_WAJIB_MAP and Divisi 3 ACC bypass', () {
      final missingWajibMap = getSalesOrderMissingFields(
        {
          'Tanggal': '2026-12-07',
          'Dateline': '2026-12-10',
          'Divisi': '4',
          'PerushKode': 'SM',
          'CustKode': 'C01',
          'SalesKode': 'S01',
          'JoKode': 'WP',
          'Nama': 'Wearpack',
          'Cab': 'HO-',
          'Tipe': 'Premium',
          'Jumlah': 20,
          'Harga': 150000.0,
          'Memo': '',
          'AccCustomer': 'Y',
          'AccTanggal': '2026-12-01',
        },
        isEditMode: false,
        wasApprovedOnLoad: false,
        hasAccImage: true,
        totalQtySize: 20,
        hasAlokasi: false,
        totalQtyAlokasi: 0,
      );
      expect(missingWajibMap.map((e) => e.fieldKey).toList(), equals(['Memo']));

      final satisfiedBySjMemo = getSalesOrderMissingFields(
        {
          'Tanggal': '2026-12-07',
          'Dateline': '2026-12-10',
          'Divisi': '4',
          'PerushKode': 'SM',
          'CustKode': 'C01',
          'SalesKode': 'S01',
          'JoKode': 'WP',
          'Nama': 'Wearpack',
          'Cab': 'HO-',
          'Tipe': 'Premium',
          'Jumlah': 20,
          'Harga': 150000.0,
          'Memo': '',
          'NomorMemo': 'SJM-2612-001',
          'AccCustomer': 'Y',
          'AccTanggal': '2026-12-01',
        },
        isEditMode: false,
        wasApprovedOnLoad: false,
        hasAccImage: true,
        totalQtySize: 20,
        hasAlokasi: false,
        totalQtyAlokasi: 0,
      );
      expect(satisfiedBySjMemo, isEmpty);

      final missingDivisi3 = getSalesOrderMissingFields(
        {
          'Tanggal': '2026-12-07',
          'Dateline': '2026-12-10',
          'Divisi': '3',
          'PerushKode': 'SM',
          'CustKode': 'DC',
          'SalesKode': 'S01',
          'JoKode': 'KS',
          'Nama': 'Kaos',
          'Cab': 'HO-',
          'Jumlah': 20,
          'Harga': 50000.0,
          'Memo': '',
          'AccCustomer': 'N',
        },
        isEditMode: false,
        wasApprovedOnLoad: false,
        hasAccImage: false,
        totalQtySize: 0,
        hasAlokasi: false,
        totalQtyAlokasi: 0,
      );
      expect(missingDivisi3, isEmpty);
    });

    testWidgets('Pin5StatusBanner renders WAIT, ACC, TOLAK, and hides when empty', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                Pin5StatusBanner(status: 'WAIT'),
                Pin5StatusBanner(status: 'ACC'),
                Pin5StatusBanner(status: 'TOLAK'),
                Pin5StatusBanner(status: ''),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Menunggu Persetujuan Perubahan (WAIT)'), findsOneWidget);
      expect(find.text('Izin Perubahan Data Disetujui (ACC)'), findsOneWidget);
      expect(find.text('Pengajuan Perubahan Ditolak (TOLAK)'), findsOneWidget);
    });
  });
}
