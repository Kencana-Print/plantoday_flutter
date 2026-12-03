import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/core/network/api_client.dart';
import 'package:plantoday_flutter/repositories/lookup_repository.dart';

void main() {
  setUp(() {
    dotenv.testLoad(mergeWith: {'API_BASE_URL': 'http://localhost'});
  });

  group('LookupRepository Tests', () {
    test('searchMintaHarga requests /lookups/minta-harga with proper params and extracts data', () async {
      late RequestOptions captured;
      final apiClient = ApiClient();
      apiClient.dio.interceptors.clear();
      apiClient.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured = options;
            return handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'success': true,
                  'data': {
                    'items': [
                      {
                        'Nomor': 'MH-001',
                        'Nama': 'Seragam Batik',
                        'QtyOrder': 100,
                        'Harga': 150000,
                      }
                    ],
                    'total': 1,
                  },
                },
              ),
            );
          },
        ),
      );

      final repo = LookupRepository(apiClient);
      final results = await repo.searchMintaHarga(
        search: 'Batik',
        custKode: 'CUS01',
        page: 1,
        limit: 10,
      );

      expect(captured.path, equals('/lookups/minta-harga'));
      expect(captured.queryParameters['q'], equals('Batik'));
      expect(captured.queryParameters['custKode'], equals('CUS01'));
      expect(captured.queryParameters['page'], equals(1));
      expect(captured.queryParameters['limit'], equals(10));
      expect(results.length, equals(1));
      expect(results.first['Nomor'], equals('MH-001'));
    });

    test('searchMapGarmen requests /lookups/map-garmen and parses list data', () async {
      late RequestOptions captured;
      final apiClient = ApiClient();
      apiClient.dio.interceptors.clear();
      apiClient.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured = options;
            return handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'success': true,
                  'data': {
                    'items': [
                      {
                        'Nomor': 'MAP-001',
                        'Nama': 'Jaket Drill',
                        'Jumlah': 50,
                      }
                    ]
                  },
                },
              ),
            );
          },
        ),
      );

      final repo = LookupRepository(apiClient);
      final results = await repo.searchMapGarmen(
        search: 'Jaket',
        cusKode: 'C01',
        perushKode: 'SM',
        divisi: '4',
        includeClosed: true,
      );

      expect(captured.path, equals('/lookups/map-garmen'));
      expect(captured.queryParameters['q'], equals('Jaket'));
      expect(captured.queryParameters['cusKode'], equals('C01'));
      expect(captured.queryParameters['perushKode'], equals('SM'));
      expect(captured.queryParameters['divisi'], equals('4'));
      expect(captured.queryParameters['includeClosed'], equals('true'));
      expect(results.length, equals(1));
      expect(results.first['Nomor'], equals('MAP-001'));
    });

    test('searchSpk with filterMode=so requests /lookups/spk', () async {
      late RequestOptions captured;
      final apiClient = ApiClient();
      apiClient.dio.interceptors.clear();
      apiClient.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured = options;
            return handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'success': true,
                  'data': {
                    'items': [
                      {
                        'Nomor': 'SO-001',
                        'Nama': 'Polo Shirt',
                        'Jumlah': 200,
                      }
                    ]
                  },
                },
              ),
            );
          },
        ),
      );

      final repo = LookupRepository(apiClient);
      final results = await repo.searchSpk(
        search: 'Polo',
        filterMode: 'so',
        cusKode: 'CUS10',
      );

      expect(captured.path, equals('/lookups/spk'));
      expect(captured.queryParameters['q'], equals('Polo'));
      expect(captured.queryParameters['filterMode'], equals('so'));
      expect(captured.queryParameters['cusKode'], equals('CUS10'));
      expect(results.length, equals(1));
      expect(results.first['Nomor'], equals('SO-001'));
    });

    test('getHistoryAlokasi skips empty cusKode and queries endpoint when cusKode provided', () async {
      RequestOptions? captured;
      final apiClient = ApiClient();
      apiClient.dio.interceptors.clear();
      apiClient.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured = options;
            return handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'success': true,
                  'data': [
                    {
                      'Toko': 'Toko Berkah',
                      'Alamat': 'Jl. Kenanga 12',
                      'Kota': 'Semarang',
                    }
                  ],
                },
              ),
            );
          },
        ),
      );

      final repo = LookupRepository(apiClient);
      final emptyResult = await repo.getHistoryAlokasi(cusKode: '');
      expect(emptyResult, isEmpty);
      expect(captured, isNull);

      final result = await repo.getHistoryAlokasi(cusKode: 'CUS-99');
      expect(captured?.path, equals('/lookups/history-alokasi'));
      expect(captured?.queryParameters['cusKode'], equals('CUS-99'));
      expect(result.length, equals(1));
      expect(result.first['Toko'], equals('Toko Berkah'));
    });

    test('searchSpkPaged returns total, page, totalPages, hasPrev, and hasNext', () async {
      final apiClient = ApiClient();
      apiClient.dio.interceptors.clear();
      apiClient.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            return handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'success': true,
                  'data': {
                    'items': List.generate(20, (i) => {'Nomor': 'SO-$i', 'Nama': 'Item $i'}),
                    'total': 45,
                    'page': 2,
                    'limit': 20,
                  },
                },
              ),
            );
          },
        ),
      );

      final repo = LookupRepository(apiClient);
      final paged = await repo.searchSpkPaged(page: 2, limit: 20, filterMode: 'so');

      expect(paged.items.length, equals(20));
      expect(paged.total, equals(45));
      expect(paged.page, equals(2));
      expect(paged.totalPages, equals(3));
      expect(paged.hasPrev, isTrue);
      expect(paged.hasNext, isTrue);
    });

    test('getKepentinganSpk fetches /lookups/kepentingan-spk and normalizeKepentingan maps legacy values', () async {
      late RequestOptions captured;
      final apiClient = ApiClient();
      apiClient.dio.interceptors.clear();
      apiClient.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured = options;
            return handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'success': true,
                  'data': ['TOP URGENT', 'URGENT', 'STANDART', 'REGULER'],
                },
              ),
            );
          },
        ),
      );

      final repo = LookupRepository(apiClient);
      final items = await repo.getKepentinganSpk();

      expect(captured.path, equals('/lookups/kepentingan-spk'));
      expect(items, equals(['TOP URGENT', 'URGENT', 'STANDART', 'REGULER']));
      expect(LookupRepository.normalizeKepentingan(null), equals('STANDART'));
      expect(LookupRepository.normalizeKepentingan('Normal'), equals('STANDART'));
      expect(LookupRepository.normalizeKepentingan('Top Urgent'), equals('TOP URGENT'));
      expect(LookupRepository.normalizeKepentingan('Urgent'), equals('URGENT'));
      expect(LookupRepository.normalizeKepentingan('Reguler'), equals('REGULER'));
      expect(LookupRepository.normalizeKepentingan('Kilat'), equals('Kilat'));
    });
  });
}
