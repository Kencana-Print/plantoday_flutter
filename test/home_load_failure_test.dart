import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plantoday_flutter/core/network/load_failure.dart';
import 'package:plantoday_flutter/models/customer_model.dart';
import 'package:plantoday_flutter/models/invoice_jatuh_tempo_model.dart';
import 'package:plantoday_flutter/models/map_model.dart';
import 'package:plantoday_flutter/models/sales_order_model.dart';
import 'package:plantoday_flutter/repositories/map_repository.dart';
import 'package:plantoday_flutter/repositories/sales_order_repository.dart';
import 'package:plantoday_flutter/models/user_model.dart';
import 'package:plantoday_flutter/providers/auth_provider.dart';
import 'package:plantoday_flutter/repositories/achievement_repository.dart';
import 'package:plantoday_flutter/repositories/customer_repository.dart';
import 'package:plantoday_flutter/repositories/invoice_jatuh_tempo_repository.dart';
import 'package:plantoday_flutter/repositories/penawaran_repository.dart';
import 'package:plantoday_flutter/repositories/permintaan_harga_repository.dart';
import 'package:plantoday_flutter/repositories/potensi_repository.dart';
import 'package:plantoday_flutter/repositories/tracking_repository.dart';
import 'package:plantoday_flutter/repositories/visit_repository.dart';
import 'package:plantoday_flutter/screens/home/home_screen.dart';
import 'package:plantoday_flutter/widgets/customer_picker_modal.dart';

class _Fake
    implements
        VisitRepository,
        CustomerRepository,
        AchievementRepository,
        PermintaanHargaRepository,
        TrackingRepository,
        PotensiRepository,
        PenawaranRepository,
        InvoiceJatuhTempoRepository {
  bool down = false;
  final broken = <Symbol>{};
  final calls = <Invocation>[];
  Completer<List<Never>>? slowPhList;

  int count(Symbol name) => calls.where((c) => c.memberName == name).length;

  Future<T> _reply<T>(Symbol name, T value) async {
    if (down || broken.contains(name)) throw const LoadFailure('putus');
    return value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName;
    calls.add(invocation);
    if (name == #getList && slowPhList != null) return slowPhList!.future;
    return switch (name) {
      #getVisitPlanList => _reply(name, <Never>[]),
      #getList => _reply(name, <Never>[]),
      #getTrackingPenawaranList => _reply(name, <Never>[]),
      #getTrackingSpkList => _reply(name, <Never>[]),
      #getOmsetRange => _reply(name, <Never>[]),
      #getPenawaranList => _reply(name, <Never>[]),
      #getStatusCounts => _reply(name, <String, int>{'MINTA': 7}),
      #getTrackingPenawaranStatusCounts => _reply(name, <String, int>{}),
      #getTrackingSpkStatusCounts => _reply(name, <String, int>{}),
      #getPotensiList => _reply(name, const PotensiResult(list: [])),
      #getInvoiceJatuhTempo => _reply(name, const InvoiceJatuhTempoResult()),
      #getRekapCalonCustomer => _reply(name, <CustomerModel>[]),
      _ => super.noSuchMethod(invocation),
    };
  }
}

class _FakeMap implements MapRepository {
  _FakeMap(this.base);
  final _Fake base;

  @override
  dynamic noSuchMethod(Invocation invocation) => base._reply(#map, [
    for (final close in ['N', 'N', 'Y'])
      MapListItem.fromJson({'Nomor': 'M', 'CloseStatus': close}),
  ]);
}

class _FakeSo implements SalesOrderRepository {
  _FakeSo(this.base);
  final _Fake base;

  @override
  dynamic noSuchMethod(Invocation invocation) => base._reply(#so, [
    for (final close in [0, 0, 0, 0, 1])
      SalesOrderListItem.fromJson({'Nomor': 'S', 'CloseStatus': close}),
  ]);
}

