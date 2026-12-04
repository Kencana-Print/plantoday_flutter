import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/core/network/load_failure.dart';
import 'package:plantoday_flutter/models/invoice_jatuh_tempo_model.dart';
import 'package:plantoday_flutter/models/map_model.dart';
import 'package:plantoday_flutter/models/penawaran_model.dart';
import 'package:plantoday_flutter/models/permintaan_harga_model.dart';
import 'package:plantoday_flutter/models/potensi_kandidat_model.dart';
import 'package:plantoday_flutter/models/sales_order_model.dart';
import 'package:plantoday_flutter/models/tracking_model.dart';
import 'package:plantoday_flutter/models/user_model.dart';
import 'package:plantoday_flutter/providers/auth_provider.dart';
import 'package:plantoday_flutter/repositories/invoice_jatuh_tempo_repository.dart';
import 'package:plantoday_flutter/repositories/map_repository.dart';
import 'package:plantoday_flutter/repositories/penawaran_repository.dart';
import 'package:plantoday_flutter/repositories/permintaan_harga_repository.dart';
import 'package:plantoday_flutter/repositories/potensi_repository.dart';
import 'package:plantoday_flutter/repositories/sales_order_repository.dart';
import 'package:plantoday_flutter/repositories/tracking_repository.dart';
import 'package:plantoday_flutter/screens/inkaso/invoice_jatuh_tempo_screen.dart';
import 'package:plantoday_flutter/screens/map/map_list_screen.dart';
import 'package:plantoday_flutter/screens/penawaran/penawaran_list_screen.dart';
import 'package:plantoday_flutter/screens/penawaran/tracking_map_screen.dart';
import 'package:plantoday_flutter/screens/penawaran/tracking_penawaran_screen.dart';
import 'package:plantoday_flutter/screens/penawaran/tracking_spk_screen.dart';
import 'package:plantoday_flutter/screens/permintaan_harga/permintaan_harga_list_screen.dart';
import 'package:plantoday_flutter/screens/potensi/potensi_screen.dart';
import 'package:plantoday_flutter/screens/sales_order/sales_order_list_screen.dart';
import 'package:plantoday_flutter/widgets/ui/scroll_away_list.dart';

const _message = 'Tidak dapat terhubung ke server. Periksa koneksi Anda.';

/// Saklar koneksi dan isi data untuk semua repositori tiruan.
class _Server {
  bool down = false;
  List<String> potensi = ['1', '2'];

  Future<T> reply<T>(T value) => Future.delayed(
    const Duration(milliseconds: 100),
    () => down ? throw const LoadFailure(_message) : value,
  );
}

class _Fake
    implements
        TrackingRepository,
        PotensiRepository,
        InvoiceJatuhTempoRepository {
  final _Server server;
  _Fake(this.server);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      switch (invocation.memberName) {
        #getTrackingPenawaranList => server.reply([
          TrackingPenawaranListItem.fromJson({'no_penawaran': 'PEN-1'}),
        ]),
        #getTrackingPenawaranDetail => server.reply(<TrackingMapDetailItem>[
          TrackingMapDetailItem.fromJson({'no_map': 'MAP-DETAIL'}),
        ]),
        #getTrackingMapList => server.reply(<TrackingMapListItem>[]),
        #getTrackingSpkList => server.reply([
          TrackingSpkListItem.fromJson({'spk_nomor': 'SPK-1'}),
        ]),
        #getPotensiKandidatList => server.reply([
          for (final id in server.potensi)
            PotensiKandidatItem.fromJson({
              'tipe_sumber': id == '1' ? 'PENAWARAN' : 'MAP',
              'pen_nomor': 'PEN-$id',
              'item_id': id,
              'customer_nama': 'Pelanggan $id',
              'sales_nama': 'ANI',
            }),
        ]),
        #getInvoiceJatuhTempo => server.reply(const InvoiceJatuhTempoResult()),
        _ => super.noSuchMethod(invocation),
      };
}

class _FakeMap implements MapRepository {
  final _Server server;
  _FakeMap(this.server);
  @override
  dynamic noSuchMethod(Invocation invocation) => server.reply(<MapListItem>[]);
}

class _FakeSo implements SalesOrderRepository {
  final _Server server;
  _FakeSo(this.server);
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      server.reply(<SalesOrderListItem>[]);
}

class _FakePh implements PermintaanHargaRepository {
  final _Server server;
  _FakePh(this.server);
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      server.reply(<PermintaanHargaItem>[]);
}

class _FakePen implements PenawaranRepository {
  final _Server server;
  _FakePen(this.server);
  @override
  Future<List<Map<String, String>>> getMasterSales(String search) async => [
    {'nama': 'BUDI'},
  ];
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      server.reply(<PenawaranListItem>[]);
}

class _FakeAuth extends AuthNotifier {
  @override
  AuthState build() => AuthState(
    user: UserModel.fromJson({'nama': 'Tester', 'jabatan': 'MANAGER'}),
  );
}

