import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/screens/sales_order/widgets/sales_order_tab_spesifikasi.dart';

void main() {
  testWidgets('referensi SO berurutan: Repeat, MAP/SJ Memo, Penawaran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    void noop() {}
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SalesOrderTabSpesifikasi(
            form: const {'Divisi': '4', 'JoKode': 'BU', 'Repeat': 'SO-1'},
            isEdit: false,
            formVersion: 0,
            divisiList: const [],
            joList: const [],
            pabrikList: const [],
            isSalesLocked: false,
            onSelectPerusahaan: noop,
            onSelectSales: noop,
            onSelectMemoMap: noop,
            onSelectSjMemo: noop,
            onSelectRepeatSo: noop,
            onSelectPenawaran: noop,
            onSelectInvDc: noop,
            onChange: (_, _) {},
          ),
        ),
      ),
    );

    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(
      y('Pesanan ulang (opsional)'),
      lessThan(y('MAP atau SJ Memo (wajib salah satu)')),
    );
    expect(y('MAP atau SJ Memo (wajib salah satu)'), lessThan(y('Penawaran')));
    expect(find.byIcon(Icons.arrow_downward_rounded), findsNWidgets(2));
    expect(find.textContaining('Saran urutan'), findsNothing);
    // Langkah terisi diberi centang, sisanya nomor.
    Finder diLingkaran(String n) =>
        find.descendant(of: find.byType(CircleAvatar), matching: find.text(n));
    expect(diLingkaran('1'), findsNothing);
    expect(diLingkaran('2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
