import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/models/sales_order_model.dart';
import 'package:plantoday_flutter/screens/sales_order/widgets/sales_order_tab_alokasi.dart';

void main() {
  group('SalesOrderModel serialization & business logic', () {
    test('SalesOrderListItem parses PascalCase fields and computed properties', () {
      final item = SalesOrderListItem.fromJson({
        'Nomor': 'SO-2611-0001',
        'Tanggal': '2026-11-26',
        'Dateline': '2026-12-05',
        'Kepentingan': 'Top Urgent',
        'Divisi': '4 - GARMEN',
        'DivisiKode': 4,
        'Customer': 'PT MAJU JAYA',
        'Nama': 'Kemeja Drill Karyawan',
        'Ukuran': 'M: 20, L: 30',
        'Cab': 'HO-',
        'Harga': 150000,
        'Pesan': 50,
        'Kirim': 20,
        'Kurang': 30,
        'Status': 'Open',
        'CloseStatus': 0,
        'CMO': 'ACC',
        'HasSpkPpic': 1,
        'SpkPpic': 'PPIC-2611-001',
        'Ngedit': 'ACC',
      });

      expect(item.nomor, 'SO-2611-0001');
      expect(item.kepentingan, 'Top Urgent');
      expect(item.divisiKode, 4);
      expect(item.customer, 'PT MAJU JAYA');
      expect(item.pesan, 50);
      expect(item.kirim, 20);
      expect(item.kurang, 30);
      expect(item.isClosed, isFalse);
      expect(item.isCmoApproved, isTrue);
      expect(item.hasSpkPpic, isTrue);
      expect(item.spkPpic, 'PPIC-2611-001');
      expect(item.ngedit, 'ACC');
    });

    test('SalesOrderSizeItem deduplicate ensures unique sizes and retains non-zero qty', () {
      final sizes = [
        SalesOrderSizeItem(size: 'S', qty: 0, ld: 48, pb: 68),
        SalesOrderSizeItem(size: 's', qty: 15, ld: 48, pb: 68),
        SalesOrderSizeItem(size: 'M', qty: 25, ld: 50, pb: 70),
        SalesOrderSizeItem(size: 'm', qty: 0, ld: 50, pb: 70),
      ];

      final deduped = SalesOrderSizeItem.deduplicate(sizes);
      expect(deduped.length, 2);
      expect(deduped.first.size.toUpperCase(), 'S');
      expect(deduped.first.qty, 15);
      expect(deduped.last.size.toUpperCase(), 'M');
      expect(deduped.last.qty, 25);
    });

    test('SalesOrderDetailData parses backend getDetail response with spk_* and so_* aliases', () {
      final detail = SalesOrderDetailData.fromJson({
        'header': {
          'so_nomor': 'SO-2611-0099',
          'so_tanggal': '2026-11-20',
          'so_dateline': '2026-11-30',
          'so_nama': 'Seragam Lapangan',
          'so_nama2': 'Sub-brand Outdoor',
          'so_cus_kode': 'CUS001',
          'cus_nama': 'PT Sumber Rejeki',
          'so_perush_kode': 'PRS01',
          'perush_nama': 'PT Maju Pratama',
          'so_sal_kode': 'SLS02',
          'sal_nama': 'Andi Sales',
          'so_jo_kode': 'KM',
          'jo_nama': 'Kemeja',
          'so_divisi': '4',
          'so_harga': 175000,
          'so_jumlah': 100,
          'so_jumlah_kirim': 40,
          'so_close': 0,
          'so_acc_customer': 'Y',
          'so_acc_tanggal': '2026-11-21',
          'so_memo': 'MAP-2611-005',
          'SpkPpic': 'PPIC-999',
          'HasSpkPpic': 1,
        },
        'dtlSize': [
          {'size': 'L', 'qty': 60, 'ld': 54.0, 'pb': 74.0},
          {'size': 'XL', 'qty': 40, 'ld': 56.0, 'pb': 76.0},
        ],
        'komponen': [
          {'kode': 'KOMP01', 'nama': 'Bordir Dada', 'pakai': true, 'ket': 'Logo Perusahaan'},
        ],
        'alokasi': [
          {'urut': 1, 'toko': 'Gudang A', 'kota': 'Semarang', 'jumlah': 60, 'person': 'Budi'},
          {'urut': 2, 'toko': 'Gudang B', 'kota': 'Solo', 'jumlah': 40, 'person': 'Siti'},
        ],
      });

      expect(detail.nomor, 'SO-2611-0099');
      expect(detail.nama, 'Seragam Lapangan');
      expect(detail.nama2, 'Sub-brand Outdoor');
      expect(detail.cusNama, 'PT Sumber Rejeki');
      expect(detail.perushNama, 'PT Maju Pratama');
      expect(detail.salNama, 'Andi Sales');
      expect(detail.harga, 175000.0);
      expect(detail.jumlah, 100);
      expect(detail.jumlahKirim, 40);
      expect(detail.isClosed, isFalse);
      expect(detail.isAccCustomer, isTrue);
      expect(detail.mapNomor, 'MAP-2611-005');
      expect(detail.hasSpkPpic, isTrue);

      expect(detail.totalSizeQty, 100);
      expect(detail.sizes.length, 2);
      expect(detail.komponen.length, 1);
      expect(detail.komponen.first.pakai, isTrue);
      expect(detail.alokasi.length, 2);
      expect(detail.alokasi.fold(0, (sum, a) => sum + a.jumlah), 100);
    });

    test('SalesOrderDetailData generates image URLs correctly', () {
      final detail = SalesOrderDetailData.fromJson({
        'header': {
          'spk_nomor': 'SO-2611-0005',
          'spk_cab': 'SM',
        },
      });

      expect(detail.mainImageUrl('http://localhost:3000'), 'http://localhost:3000/images/SM/SO-2611-0005.jpg');
      expect(detail.accImageUrl('http://localhost:3000'), 'http://localhost:3000/images/SM/SO-2611-0005-acc.jpg');
    });

    test('SalesOrderDetailData parses PIN 5 and invoice lock flags', () {
      final detail = SalesOrderDetailData.fromJson({
        'header': {
          'spk_nomor': 'SO-2611-0010',
          'StatusEdit': 'WAIT',
          'UrutPin': 3,
          'IsInvoiced': 1,
          'HasApprovedInvoice': false,
          'HasApprovedUbah': true,
          'isTutupBuku': true,
        },
      });

      expect(detail.statusEdit, 'WAIT');
      expect(detail.urutPin, 3);
      expect(detail.isInvoiced, isTrue);
      expect(detail.hasApprovedInvoice, isFalse);
      expect(detail.hasApprovedUbah, isTrue);
      expect(detail.isTutupBuku, isTrue);
    });

    test('SalesOrderDetailData parses string decimals in header, dtlSize, and alokasi', () {
      final detail = SalesOrderDetailData.fromJson({
        'header': {
          'spk_nomor': 'SO-SM-KO-000797',
          'spk_panjang': '0.00',
          'spk_lebar': '0.00',
          'spk_harga': '0.00',
          'spk_divisi': 4,
          'spk_jumlah': 10,
        },
        'dtlSize': [
          {
            'size': 'M',
            'qty': 10,
            'ld': '50.00',
            'pb': '68.00',
            'pl_pendek': '0.00',
            'l_manset': '9.00',
          },
        ],
        'alokasi': [
          {'urut': '1', 'kota': 'KAOSAN', 'jumlah': '6'},
          {'urut': 2, 'kota': 'MARKETING', 'jumlah': 4},
        ],
        'komponen': [
          {'kode': 'A', 'nama': 'LEBAR BADAN', 'pakai': false, 'ket': ''},
        ],
        'ketKomponen': '',
      });

      expect(detail.nomor, 'SO-SM-KO-000797');
      expect(detail.sizes.first.ld, 50.0);
      expect(detail.sizes.first.pb, 68.0);
      expect(detail.sizes.first.lManset, 9.0);
      expect(detail.alokasi.first.urut, 1);
      expect(detail.alokasi.first.jumlah, 6);
    });

    test('SalesOrderDetailData parses Manksi Info Tambahan, InvDC, and MAP ACC fields', () {
      final detail = SalesOrderDetailData.fromJson({
        'header': {
          'spk_nomor': 'SO-2612-0001',
          'spk_desain': 'Rina',
          'spk_newdesign': 'Y',
          'spk_tglaccproof': '2026-12-01',
          'spk_alokasi': 'Y',
          'spk_mpotong': 'Y',
          'spk_mcetak': 'N',
          'spk_mbordir': 'Y',
          'spk_mjahit': 'N',
          'spk_mfinishing': 'Y',
          'spk_invdc': 'INV-DC-001',
          'jmlinvdc': 45,
          'map_acc_customer': 'Y',
          'map_acc_tanggal': '2026-11-29',
          'PdNomor': 'PD-2612-01',
          'PdPath': '\\\\nas\\desain\\so.cdr',
          'LhkList': ['LHK-01', 'LHK-02'],
        },
      });

      expect(detail.desain, 'Rina');
      expect(detail.newDesign, isTrue);
      expect(detail.tglAccProof, '2026-12-01');
      expect(detail.alokasiFlag, 'Y');
      expect(detail.mPotong, isTrue);
      expect(detail.mCetak, isFalse);
      expect(detail.mBordir, isTrue);
      expect(detail.mJahit, isFalse);
      expect(detail.mFinishing, isTrue);
      expect(detail.invDc, 'INV-DC-001');
      expect(detail.jmlInvDc, 45);
      expect(detail.mapAccCustomer, 'Y');
      expect(detail.mapAccTanggal, '2026-11-29');
      expect(detail.pdNomor, 'PD-2612-01');
      expect(detail.pdPath, '\\\\nas\\desain\\so.cdr');
      expect(detail.lhkList, ['LHK-01', 'LHK-02']);
    });

    test('SalesOrderTabAlokasi.parseAlokasiTabularText parses Excel TSV paste with header', () {
      const raw = 'Alamat\tNama Toko\tKota\tKontak\tHP\tQty\n'
          'Jl. Slamet Riyadi 1\tToko Solo\tSolo\tBudi\t08123456\t25\n'
          'Jl. Pemuda 2\tToko Semarang\tSemarang\tSiti\t08987654\t75';

      final items = SalesOrderTabAlokasi.parseAlokasiTabularText(raw);
      expect(items.length, 2);
      expect(items[0].alamat, 'Jl. Slamet Riyadi 1');
      expect(items[0].toko, 'Toko Solo');
      expect(items[0].kota, 'Solo');
      expect(items[0].person, 'Budi');
      expect(items[0].hp, '08123456');
      expect(items[0].jumlah, 25);
      expect(items[1].jumlah, 75);
    });
  });
}
