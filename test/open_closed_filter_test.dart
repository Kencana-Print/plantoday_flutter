import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/widgets/ui/document_list.dart';

void main() {
  test('matches menyaring dokumen sesuai status', () {
    bool m(String f, bool closed) =>
        OpenClosedFilter.matches(f, isClosed: closed);

    expect([m('ALL', false), m('ALL', true)], [true, true]);
    expect([m('OPEN', false), m('OPEN', true)], [true, false]);
    expect([m('CLOSED', false), m('CLOSED', true)], [false, true]);
  });

  testWidgets('chip mengirim nilai yang dipilih', (tester) async {
    final picked = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OpenClosedFilter(value: 'ALL', onChanged: picked.add),
        ),
      ),
    );

    await tester.tap(find.text('Closed'));
    await tester.tap(find.text('Open'));

    expect(picked, ['CLOSED', 'OPEN']);
  });
}
