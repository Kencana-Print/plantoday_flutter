import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/models/invoice_jatuh_tempo_model.dart';
import 'package:plantoday_flutter/models/potensi_kandidat_model.dart';
import 'package:plantoday_flutter/models/tracking_model.dart';
import 'package:plantoday_flutter/models/user_model.dart';
import 'package:plantoday_flutter/providers/auth_provider.dart';
import 'package:plantoday_flutter/repositories/invoice_jatuh_tempo_repository.dart';
import 'package:plantoday_flutter/repositories/penawaran_repository.dart';
import 'package:plantoday_flutter/repositories/potensi_repository.dart';
import 'package:plantoday_flutter/repositories/tracking_repository.dart';
import 'package:plantoday_flutter/screens/inkaso/invoice_jatuh_tempo_screen.dart';
import 'package:plantoday_flutter/screens/penawaran/tracking_map_screen.dart';
import 'package:plantoday_flutter/screens/penawaran/tracking_penawaran_screen.dart';
import 'package:plantoday_flutter/screens/penawaran/tracking_spk_screen.dart';
import 'package:plantoday_flutter/screens/potensi/potensi_screen.dart';
import 'package:plantoday_flutter/widgets/ui/recent_highlight.dart';
import 'package:plantoday_flutter/widgets/ui/scroll_away_list.dart';

const _long = 'PT Contoh Nama Pelanggan Yang Sangat Panjang Sekali Sejahtera';

Future<T> _later<T>(T value) =>
    Future.delayed(const Duration(milliseconds: 200), () => value);

List<Map<String, dynamic>> _rows(Map<String, dynamic> Function(int) row) => [
  for (var i = 0; i < 40; i++) row(i),
];

