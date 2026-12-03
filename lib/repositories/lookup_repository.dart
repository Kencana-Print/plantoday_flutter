import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../core/network/api_client.dart';
import '../models/customer_model.dart';
import '../providers/auth_provider.dart';

final lookupRepositoryProvider = Provider<LookupRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  return LookupRepository(api);
});

class LookupPagedResult<T> {
  final List<T> items;
  final int total;
  final int page;
  final int limit;

  const LookupPagedResult({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  bool get hasPrev => page > 1;
  bool get hasNext =>
      total > 0 ? (page * limit) < total : items.length >= limit;
  int get totalPages =>
      total > 0 ? ((total + limit - 1) ~/ limit).clamp(1, 999999) : page;
}

class LookupRepository {
  final ApiClient _api;

  LookupRepository(this._api);

  List<Map<String, dynamic>> _extractItems(dynamic responseData) {
    final data = responseData is Map ? responseData['data'] : null;
    if (data is List) {
      return data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (data is Map && data['items'] is List) {
      return (data['items'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  LookupPagedResult<Map<String, dynamic>> _extractPaged(
    dynamic responseData, {
    required int fallbackPage,
    required int fallbackLimit,
  }) {
    final items = _extractItems(responseData);
    final data = responseData is Map ? responseData['data'] : null;
    if (data is Map) {
      final total = (data['total'] as num?)?.toInt() ?? items.length;
      final page = (data['page'] as num?)?.toInt() ?? fallbackPage;
      final limit = (data['limit'] as num?)?.toInt() ?? fallbackLimit;
      return LookupPagedResult(
        items: items,
        total: total,
        page: page,
        limit: limit,
      );
    }
    return LookupPagedResult(
      items: items,
      total: items.length,
      page: fallbackPage,
      limit: fallbackLimit,
    );
  }

  Future<LookupPagedResult<Map<String, dynamic>>> searchMintaHargaPaged({
    String? search,
    String? custKode,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/minta-harga',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
          if (custKode != null && custKode.trim().isNotEmpty) 'custKode': custKode.trim(),
          'page': page,
          'limit': limit,
        },
      );
      return _extractPaged(
        response.data,
        fallbackPage: page,
        fallbackLimit: limit,
      );
    } catch (_) {
      return LookupPagedResult(items: const [], total: 0, page: page, limit: limit);
    }
  }

  Future<List<Map<String, dynamic>>> searchMintaHarga({
    String? search,
    String? custKode,
    int page = 1,
    int limit = 50,
  }) async {
    final res = await searchMintaHargaPaged(
      search: search,
      custKode: custKode,
      page: page,
      limit: limit,
    );
    return res.items;
  }

  Future<LookupPagedResult<Map<String, dynamic>>> searchPenawaranPaged({
    String? search,
    String? custKode,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/penawaran',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
          if (custKode != null && custKode.trim().isNotEmpty) 'custKode': custKode.trim(),
          'page': page,
          'limit': limit,
        },
      );
      return _extractPaged(
        response.data,
        fallbackPage: page,
        fallbackLimit: limit,
      );
    } catch (_) {
      return LookupPagedResult(items: const [], total: 0, page: page, limit: limit);
    }
  }

  Future<List<Map<String, dynamic>>> searchPenawaran({
    String? search,
    String? custKode,
    int page = 1,
    int limit = 50,
  }) async {
    final res = await searchPenawaranPaged(
      search: search,
      custKode: custKode,
      page: page,
      limit: limit,
    );
    return res.items;
  }

  Future<List<Map<String, dynamic>>> getPenawaranDetail(String penawaranNomor) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/penawaran-detail',
        queryParameters: {'nomor': penawaranNomor.trim()},
      );
      return _extractItems(response.data);
    } catch (_) {
      return [];
    }
  }

