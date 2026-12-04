import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plantoday_flutter/models/map_model.dart';
import 'package:plantoday_flutter/models/sales_order_model.dart';
import 'package:plantoday_flutter/repositories/map_repository.dart';
import 'package:plantoday_flutter/repositories/sales_order_repository.dart';
import 'package:plantoday_flutter/screens/map/map_list_screen.dart';
import 'package:plantoday_flutter/screens/sales_order/sales_order_list_screen.dart';
import 'package:plantoday_flutter/widgets/ui/recent_highlight.dart';
import 'package:plantoday_flutter/widgets/ui/scroll_away_list.dart';
import 'package:plantoday_flutter/models/penawaran_model.dart';
import 'package:plantoday_flutter/models/permintaan_harga_model.dart';
import 'package:plantoday_flutter/models/user_model.dart';
import 'package:plantoday_flutter/providers/auth_provider.dart';
import 'package:plantoday_flutter/repositories/penawaran_repository.dart';
import 'package:plantoday_flutter/repositories/permintaan_harga_repository.dart';
import 'package:plantoday_flutter/screens/penawaran/penawaran_list_screen.dart';
import 'package:plantoday_flutter/screens/permintaan_harga/permintaan_harga_list_screen.dart';

Future<List<T>> _later<T>(List<T> items) =>
    Future.delayed(const Duration(milliseconds: 200), () => items);

class _FakeMapRepository implements MapRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getBrowseList) {
      return _later<MapListItem>([
        for (var i = 0; i < 40; i++)
          MapListItem.fromJson({'Nomor': 'MAP-$i', 'Customer': 'PT $i'}),
      ]);
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakeSoRepository implements SalesOrderRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getBrowseList) {
      return _later<SalesOrderListItem>([
        for (var i = 0; i < 40; i++)
          SalesOrderListItem(nomor: 'SO-$i', customer: 'PT $i'),
      ]);
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakePenawaranRepository implements PenawaranRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getPenawaranList) {
      return _later<PenawaranListItem>([
        for (var i = 0; i < 40; i++)
          PenawaranListItem.fromJson({'nomor': 'PEN/$i', 'customer': 'PT $i'}),
      ]);
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakePermintaanHargaRepository implements PermintaanHargaRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getList) {
      return _later<PermintaanHargaItem>([
        for (var i = 0; i < 40; i++)
          PermintaanHargaItem.fromJson({'mh_nomor': 'MH/$i'}),
      ]);
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakeAuth extends AuthNotifier {
  @override
  AuthState build() => AuthState(
    user: UserModel.fromJson({'nama': 'Tester', 'jabatan': 'SALES'}),
  );
}

void main() {
  setUpAll(
    () => dotenv.testLoad(mergeWith: {'API_BASE_URL': 'http://localhost'}),
  );

  // Teks pada tiap kartu yang bisa diketuk untuk membuka detail.
  final screens = <String, (Widget, Pattern)>{
    'Penawaran': (const PenawaranListScreen(), RegExp(r'^PEN/\d+$')),
    'Permintaan Harga': (
      const PermintaanHargaListScreen(),
      RegExp(r'^MH/\d+$'),
    ),
    'MAP': (const MapListScreen(), RegExp(r'^MAP-\d+$')),
    'SO': (const SalesOrderListScreen(), RegExp(r'^SO-\d+$')),
  };

  for (final MapEntry(key: name, value: (screen, card)) in screens.entries) {
    for (final width in [420.0, 1400.0]) {
      testWidgets('gulir daftar $name di lebar $width', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        Widget detail(BuildContext _, GoRouterState _) =>
            const Scaffold(body: Text('HALAMAN DETAIL'));
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => screen),
            for (final path in [
              '/penawaran/:nomor',
              '/permintaan-harga/:a',
              '/permintaan-harga/:a/:b',
              '/map/detail/:nomor',
              '/so/detail/:nomor',
            ])
              GoRoute(path: path, builder: detail),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              penawaranRepositoryProvider.overrideWithValue(
                _FakePenawaranRepository(),
              ),
              permintaanHargaRepositoryProvider.overrideWithValue(
                _FakePermintaanHargaRepository(),
              ),
              mapRepositoryProvider.overrideWithValue(_FakeMapRepository()),
              salesOrderRepositoryProvider.overrideWithValue(
                _FakeSoRepository(),
              ),
              authProvider.overrideWith(_FakeAuth.new),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(find.text('Naik ke Atas'), findsNothing);

        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TextField).hitTestable(), findsNothing);

        double offset() => tester
            .widget<CustomScrollView>(
              find.descendant(
                of: find.byType(ScrollAwayList),
                matching: find.byType(CustomScrollView),
              ),
            )
            .controller!
            .offset;
        final before = offset();

        final marked = find.byWidgetPredicate(
          (w) => w is RecentHighlight && w.active,
        );
        expect(marked, findsNothing);

        // Buka detail lalu kembali: posisi gulir harus tetap.
        final target = find.textContaining(card).hitTestable().first;
        final opened = tester.widget<Text>(target).data!;
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(find.text('HALAMAN DETAIL'), findsOneWidget);
        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(offset(), before);
        expect(marked, findsOneWidget);
        expect(
          find.descendant(of: marked, matching: find.text(opened)),
          findsOneWidget,
        );

        await tester.tap(find.text('Naik ke Atas'));
        await tester.pumpAndSettle();
        expect(find.byType(TextField).hitTestable(), findsWidgets);
        expect(find.text('Naik ke Atas'), findsNothing);
      });
    }
  }
}
