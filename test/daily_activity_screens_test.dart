import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plantoday_flutter/core/network/load_failure.dart';
import 'package:plantoday_flutter/models/achievement_model.dart';
import 'package:plantoday_flutter/models/customer_model.dart';
import 'package:plantoday_flutter/models/user_model.dart';
import 'package:plantoday_flutter/models/visit_model.dart';
import 'package:plantoday_flutter/providers/auth_provider.dart';
import 'package:plantoday_flutter/repositories/achievement_repository.dart';
import 'package:plantoday_flutter/repositories/customer_repository.dart';
import 'package:plantoday_flutter/repositories/visit_repository.dart';
import 'package:plantoday_flutter/screens/achievement/achievement_detail_user_screen.dart';
import 'package:plantoday_flutter/screens/achievement/achievement_screen.dart';
import 'package:plantoday_flutter/screens/customer/rekap_calon_customer_screen.dart';
import 'package:plantoday_flutter/screens/visit/visit_plan_screen.dart';
import 'package:plantoday_flutter/screens/visit/visit_screen.dart';
import 'package:plantoday_flutter/widgets/ui/recent_highlight.dart';
import 'package:plantoday_flutter/widgets/ui/scroll_away_list.dart';

const _long = 'PT Contoh Nama Pelanggan Yang Sangat Panjang Sekali Sejahtera';
const _message = 'Tidak dapat terhubung ke server. Periksa koneksi Anda.';

class _Server {
  bool down = false;
  bool salesDown = false;

  Future<T> reply<T>(T value, {bool fail = false}) => Future.delayed(
    const Duration(milliseconds: 100),
    () => down || fail ? throw const LoadFailure(_message) : value,
  );
}

class _Fake
    implements VisitRepository, CustomerRepository, AchievementRepository {
  final _Server server;
  _Fake(this.server);

  List<VisitModel> get _visits => [
    for (var i = 0; i < 30; i++)
      VisitModel.fromJson({
        'id': i + 1,
        'cus_nama': 'Pelanggan $i $_long',
        'cus_alamat': _long,
        'tanggal': '2026-12-01',
        'note': _long,
        'realisasi': i == 0 ? 'Y' : 'N',
        'latitude': -6.2,
        'longitude': 106.8,
        'foto_url': '/foto.jpg',
      }),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      switch (invocation.memberName) {
        #getVisitList || #getVisitPlanList => server.reply(_visits),
        #getSalesByCabang => server.reply(['ANI'], fail: server.salesDown),
        #getRekapCalonCustomer || #searchCustomer => server.reply([
          for (var i = 0; i < 30; i++)
            CustomerModel.fromJson({
              'cc_kode': 'C$i',
              'cc_nama': 'Pelanggan $i $_long',
              'cc_alamat': _long,
              'cc_kota': 'Jakarta',
              'cc_telp': '08123456789',
              'cc_cp': _long,
            }),
        ]),
        #getOmsetRange => server.reply([
          for (var i = 0; i < 60; i++)
            AchievementUserRow.fromJson({
              'kode': 'K$i',
              'nama': 'Pelanggan $i $_long',
              'jabatan': 'SALES',
              'target': 250000000,
              'realisasi': 125000000,
              'ach': 50,
            }),
        ]),
        #getMonthlyOmsetByUser => server.reply([
          AchievementMonthlyItem.fromJson({
            'bulan_num': 12,
            'tahun': 2026,
            'detail_spk': [
              {
                'spk_nomor': 'SPK-1',
                'customer_nama': 'Toko A',
                'spk_nama': 'X',
              },
            ],
          }),
        ]),
        _ => super.noSuchMethod(invocation),
      };
}

class _Auth extends AuthNotifier {
  final String jabatan;
  _Auth(this.jabatan);
  @override
  AuthState build() => AuthState(
    user: UserModel.fromJson({
      'nama': 'Pelanggan',
      'jabatan': jabatan,
      'cabang': 'JAKARTA',
    }),
  );
}

Future<List<String>> _pump(
  WidgetTester tester,
  _Server server,
  Widget screen, {
  double width = 420,
  String jabatan = 'MANAGER',
  bool settle = true,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final opened = <String>[];
  Widget stub(BuildContext context, GoRouterState state) {
    opened.add(state.uri.path);
    return Scaffold(
      body: TextButton(
        onPressed: () => context.pop(true),
        child: const Text('kembali'),
      ),
    );
  }

  final fake = _Fake(server);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        visitRepositoryProvider.overrideWithValue(fake),
        customerRepositoryProvider.overrideWithValue(fake),
        achievementRepositoryProvider.overrideWithValue(fake),
        authProvider.overrideWith(() => _Auth(jabatan)),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => screen),
            GoRoute(path: '/visit/tambah', builder: stub),
            GoRoute(path: '/visit/edit', builder: stub),
            GoRoute(path: '/visit-plan/edit', builder: stub),
            GoRoute(path: '/achievement/detail', builder: stub),
          ],
        ),
      ),
    ),
  );
  // Detail achievement punya animasi berulang, jadi tidak pernah "settle".
  if (settle) {
    await tester.pumpAndSettle(const Duration(milliseconds: 150));
  } else {
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(seconds: 2));
  }
  return opened;
}

