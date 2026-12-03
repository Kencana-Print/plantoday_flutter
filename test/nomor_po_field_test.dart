import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/widgets/nomor_po_field.dart';

void main() {
  testWidgets('NomorPoField syncs manual input, clear, and empty customer warning', (
    tester,
  ) async {
    final updates = <String, dynamic>{};

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return NomorPoField(
                value: updates['NomorPO']?.toString() ?? '',
                custKode: '',
                onChange: (key, val) {
                  setState(() => updates[key] = val);
                },
              );
            },
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'PO-001');
    await tester.pump();
    expect(updates['NomorPO'], 'PO-001');

    // Clear button appears when text is non-empty
    expect(find.byIcon(Icons.close), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(updates['NomorPO'], '');

    // Tapping search without customer shows warning toast
    await tester.tap(find.byIcon(Icons.search));
    await tester.pump();
    expect(
      find.text('Customer harus dipilih dulu sebelum mencari DP.'),
      findsOneWidget,
    );
  });
}