class _FakeTracking implements TrackingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getTrackingPenawaranList) {
      return _later(
        _rows(
          (i) => {
            'no_penawaran': 'SMG/JA/2026/0000$i',
            'customer': _long,
            'sales': _long,
            'tanggal_penawaran': '2026-12-01',
            'total_item': 4,
            'total_item_map': 2,
            'no_map': 'MAP/2026/0001, MAP/2026/0002, MAP/2026/0003',
            'status_tracking': 'PARSIAL',
          },
        ).map(TrackingPenawaranListItem.fromJson).toList(),
      );
    }
    if (invocation.memberName == #getTrackingPenawaranDetail) {
      return _later(<TrackingMapDetailItem>[]);
    }
    if (invocation.memberName == #getTrackingMapList) {
      return _later(
        _rows(
          (i) => {
            'no_map': 'SMG/MAP/2026/0000$i',
            'customer': _long,
            'alamat': _long,
            'tanggal_map': '2026-12-01',
            'mspk_nama': _long,
            'sales': _long,
          },
        ).map(TrackingMapListItem.fromJson).toList(),
      );
    }
    if (invocation.memberName == #getTrackingSpkList) {
      return _later(
        _rows(
          (i) => {
            'spk_nomor': 'SMG/SPK/2026/0000$i',
            'no_spk': 'SMG/SPK/2026/0000$i',
            'spk_nama': _long,
            'nama_barang': _long,
            'spk_jumlah': 1000,
            'realisasi_total': 500,
          },
        ).map(TrackingSpkListItem.fromJson).toList(),
      );
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakePotensi implements PotensiRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getPotensiKandidatList) {
      return _later(
        _rows(
          (i) => {
            'tipe_sumber': 'PENAWARAN',
            'pen_nomor': 'SMG/JA/2026/0000$i',
            'item_id': '$i',
            'nama_item': _long,
            'customer_nama': 'PT $i',
            'sales_nama': 'Sales $i',
            'harga': 125000000,
          },
        ).map(PotensiKandidatItem.fromJson).toList(),
      );
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakeInvoice implements InvoiceJatuhTempoRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #getInvoiceJatuhTempo) {
      return _later(
        InvoiceJatuhTempoResult(
          items: _rows(
            (i) => {
              'nota': 'INV-$i',
              'cus_nama': _long,
              'sal_nama': 'SALES $i',
              'sisa': 1000000,
              'terlambat_hari': 45,
            },
          ).map(InvoiceJatuhTempoItem.fromJson).toList(),
        ),
      );
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakePenawaran implements PenawaranRepository {
  @override
  Future<List<Map<String, String>>> getMasterSales(String search) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuth extends AuthNotifier {
  @override
  AuthState build() => AuthState(
    user: UserModel.fromJson({'nama': 'Tester', 'jabatan': 'MANAGER'}),
  );
}

void main() {
  setUpAll(
    () => dotenv.testLoad(mergeWith: {'API_BASE_URL': 'http://localhost'}),
  );

  // (nama, layar, judul di header, teks kartu yang dibuka)
  final screens = <(String, Widget, String, String?)>[
    (
      'Tracking Penawaran',
      const TrackingPenawaranScreen(),
      'Tracking Penawaran',
      'SMG/JA/2026/',
    ),
    ('Tracking MAP', const TrackingMapScreen(), 'Tracking MAP', 'SMG/MAP/'),
    ('Tracking SPK', const TrackingSpkScreen(), 'Tracking SPK', 'SMG/SPK/'),
    ('Potensi', const PotensiScreen(), 'Potensi', null),
    ('Invoice', const InvoiceJatuhTempoScreen(), 'Invoice Jatuh Tempo', null),
  ];

  for (final (name, screen, title, card) in screens) {
    for (final width in [420.0, 800.0, 1400.0]) {
      // Overflow dilaporkan sebagai exception, jadi ikut menggagalkan test.
      testWidgets('$name lebar $width', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trackingRepositoryProvider.overrideWithValue(_FakeTracking()),
              potensiRepositoryProvider.overrideWithValue(_FakePotensi()),
              invoiceJatuhTempoRepositoryProvider.overrideWithValue(
                _FakeInvoice(),
              ),
              penawaranRepositoryProvider.overrideWithValue(_FakePenawaran()),
              authProvider.overrideWith(_FakeAuth.new),
            ],
            child: MaterialApp(home: screen),
          ),
        );
        await tester.pumpAndSettle();

        final list = find.descendant(
          of: find.byType(ScrollAwayList),
          matching: find.byType(CustomScrollView),
        );
        double offset() =>
            tester.widget<CustomScrollView>(list).controller!.offset;
        expect(find.text('Naik ke Atas'), findsNothing);

        await tester.drag(list, const Offset(0, -1500));
        await tester.pumpAndSettle();
        // Baris judul tetap terlihat walau filter sudah tergulir.
        expect(find.text(title).hitTestable(), findsOneWidget);
        expect(find.byType(TextField).hitTestable(), findsNothing);
        expect(find.text('Naik ke Atas'), findsOneWidget);

        // Buka kartu: ditandai, posisi gulir tetap.
        if (card != null) {
          final before = offset();
          await tester.tap(find.textContaining(card).hitTestable().at(1));
          await tester.pumpAndSettle(const Duration(milliseconds: 300));
          expect(offset(), before);
          expect(
            find.byWidgetPredicate((w) => w is RecentHighlight && w.active),
            findsOneWidget,
          );
          // Biarkan toast "detail tidak ditemukan" selesai.
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();
        }

        // Muat ulang lewat tarik tidak mengganti daftar dengan spinner.
        final refresh = tester.widget<ScrollAwayList>(
          find.byType(ScrollAwayList),
        );
        final before = offset();
        final pending = refresh.onRefresh();
        await tester.pump();
        expect(
          tester.widget<ScrollAwayList>(find.byType(ScrollAwayList)).isLoading,
          isFalse,
        );
        await tester.pump(const Duration(milliseconds: 300));
        await pending;
        await tester.pumpAndSettle();
        expect(offset(), before);

        await tester.tap(find.text('Naik ke Atas'));
        await tester.pumpAndSettle();
        expect(offset(), 0);
        expect(find.text('Naik ke Atas'), findsNothing);
      });
    }
  }
}