Future<void> _pump(WidgetTester tester, _Server server, Widget screen) async {
  tester.view.physicalSize = const Size(500, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final fake = _Fake(server);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        trackingRepositoryProvider.overrideWithValue(fake),
        potensiRepositoryProvider.overrideWithValue(fake),
        invoiceJatuhTempoRepositoryProvider.overrideWithValue(fake),
        mapRepositoryProvider.overrideWithValue(_FakeMap(server)),
        salesOrderRepositoryProvider.overrideWithValue(_FakeSo(server)),
        permintaanHargaRepositoryProvider.overrideWithValue(_FakePh(server)),
        penawaranRepositoryProvider.overrideWithValue(_FakePen(server)),
        authProvider.overrideWith(_FakeAuth.new),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _refresh(WidgetTester tester) async {
  final pending = tester
      .widget<ScrollAwayList>(find.byType(ScrollAwayList))
      .onRefresh();
  await tester.pump(const Duration(milliseconds: 150));
  await pending;
  await tester.pumpAndSettle();
}

/// Biarkan toast hilang agar tidak ada timer tertinggal.
Future<void> _clearToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(
    () => dotenv.testLoad(mergeWith: {'API_BASE_URL': 'http://localhost'}),
  );

  test('pesan kegagalan mengikuti sumbernya', () {
    final request = RequestOptions();
    expect(
      LoadFailure.from(DioException(requestOptions: request)).message,
      _message,
    );
    expect(
      LoadFailure.from(
        DioException(
          requestOptions: request,
          response: Response(
            requestOptions: request,
            statusCode: 500,
            data: {'message': 'Basis data sibuk'},
          ),
        ),
      ).message,
      'Basis data sibuk',
    );
  });

  final screens = <String, Widget>{
    'Permintaan Harga': const PermintaanHargaListScreen(),
    'Penawaran': const PenawaranListScreen(),
    'MAP': const MapListScreen(),
    'SO': const SalesOrderListScreen(),
    'Tracking Penawaran': const TrackingPenawaranScreen(),
    'Tracking MAP': const TrackingMapScreen(),
    'Tracking SPK': const TrackingSpkScreen(),
    'Potensi': const PotensiScreen(),
    'Invoice': const InvoiceJatuhTempoScreen(),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key}: gagal muat bukan data kosong', (tester) async {
      final server = _Server()..down = true;
      await _pump(tester, server, entry.value);

      expect(find.text(_message), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      server.down = false;
      await tester.ensureVisible(find.text('Coba Lagi'));
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
      expect(find.text(_message), findsNothing);
      expect(find.text('Coba Lagi'), findsNothing);
    });
  }

  testWidgets('muat ulang yang gagal mempertahankan data', (tester) async {
    final server = _Server();
    await _pump(tester, server, const TrackingSpkScreen());

    server.down = true;
    await _refresh(tester);
    expect(find.text('SPK-1'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsNothing);
    expect(find.text(_message), findsOneWidget); // toast
    await _clearToast(tester);
  });

  testWidgets('detail penawaran yang gagal bisa dicoba lagi', (tester) async {
    final server = _Server();
    await _pump(tester, server, const TrackingPenawaranScreen());

    server.down = true;
    await tester.tap(find.text('PEN-1'));
    await tester.pumpAndSettle(const Duration(milliseconds: 150));
    expect(find.textContaining('Tutup detail'), findsNothing);
    await _clearToast(tester);

    server.down = false;
    await tester.tap(find.text('PEN-1'));
    await tester.pumpAndSettle(const Duration(milliseconds: 150));
    expect(find.textContaining('MAP-DETAIL'), findsOneWidget);
  });

  testWidgets('pilihan potensi tidak tersimpan diam-diam', (tester) async {
    final server = _Server();
    await _pump(tester, server, const PotensiScreen());

    await tester.tap(find.text('Pelanggan 1'));
    await tester.tap(find.text('Pelanggan 2'));
    await tester.pumpAndSettle();
    expect(find.text('Simpan Potensi (2)'), findsOneWidget);
    expect(find.textContaining('di luar tampilan'), findsNothing);

    // Tab menyembunyikan satu pilihan: jumlahnya ditampilkan.
    await tester.tap(find.textContaining('Penawaran ('));
    await tester.pumpAndSettle();
    expect(find.text('1 di luar tampilan saat ini'), findsOneWidget);

    // Item yang sudah tidak ada di server ikut keluar dari pilihan.
    server.potensi = ['1'];
    await _refresh(tester);
    expect(find.text('Simpan Potensi (1)'), findsOneWidget);
    expect(find.textContaining('di luar tampilan'), findsNothing);

    // Ganti sales mengosongkan pilihan.
    await tester.tap(find.text('Sales: Semua'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BUDI'));
    await tester.pumpAndSettle(const Duration(milliseconds: 150));
    expect(find.textContaining('Simpan Potensi'), findsNothing);
  });
}
