import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/widgets/reference_picker_field.dart';

void main() {
  testWidgets('ReferencePickerField renders empty, filled, and locked states', (
    tester,
  ) async {
    var tapped = 0;
    var cleared = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ReferencePickerField(
                label: 'No. Minta Harga (MH)',
                value: '',
                placeholder: 'Pilih No. Minta Harga...',
                onTap: () => tapped++,
                onClear: () => cleared++,
              ),
              ReferencePickerField(
                label: 'No. MAP',
                value: 'MAP.2026.001',
                placeholder: 'Pilih No. MAP...',
                onTap: () => tapped++,
                onClear: () => cleared++,
              ),
              ReferencePickerField(
                label: 'SJ Memo',
                value: 'SJ.2026.001 (auto)',
                placeholder: 'Pilih SJ Memo...',
                isLocked: true,
                onTap: () => tapped++,
                onClear: () => cleared++,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Pilih No. Minta Harga...'), findsOneWidget);
    expect(find.text('MAP.2026.001'), findsOneWidget);
    expect(find.text('SJ.2026.001 (auto)'), findsOneWidget);
    expect(find.byIcon(Icons.search), findsNWidgets(2));
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);

    await tester.tap(find.text('Pilih No. Minta Harga...'));
    expect(tapped, 1);

    await tester.tap(find.byIcon(Icons.close));
    expect(cleared, 1);

    await tester.tap(find.text('SJ.2026.001 (auto)'));
    expect(tapped, 1);
  });
}
