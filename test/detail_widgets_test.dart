import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/models/map_model.dart';
import 'package:plantoday_flutter/models/sales_order_model.dart';
import 'package:plantoday_flutter/models/user_model.dart';
import 'package:plantoday_flutter/providers/auth_provider.dart';
import 'package:plantoday_flutter/repositories/map_repository.dart';
import 'package:plantoday_flutter/repositories/sales_order_repository.dart';
import 'package:plantoday_flutter/screens/map/map_detail_screen.dart';
import 'package:plantoday_flutter/screens/sales_order/sales_order_detail_screen.dart';

class _FakeMapRepository implements MapRepository {
  @override
  Future<MapDetailData?> getDetail(String nomor) async =>
      MapDetailData.fromJson({
        'mspk_nomor': nomor,
        'mspk_nama': 'Kaos event dengan nama pekerjaan yang cukup panjang',
        'cus_nama': 'PT Customer Dengan Nama Sangat Panjang Sekali',
        'mspk_cus_kode': 'C001',
        'mspk_dateline': '2020-01-05',
        'mspk_panjang': 3,
        'mspk_lebar': 1.5,
        'spk_nomor': 'SO/2026/0001',
        'mspk_mh_nomor': 'MH/2026/0001',
        'mspk_newdesign': 'Y',
        'mspk_designdone': 'Y',
        'mspk_revisi_no': 1,
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSoRepository implements SalesOrderRepository {
  @override
  Future<SalesOrderDetailData?> getDetail(String nomor) async =>
      SalesOrderDetailData.fromJson({
        'header': {
          'so_nomor': nomor,
          'so_nama': 'Spanduk promosi',
          'so_memo': 'MAP/2026/0001',
          'so_jumlah': 100,
          'so_jumlah_kirim': 40,
        },
        'alokasi': [
          {'toko': 'Toko A', 'alamat': 'Jl. Contoh', 'jumlah': 10},
        ],
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeManagerAuth extends AuthNotifier {
  @override
  AuthState build() => AuthState(
    user: UserModel.fromJson({'nama': 'Tester', 'jabatan': 'MANAGER'}),
  );
}

Future<void> _pump(WidgetTester tester, Widget screen, double width) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        mapRepositoryProvider.overrideWithValue(_FakeMapRepository()),
        salesOrderRepositoryProvider.overrideWithValue(_FakeSoRepository()),
        authProvider.overrideWith(_FakeManagerAuth.new),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(
    () => dotenv.testLoad(mergeWith: {'API_BASE_URL': 'http://localhost'}),
  );

  // Overflow dilaporkan sebagai exception, jadi otomatis menggagalkan test.
  for (final width in [360.0, 1280.0]) {
    testWidgets('detail MAP tampil utuh di lebar $width', (tester) async {
      await _pump(tester, const MapDetailScreen(nomor: 'MAP/1'), width);

      expect(find.text('Edit MAP'), findsOneWidget);
      expect(find.text('Close'), findsNothing);
      expect(find.textContaining('CMO'), findsNothing);
      expect(find.text('PIN 5'), findsNothing);
      expect(find.textContaining('Lewat'), findsOneWidget);

      await _scrollTo(tester, find.text('3 m x 1.5 m'));
      await _scrollTo(tester, find.text('Riwayat Revisi'));
    });

    testWidgets('detail SO tampil utuh di lebar $width', (tester) async {
      await _pump(tester, const SalesOrderDetailScreen(nomor: 'SO/1'), width);

      expect(find.text('Edit SO'), findsOneWidget);
      expect(find.text('Close'), findsNothing);
      expect(find.text('Open'), findsNothing);
      await _scrollTo(tester, find.text('MAP/2026/0001'));
      await _scrollTo(tester, find.text('60'));
      await _scrollTo(tester, find.text('Toko A'));
      await _scrollTo(tester, find.text('Desain Produk'));
    });
  }
}