  Future<LookupPagedResult<Map<String, dynamic>>> searchSjMemoPaged({
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/sj-memo',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
          'page': page,
          'limit': limit,
        },
      );
      return _extractPaged(
        response.data,
        fallbackPage: page,
        fallbackLimit: limit,
      );
    } catch (_) {
      return LookupPagedResult(items: const [], total: 0, page: page, limit: limit);
    }
  }

  Future<List<Map<String, dynamic>>> getSjMemoMapList(String nomorSj) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/sj-memo-map-list',
        queryParameters: {'nomor': nomorSj.trim()},
      );
      return _extractItems(response.data);
    } catch (_) {
      return [];
    }
  }

  Future<List<String>> findSjMemoByMap(String nomorMap) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/sj-memo-by-map',
        queryParameters: {'nomor': nomorMap.trim()},
      );
      final items = _extractItems(response.data);
      return items
          .map((e) => e['nomor']?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> searchMapGarmen({
    String? search,
    String? cusKode,
    String? perushKode,
    String? divisi,
    bool includeClosed = false,
  }) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/map-garmen',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
          if (cusKode != null && cusKode.trim().isNotEmpty) 'cusKode': cusKode.trim(),
          if (perushKode != null && perushKode.trim().isNotEmpty) 'perushKode': perushKode.trim(),
          if (divisi != null && divisi.trim().isNotEmpty) 'divisi': divisi.trim(),
          'includeClosed': includeClosed ? 'true' : 'false',
        },
      );
      return _extractItems(response.data);
    } catch (_) {
      return [];
    }
  }

  Future<LookupPagedResult<Map<String, dynamic>>> searchSpkPaged({
    String? search,
    int page = 1,
    int limit = 20,
    String filterMode = 'all',
    String? cusKode,
    String? perushKode,
    String? divisi,
  }) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/spk',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
          'page': page,
          'limit': limit,
          'filterMode': filterMode,
          if (cusKode != null && cusKode.trim().isNotEmpty) 'cusKode': cusKode.trim(),
          if (perushKode != null && perushKode.trim().isNotEmpty) 'perushKode': perushKode.trim(),
          if (divisi != null && divisi.trim().isNotEmpty) 'divisi': divisi.trim(),
        },
      );
      return _extractPaged(
        response.data,
        fallbackPage: page,
        fallbackLimit: limit,
      );
    } catch (_) {
      return LookupPagedResult(items: const [], total: 0, page: page, limit: limit);
    }
  }

  Future<List<Map<String, dynamic>>> searchSpk({
    String? search,
    int page = 1,
    int limit = 50,
    String filterMode = 'all',
    String? cusKode,
    String? perushKode,
    String? divisi,
  }) async {
    final res = await searchSpkPaged(
      search: search,
      page: page,
      limit: limit,
      filterMode: filterMode,
      cusKode: cusKode,
      perushKode: perushKode,
      divisi: divisi,
    );
    return res.items;
  }

  Future<LookupPagedResult<Map<String, dynamic>>> getHistoryAlokasiPaged({
    required String cusKode,
    int page = 1,
    int limit = 20,
  }) async {
    if (cusKode.trim().isEmpty) {
      return LookupPagedResult(items: const [], total: 0, page: page, limit: limit);
    }
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/history-alokasi',
        queryParameters: {
          'cusKode': cusKode.trim(),
          'page': page,
          'limit': limit,
        },
      );
      return _extractPaged(
        response.data,
        fallbackPage: page,
        fallbackLimit: limit,
      );
    } catch (_) {
      return LookupPagedResult(items: const [], total: 0, page: page, limit: limit);
    }
  }

  Future<List<Map<String, dynamic>>> getHistoryAlokasi({
    required String cusKode,
    int page = 1,
    int limit = 20,
  }) async {
    final res = await getHistoryAlokasiPaged(
      cusKode: cusKode,
      page: page,
      limit: limit,
    );
    return res.items;
  }

  Future<LookupPagedResult<Map<String, dynamic>>> searchInvDcPaged({
    String? search,
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/inv-dc',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
          'page': page,
          'limit': limit,
        },
      );
      return _extractPaged(
        response.data,
        fallbackPage: page,
        fallbackLimit: limit,
      );
    } catch (_) {
      return LookupPagedResult(items: const [], total: 0, page: page, limit: limit);
    }
  }

  Future<LookupPagedResult<Map<String, dynamic>>> searchSoKaosanPaged({
    String? search,
    String? joKode,
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/so-kaosan',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
          if (joKode != null && joKode.trim().isNotEmpty) 'joKode': joKode.trim(),
          'page': page,
          'limit': limit,
        },
      );
      return _extractPaged(
        response.data,
        fallbackPage: page,
        fallbackLimit: limit,
      );
    } catch (_) {
      return LookupPagedResult(items: const [], total: 0, page: page, limit: limit);
    }
  }

  Future<LookupPagedResult<Map<String, dynamic>>> searchSetoranPembayaranPaged({
    required String custKode,
    String tipe = 'ALL',
    String? search,
    int page = 1,
    int limit = 50,
  }) async {
    if (custKode.trim().isEmpty) {
      return LookupPagedResult(items: const [], total: 0, page: page, limit: limit);
    }
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/setoran-pembayaran',
        queryParameters: {
          'cus_kode': custKode.trim(),
          'tipe': tipe,
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
          'page': page,
          'limit': limit,
        },
      );
      return _extractPaged(
        response.data,
        fallbackPage: page,
        fallbackLimit: limit,
      );
    } catch (_) {
      return LookupPagedResult(items: const [], total: 0, page: page, limit: limit);
    }
  }

  static const List<String> defaultKepentinganSpk = [
    'TOP URGENT',
    'URGENT',
    'STANDART',
    'REGULER',
  ];

  static String normalizeKepentingan(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return 'STANDART';
    final upper = trimmed.toUpperCase();
    if (upper == 'NORMAL' || upper == 'STANDAR' || upper == 'STANDARD') {
      return 'STANDART';
    }
    for (final opt in defaultKepentinganSpk) {
      if (opt.toUpperCase() == upper) return opt;
    }
    return trimmed;
  }

  Future<List<String>> getKepentinganSpk() async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/kepentingan-spk',
      );
      final data = response.data is Map ? response.data['data'] : response.data;
      if (data is List) {
        final list = data
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (list.isNotEmpty) return list;
      }
    } catch (_) {}
    return List<String>.from(defaultKepentinganSpk);
  }

  Future<List<Map<String, dynamic>>> getKetPo() async {
    try {
      final response = await _api.dio.get('${ApiConfig.lookups}/ket-po');
      return _extractItems(response.data);
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, String>>> getSales({String? search}) async {
    try {
      final response = await _api.dio.get('${ApiConfig.lookups}/sales');
      final items = _extractItems(response.data);
      final q = search?.trim().toLowerCase() ?? '';
      return items
          .map((e) => {
                'kode': e['sal_kode']?.toString() ?? e['kode']?.toString() ?? '',
                'nama': e['sal_nama']?.toString() ?? e['nama']?.toString() ?? '',
                'alamat': e['sal_alamat']?.toString() ?? '',
              })
          .where((e) {
            if (q.isEmpty) return true;
            return e['kode']!.toLowerCase().contains(q) ||
                e['nama']!.toLowerCase().contains(q);
          })
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, String>>> getPerusahaan({String? search}) async {
    try {
      final response = await _api.dio.get('${ApiConfig.lookups}/perusahaan');
      final items = _extractItems(response.data);
      final q = search?.trim().toLowerCase() ?? '';
      return items
          .map((e) => {
                'kode': e['perush_kode']?.toString() ?? e['kode']?.toString() ?? '',
                'nama': e['perush_nama']?.toString() ?? e['nama']?.toString() ?? '',
                'alamat': e['perush_alamat']?.toString() ?? '',
              })
          .where((e) {
            if (q.isEmpty) return true;
            return e['kode']!.toLowerCase().contains(q) ||
                e['nama']!.toLowerCase().contains(q);
          })
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<LookupPagedResult<CustomerModel>> searchCustomerPaged({
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/customer',
        queryParameters: {
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
          'page': page,
          'limit': limit,
        },
      );
      final paged = _extractPaged(
        response.data,
        fallbackPage: page,
        fallbackLimit: limit,
      );
      return LookupPagedResult(
        items: paged.items.map((e) => CustomerModel.fromJson(e)).toList(),
        total: paged.total,
        page: paged.page,
        limit: paged.limit,
      );
    } catch (_) {
      return LookupPagedResult(items: const [], total: 0, page: page, limit: limit);
    }
  }

  Future<List<CustomerModel>> searchCustomer({
    String? search,
    int page = 1,
    int limit = 50,
  }) async {
    final res = await searchCustomerPaged(
      search: search,
      page: page,
      limit: limit,
    );
    return res.items;
  }
}