Finder get _list => find.descendant(
  of: find.byType(ScrollAwayList),
  matching: find.byType(CustomScrollView),
);

Finder get _marked =>
    find.byWidgetPredicate((w) => w is RecentHighlight && w.active);

void main() {
  setUpAll(
    () => dotenv.testLoad(mergeWith: {'API_BASE_URL': 'http://localhost'}),
  );

  final screens = <(String, Widget, String)>[
    ('Customer', const RekapCalonCustomerScreen(), 'Customer'),
    ('Visit', const VisitScreen(), 'Visit'),
    ('Visit Plan', const VisitPlanScreen(), 'Visit Plan'),
    ('Achievement', const AchievementScreen(), 'Achievement'),
  ];

  for (final (name, screen, title) in screens) {
    for (final width in [360.0, 800.0, 1400.0]) {
      for (final jabatan in ['MANAGER', 'SALES']) {
        // Overflow dilaporkan sebagai exception, jadi ikut menggagalkan test.
        testWidgets('$name $jabatan lebar $width', (tester) async {
          await _pump(
            tester,
            _Server(),
            screen,
            width: width,
            jabatan: jabatan,
          );

          await tester.drag(_list, const Offset(0, -1500));
          await tester.pumpAndSettle();
          expect(find.text(title).hitTestable(), findsOneWidget);
          expect(find.text('Naik ke Atas'), findsOneWidget);
          expect(find.byType(FloatingActionButton), findsNothing);
        });
      }
    }

    testWidgets('$name: gagal muat bisa dicoba lagi', (tester) async {
      final server = _Server()..down = true;
      await _pump(tester, server, screen, jabatan: 'SALES');
      expect(find.text(_message), findsOneWidget);

      server.down = false;
      await tester.ensureVisible(find.text('Coba Lagi'));
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
      expect(find.text(_message), findsNothing);
      expect(find.textContaining('Pelanggan 1 '), findsWidgets);
    });
  }

  for (final screen in const [VisitScreen(), VisitPlanScreen()]) {
    testWidgets('$screen: daftar sales gagal dimuat', (tester) async {
      final server = _Server()..salesDown = true;
      await _pump(tester, server, screen);
      expect(find.text(_message), findsOneWidget);

      server.salesDown = false;
      await tester.ensureVisible(find.text('Coba Lagi'));
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
      expect(find.textContaining('Pelanggan 1 '), findsWidgets);
    });
  }

  testWidgets('tombol kartu visit plan membuka form lalu menandai', (
    tester,
  ) async {
    final opened = await _pump(
      tester,
      _Server(),
      const VisitPlanScreen(),
      jabatan: 'SALES',
    );

    Future<void> open(String label, int index, String path) async {
      final button = find.text(label).hitTestable().at(index);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(opened.last, path);
      await tester.tap(find.text('kembali'));
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
      expect(_marked, findsOneWidget);
    }

    await tester.drag(_list, const Offset(0, -150));
    await tester.pumpAndSettle();
    // Kartu pertama sudah terealisasi: Edit membuka form visit.
    await open('Edit', 0, '/visit/edit');
    await open('Edit', 1, '/visit-plan/edit');
    await open('Visit', 0, '/visit/tambah');
  });

  testWidgets('achievement: baris yang dibuka ditandai', (tester) async {
    await _pump(tester, _Server(), const AchievementScreen());
    await tester.drag(_list, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('SALES').hitTestable().at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kembali'));
    await tester.pumpAndSettle();
    expect(_marked, findsOneWidget);
  });

  for (final width in [360.0, 1280.0]) {
    testWidgets('detail achievement lebar $width', (tester) async {
      final server = _Server()..down = true;
      await _pump(
        tester,
        server,
        const AchievementDetailUserScreen(
          userRow: AchievementUserRow(
            kode: 'K1',
            nama: _long,
            jabatan: 'SALES',
            target: 100,
            realisasi: 50,
            ach: 50,
          ),
          fromYear: 2026,
          fromMonth: 12,
          toYear: 2026,
          toMonth: 12,
        ),
        width: width,
        settle: false,
      );
      expect(find.text(_message), findsOneWidget);

      server.down = false;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text(_message), findsNothing);
    });
  }
}
