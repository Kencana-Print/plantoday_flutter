import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/models/achievement_model.dart';
import 'package:plantoday_flutter/screens/home/achievement_pager.dart';

AchievementUserRow _row(double ach) => AchievementUserRow(
  kode: 'A',
  nama: 'Ani',
  target: 15000000000,
  realisasi: 150000000 * ach,
  ach: ach,
);

Future<void> _pump(
  WidgetTester tester,
  Future<List<AchievementUserRow?>> Function() load, {
  double width = 320,
}) async {
  tester.view.physicalSize = Size(width, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            AchievementPager(
              monthPage: const Text('isi bulan ini'),
              loadYear: load,
              onDetail: () {},
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  for (final width in [320.0, 1200.0]) {
    testWidgets('geser, persentase, dan rincian bulan, lebar $width', (
      tester,
    ) async {
      var loads = 0;
      await _pump(tester, () async {
        loads++;
        return [for (var m = 1; m <= 12; m++) m == 2 ? null : _row(m * 11)];
      }, width: width);
      // Data tahun baru dimuat saat halamannya dibuka.
      expect(loads, 0);
      expect(find.text('Achievement Bulan Ini'), findsOneWidget);

      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1500);
      await tester.pumpAndSettle();
      expect(find.text('Achievement Tahun Ini'), findsOneWidget);
      expect(find.text('132%'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);

      for (final i in [0, 11]) {
        await tester.tap(find.byKey(ValueKey('bulan-$i')));
        await tester.pump();
        expect(find.text('Target'), findsOneWidget);
        expect(find.text('Rp 15.000.000.000'), findsOneWidget);
      }
      expect(find.text('132.0%'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('bulan-11')));
      await tester.pump();
      expect(find.text('Target'), findsNothing);

      // Ketuk di luar menutup popover; geser balik tidak memuat ulang.
      await tester.tap(find.byKey(const ValueKey('bulan-3')));
      await tester.pump();
      await tester.tap(find.text('Achievement Tahun Ini'));
      await tester.pump();
      expect(find.text('Target'), findsNothing);
      await tester.tap(find.text('Bulan Ini'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tahun Ini'));
      await tester.pumpAndSettle();
      expect(loads, 1);
    });
  }

  testWidgets('gagal memuat tahun bisa dicoba lagi', (tester) async {
    var down = true;
    await _pump(tester, () async {
      if (down) throw Exception('putus');
      return [_row(50)];
    });
    await tester.tap(find.text('Tahun Ini'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Gagal memuat'), findsOneWidget);

    down = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('50%'), findsOneWidget);
  });
}
