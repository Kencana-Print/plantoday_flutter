import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/core/utils/document_edit_access.dart';
import 'package:plantoday_flutter/models/map_model.dart';
import 'package:plantoday_flutter/models/sales_order_model.dart';
import 'package:plantoday_flutter/models/user_model.dart';

UserModel _user({String jabatan = 'SALES', String salesKode = 'SL1'}) =>
    UserModel.fromJson({
      'nama': 'Budi',
      'jabatan': jabatan,
      'sales_kode': salesKode,
    });

MapDetailData _map([Map<String, dynamic> extra = const {}]) =>
    MapDetailData.fromJson({'mspk_sal_kode': 'SL1', ...extra});

SalesOrderDetailData _so([Map<String, dynamic> extra = const {}]) =>
    SalesOrderDetailData.fromJson({
      'header': {'so_sal_kode': 'SL1', ...extra},
    });

void main() {
  test('hanya sales pemilik, pembuat, atau manager yang boleh edit', () {
    final lain = _user(salesKode: 'SL2');
    expect(mapEditBlockReason(_user(), _map()), isNull);
    expect(mapEditBlockReason(lain, _map()), isNotNull);
    expect(mapEditBlockReason(lain, _map({'user_create': 'BUDI'})), isNull);
    expect(
      mapEditBlockReason(_user(jabatan: 'MANAGER', salesKode: ''), _map()),
      isNull,
    );
    expect(mapEditBlockReason(null, _map()), isNotNull);
    expect(soEditBlockReason(lain, _so()), isNotNull);
  });

  test('MAP close terkunci sampai ACC, tutup buku tetap terkunci', () {
    final closed = {'mspk_close': 'Y'};
    expect(mapEditBlockReason(_user(), _map(closed)), isNotNull);
    expect(mapEditBlockReason(_user(), _map({'isTutupBuku': true})), isNotNull);
    expect(
      mapEditBlockReason(_user(), _map({...closed, 'StatusEdit': 'ACC'})),
      isNull,
    );
    expect(
      mapEditBlockReason(_user(), _map({'StatusEdit': 'WAIT'})),
      isNotNull,
    );
  });

  test('SO dengan SPK PPIC butuh PPIC close dan persetujuan ubah data', () {
    final ppic = {'HasSpkPpic': 1, 'StatusEdit': 'ACC'};
    expect(soEditBlockReason(_user(), _so()), isNull);
    expect(soEditBlockReason(_user(), _so(ppic)), isNotNull);
    final closed = {...ppic, 'SpkPpicClose': 1};
    expect(soEditBlockReason(_user(), _so(closed)), isNotNull);
    expect(
      soEditBlockReason(_user(), _so({...closed, 'HasApprovedUbah': true})),
      isNull,
    );
  });

  test('SO Kaosan ber-CMO dan data legacy tidak bisa diedit', () {
    final kaosan = {'so_divisi': '3', 'so_cmo': 'CMO1'};
    expect(soEditBlockReason(_user(), _so(kaosan)), isNotNull);
    expect(soEditBlockReason(_user(), _so({'so_divisi': '3'})), isNull);
    expect(soEditBlockReason(_user(), _so({'isLegacy': true})), isNotNull);
  });
}
