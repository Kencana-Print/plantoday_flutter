import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/models/map_model.dart';
import 'package:plantoday_flutter/models/sales_order_model.dart';
import 'package:plantoday_flutter/repositories/map_repository.dart';
import 'package:plantoday_flutter/repositories/sales_order_repository.dart';
import 'package:plantoday_flutter/screens/map/map_list_screen.dart';
import 'package:plantoday_flutter/screens/sales_order/sales_order_list_screen.dart';
import 'package:plantoday_flutter/widgets/ui/document_list.dart';

const _long = 'PT Customer Dengan Nama Yang Sangat Panjang Sekali Sejahtera';

class _FakeMapRepository implements MapRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getBrowseList) {
      return Future<List<MapListItem>>.value([
        for (var i = 1; i <= 30; i++)
          MapListItem.fromJson({
            'Nomor': 'MAP-01-KK-00000$i',
            'Customer': _long,
            'Nama': _long,
            'Salesman': _long,
            'Nominal': 125000000,
            if (i == 1) 'SuratJalan': 'SJ-01-KK-000001, SJ-01-KK-000002',
          }),
      ]);
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakeSoRepository implements SalesOrderRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getBrowseList) {
      return Future<List<SalesOrderListItem>>.value([
        for (var i = 1; i <= 30; i++)
          SalesOrderListItem(
            nomor: 'SO-01-KK-00000$i',
            customer: _long,
            nama: _long,
            sales: _long,
            harga: 125000000,
            pesan: 1000,
            kirim: 400,
            kurang: 600,
            map: i == 1 ? 'MAP-01-KK-000001' : '',
            po: i == 1 ? _long : '',
          ),
      ]);
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  setUpAll(
    () => dotenv.testLoad(mergeWith: {'API_BASE_URL': 'http://localhost'}),
  );

  final screens = <String, Widget>{
    'MAP': const MapListScreen(),
    'SO': const SalesOrderListScreen(),
  };

  // Overflow dilaporkan sebagai exception, jadi otomatis menggagalkan test.
  for (final MapEntry(key: name, value: screen) in screens.entries) {
    for (final (width, columns) in [
      (360.0, 1),
      (800.0, 2),
      (1000.0, 3),
      (1400.0, 3),
    ]) {
      testWidgets('daftar $name $columns kolom di lebar $width', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mapRepositoryProvider.overrideWithValue(_FakeMapRepository()),
              salesOrderRepositoryProvider.overrideWithValue(
                _FakeSoRepository(),
              ),
            ],
            child: MaterialApp(home: screen),
          ),
        );
        await tester.pumpAndSettle();

        final cards = find.byType(DocumentCard);
        final top = tester.getTopLeft(cards.first).dy;
        final firstRow = cards
            .evaluate()
            .where((e) => tester.getTopLeft(find.byWidget(e.widget)).dy == top)
            .length;
        expect(firstRow, columns);
        expect(find.text('Edit'), findsWidgets);

        // Header ikut tergulir, lalu tombol membawa kembali ke atas.
        expect(find.text('Naik ke Atas'), findsNothing);
        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -1500),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TextField).hitTestable(), findsNothing);
        await tester.tap(find.text('Naik ke Atas'));
        await tester.pumpAndSettle();
        expect(find.byType(TextField).hitTestable(), findsOneWidget);
        expect(find.text('Naik ke Atas'), findsNothing);
      });
    }
  }
}