class _Auth extends AuthNotifier {
  @override
  AuthState build() =>
      AuthState(user: UserModel.fromJson({'nama': 'Ani', 'jabatan': 'SALES'}));
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

class _LateAuth extends AuthNotifier {
  @override
  AuthState build() => const AuthState(isLoading: true);

  void ready() => state = AuthState(
    user: UserModel.fromJson({'nama': 'Budi', 'jabatan': 'MANAGER'}),
  );
}

Future<void> _pump(
  WidgetTester tester,
  _Fake fake,
  Widget home, {
  double width = 420,
  AuthNotifier Function()? auth,
  GoRouter? router,
}) async {
  tester.view.physicalSize = Size(width, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        visitRepositoryProvider.overrideWithValue(fake),
        customerRepositoryProvider.overrideWithValue(fake),
        achievementRepositoryProvider.overrideWithValue(fake),
        permintaanHargaRepositoryProvider.overrideWithValue(fake),
        trackingRepositoryProvider.overrideWithValue(fake),
        potensiRepositoryProvider.overrideWithValue(fake),
        penawaranRepositoryProvider.overrideWithValue(fake),
        invoiceJatuhTempoRepositoryProvider.overrideWithValue(fake),
        mapRepositoryProvider.overrideWithValue(_FakeMap(fake)),
        salesOrderRepositoryProvider.overrideWithValue(_FakeSo(fake)),
        authProvider.overrideWith(auth ?? _Auth.new),
      ],
      child: router != null
          ? MaterialApp.router(
              theme: ThemeData(fontFamily: 'Roboto'),
              routerConfig: router,
            )
          : MaterialApp(theme: ThemeData(fontFamily: 'Roboto'), home: home),
    ),
  );
  await _settle(tester);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  setUpAll(() async {
    dotenv.testLoad(mergeWith: {'API_BASE_URL': 'http://localhost'});
    // Font asli: font test bawaan jauh lebih lebar dan memicu overflow palsu.
    final dir =
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    for (final family in ['Roboto', 'Ahem', 'FlutterTest']) {
      final loader = FontLoader(family);
      for (final weight in ['Regular', 'Medium', 'Bold', 'Black']) {
        final bytes = File('$dir/Roboto-$weight.ttf').readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }
  });

  for (final width in [420.0, 1400.0]) {
    testWidgets('beranda offline lalu pulih, lebar $width', (tester) async {
      final fake = _Fake()..down = true;
      await _pump(tester, fake, const HomeScreen(), width: width);

      expect(find.textContaining('Tidak dapat terhubung'), findsOneWidget);
      expect(find.text('— Gagal memuat'), findsNWidgets(7));
      expect(find.text('—'), findsNWidgets(3));
      expect(find.text('Coba Lagi'), findsNothing);

      fake.down = false;
      await _tap(tester, find.text('Muat Ulang'));
      expect(find.textContaining('Tidak dapat terhubung'), findsNothing);
      expect(find.text('— Gagal memuat'), findsNothing);
      expect(find.text('MINTA: 7'), findsOneWidget);

      // Putus saat memperbarui: data lama tetap, diberi keterangan.
      fake.down = true;
      // Tidak di-await: selesainya butuh frame yang baru dipompa di bawah.
      tester.state<RefreshIndicatorState>(find.byType(RefreshIndicator)).show();
      await _settle(tester);
      expect(find.text('MINTA: 7'), findsOneWidget);
      expect(find.textContaining('belum diperbarui'), findsOneWidget);
    });
  }

  testWidgets('beranda: hanya bagian yang gagal diganti', (tester) async {
    final fake = _Fake()..broken.add(#getStatusCounts);
    await _pump(tester, fake, const HomeScreen());

    expect(find.text('— Gagal memuat'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.textContaining('Tidak dapat terhubung'), findsNothing);

    fake.broken.clear();
    await _tap(tester, find.text('Coba Lagi'));
    expect(find.text('— Gagal memuat'), findsNothing);
    expect(find.text('MINTA: 7'), findsOneWidget);
  });

  testWidgets('angka OPEN MAP dan SO di sidebar dan popup status', (
    tester,
  ) async {
    await _pump(tester, _Fake(), const HomeScreen(), width: 1400);

    Finder badge(String menu, String angka) => find.descendant(
      of: find.ancestor(of: find.text(menu), matching: find.byType(Row)).first,
      matching: find.text(angka),
    );
    expect(badge('Memo Approval (MAP)', '2'), findsOneWidget);
    expect(badge('Sales Order (SO)', '4'), findsOneWidget);

    await _tap(tester, find.byTooltip('Rincian Status Dokumen'));
    expect(find.text('MAP (bulan ini)'), findsOneWidget);
    expect(find.text('Sales Order (bulan ini)'), findsOneWidget);
  });

  testWidgets('data diambil setelah sesi pulih, approval bulan berjalan', (
    tester,
  ) async {
    final fake = _Fake();
    late _LateAuth auth;
    await _pump(tester, fake, const HomeScreen(), auth: () => auth = _LateAuth());
    expect(fake.calls, isEmpty);

    auth.ready();
    await _settle(tester);

    final approval = fake.calls.singleWhere(
      (c) => c.memberName == #getPenawaranList,
    );
    final now = DateTime.now();
    final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    expect(approval.namedArguments[#startDate], '$month-01');
    expect(approval.namedArguments[#endDate], startsWith(month));
    expect(approval.namedArguments[#approvalStatus], 'UNAPPROVED');
  });

  testWidgets('angka menu muncul walau daftarnya belum sampai', (tester) async {
    final fake = _Fake()..slowPhList = Completer<List<Never>>();
    await _pump(tester, fake, const HomeScreen(), width: 1400);

    final row = find
        .ancestor(
          of: find.text('Permintaan Harga').first,
          matching: find.byType(Row),
        )
        .first;
    expect(find.descendant(of: row, matching: find.text('7')), findsOneWidget);

    // Daftar gagal belakangan: angkanya tetap.
    fake.slowPhList!.completeError(const LoadFailure('putus'));
    await _settle(tester);
    expect(find.descendant(of: row, matching: find.text('7')), findsOneWidget);
  });

  testWidgets('kembali ke beranda memuat ulang, menutup popup tidak', (
    tester,
  ) async {
    final fake = _Fake();
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/lain', builder: (_, _) => const Scaffold()),
      ],
    );
    await _pump(tester, fake, const HomeScreen(), width: 1400, router: router);
    expect(fake.count(#getStatusCounts), 1);

    await _tap(tester, find.byTooltip('Rincian Status Dokumen'));
    await _tap(tester, find.text('Tutup'));
    expect(fake.count(#getStatusCounts), 1);

    router.push('/lain');
    await _settle(tester);
    expect(fake.count(#getStatusCounts), 1);
    router.pop();
    await _settle(tester);
    expect(fake.count(#getStatusCounts), 2);

    router.go('/lain');
    await _settle(tester);
    router.go('/');
    await _settle(tester);
    expect(fake.count(#getStatusCounts), 3);
  });

  testWidgets('popup customer membedakan gagal dan kosong', (tester) async {
    final fake = _Fake()..down = true;
    await _pump(
      tester,
      fake,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showCustomerPickerModal(context),
            child: const Text('buka'),
          ),
        ),
      ),
    );
    await _tap(tester, find.text('buka'));
    expect(find.textContaining('Gagal memuat customer'), findsOneWidget);
    expect(find.text('Customer tidak ditemukan.'), findsNothing);
    expect(find.text('Tambah Customer Baru'), findsNothing);

    fake.down = false;
    await _tap(tester, find.text('Coba Lagi'));
    expect(find.text('Customer tidak ditemukan.'), findsOneWidget);
  });
}
