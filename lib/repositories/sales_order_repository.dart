import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../core/network/api_client.dart';
import '../models/map_model.dart';
import '../models/mutation_result.dart';
import '../models/sales_order_model.dart';
import '../providers/auth_provider.dart';

final salesOrderRepositoryProvider = Provider<SalesOrderRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  return SalesOrderRepository(api);
});

class SalesOrderRepository {
  final ApiClient _api;

  SalesOrderRepository(this._api);

  Future<List<SalesOrderListItem>> getBrowseList({
    String? startDate,
    String? endDate,
    String? workshop,
    String? divisi,
    String? customer,
    String? search,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (startDate != null && startDate.isNotEmpty) {
        queryParams['startDate'] = startDate;
      }
      if (endDate != null && endDate.isNotEmpty) {
        queryParams['endDate'] = endDate;
      }
      if (workshop != null && workshop != 'ALL' && workshop.isNotEmpty) {
        queryParams['workshop'] = workshop;
      }
      if (divisi != null && divisi != 'ALL' && divisi.isNotEmpty) {
        queryParams['divisi'] = divisi;
      }
      if (customer != null && customer.isNotEmpty) {
        queryParams['customer'] = customer;
      }
      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }

      final response = await _api.dio.get(
        ApiConfig.salesOrder,
        queryParameters: queryParams,
      );

      final data = response.data;
      if (data != null && data['data'] is List) {
        return (data['data'] as List)
            .map((item) => SalesOrderListItem.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<SalesOrderDetailData?> getDetail(String nomor) async {
    final encoded = Uri.encodeComponent(nomor);
    Response response;
    try {
      response = await _api.dio.get('${ApiConfig.salesOrder}/$encoded');
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        try {
          response = await _api.dio.get('${ApiConfig.salesOrder}/detail/$encoded');
        } on DioException catch (e2) {
          if (e2.response?.statusCode == 404) return null;
          rethrow;
        }
      } else {
        rethrow;
      }
    }
    final data = response.data;
    if (data != null && data['data'] is Map) {
      return SalesOrderDetailData.fromJson(
        Map<String, dynamic>.from(data['data'] as Map),
      );
    }
    return null;
  }

  Future<List<Map<String, String>>> getDivisiList() async {
    try {
      final response = await _api.dio.get('${ApiConfig.lookups}/divisi');
      final data = response.data;
      if (data != null && data['data'] is List) {
        return (data['data'] as List).map((e) {
          return {
            'kode': e['kode']?.toString() ?? '',
            'nama': e['nama']?.toString() ?? '',
          };
        }).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, String>>> getJenisOrderList(String divisi) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.lookups}/jenis-order',
        queryParameters: {'divisi': divisi},
      );
      final data = response.data;
      final rawList = data != null
          ? (data['data'] is List
              ? data['data'] as List
              : (data['data'] is Map && data['data']['items'] is List
                  ? data['data']['items'] as List
                  : []))
          : [];
      return rawList.map((e) {
        return {
          'kode': e['jo_kode']?.toString() ?? e['kode']?.toString() ?? '',
          'nama': e['jo_nama']?.toString() ?? e['nama']?.toString() ?? '',
        };
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, String>>> getPabrikList() async {
    try {
      final response = await _api.dio.get('${ApiConfig.lookups}/cabang-pabrik');
      final data = response.data;
      if (data != null && data['data'] is List) {
        return (data['data'] as List).map((e) {
          return {
            'kode': e['Kode']?.toString() ?? e['kode']?.toString() ?? '',
            'nama': e['Nama']?.toString() ?? e['nama']?.toString() ?? '',
          };
        }).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getDatelineLimits({
    required String divisi,
    required String joKode,
    required String kepentingan,
  }) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.salesOrder}/lookups/dateline-limits',
        queryParameters: {
          'divisi': divisi,
          'joKode': joKode,
          'kepentingan': kepentingan,
        },
      );
      final data = response.data;
      if (data != null && data['data'] is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>;
      }
      return {'minHari': 0, 'maxHari': 0, 'isKebal': false};
    } catch (_) {
      return {'minHari': 0, 'maxHari': 0, 'isKebal': false};
    }
  }

  Future<bool> checkHakTopUrgent({
    required String cusKode,
    required String divisi,
  }) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.salesOrder}/lookups/top-urgent',
        queryParameters: {'cusKode': cusKode, 'divisi': divisi},
      );
      return response.data?['berhak'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<MapSpkInformasi> getSpkInformasi(String divisi) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.salesOrder}/lookups/spk-informasi/$divisi',
      );
      final data = response.data;
      if (data != null && data['data'] is Map) {
        return MapSpkInformasi.fromJson(
          Map<String, dynamic>.from(data['data'] as Map),
        );
      }
      return const MapSpkInformasi();
    } catch (_) {
      return const MapSpkInformasi();
    }
  }

  Future<List<SalesOrderSizeItem>> getInitSizes() async {
    try {
      final response = await _api.dio.get('${ApiConfig.salesOrder}/lookups/init-sizes');
      final data = response.data;
      if (data != null && data['data'] is List) {
        return SalesOrderSizeItem.deduplicate(
          (data['data'] as List).map(
            (s) => SalesOrderSizeItem.fromJson(s as Map<String, dynamic>),
          ),
        );
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<List<SalesOrderSizeItem>> getStandarUkuran(String joKode, [String varian = 'STANDAR']) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.salesOrder}/lookups/standar-ukuran',
        queryParameters: {'joKode': joKode, 'varian': varian},
      );
      final data = response.data;
      if (data != null && data['data'] is List) {
        return SalesOrderSizeItem.deduplicate(
          (data['data'] as List).map(
            (s) => SalesOrderSizeItem.fromJson(s as Map<String, dynamic>),
          ),
        );
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<List<SalesOrderKomponenItem>> getKomponenMaster() async {
    try {
      final response = await _api.dio.get('${ApiConfig.salesOrder}/lookups/komponen-master');
      final data = response.data;
      if (data != null && data['data'] is List) {
        return (data['data'] as List)
            .map((k) => SalesOrderKomponenItem.fromJson(k as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>?> getMemoDetail(String nomor) async {
    try {
      final encoded = Uri.encodeComponent(nomor);
      final response = await _api.dio.get('${ApiConfig.salesOrder}/memo-detail/$encoded');
      final data = response.data;
      if (data != null && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> getRepeatDetail(String nomor) async {
    try {
      final encoded = Uri.encodeComponent(nomor);
      final response = await _api.dio.get('${ApiConfig.salesOrder}/repeat-detail/$encoded');
      final data = response.data;
      if (data != null && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> validateField(String type, String value, [String extra = '']) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.salesOrder}/validate',
        queryParameters: {'type': type, 'value': value, 'extra': extra},
      );
      return (response.data as Map<String, dynamic>?) ?? {'valid': true};
    } on DioException catch (e) {
      return {'valid': false, 'message': e.response?.data?['message']?.toString() ?? e.message};
    } catch (e) {
      return {'valid': false, 'message': e.toString()};
    }
  }

  Future<MutationResult> save(Map<String, dynamic> payload) async {
    try {
      final response = await _api.dio.post(
        '${ApiConfig.salesOrder}/save',
        data: payload,
      );
      final data = response.data;
      if (data != null && data['success'] == true) {
        final nomor = data['data']?['nomor']?.toString() ?? payload['header']?['spk_nomor']?.toString() ?? '';
        return MutationResult.success(
          message: data['message']?.toString() ?? 'Sales Order berhasil disimpan.',
          nomor: nomor,
        );
      }
      return MutationResult.failure(
        message: data?['message']?.toString() ?? 'Gagal menyimpan Sales Order.',
      );
    } on DioException catch (e) {
      final msg = e.response?.data?['message']?.toString() ?? e.message ?? 'Terjadi kesalahan server.';
      return MutationResult.failure(message: msg);
    } catch (e) {
      return MutationResult.failure(message: e.toString());
    }
  }

  Future<MutationResult> uploadAttachment({
    required List<int> bytes,
    required String filename,
    required String spkNomor,
    required String cabang,
    String type = 'MAIN',
  }) async {
    try {
      final formData = FormData.fromMap({
        'gambar': MultipartFile.fromBytes(bytes, filename: filename),
        'spkNomor': spkNomor,
        'cabang': cabang,
        'type': type,
      });

      final response = await _api.dio.post(
        '${ApiConfig.salesOrder}/upload-gambar',
        data: formData,
      );

      final data = response.data;
      if (data != null && data['success'] == true) {
        return MutationResult.success(
          message: data['message']?.toString() ?? 'Gambar berhasil diupload.',
          nomor: data['filename']?.toString(),
        );
      }
      return MutationResult.failure(
        message: data?['message']?.toString() ?? 'Gagal mengunggah gambar.',
      );
    } on DioException catch (e) {
      return MutationResult.failure(
        message:
            e.response?.data?['message']?.toString() ??
            'Gagal mengunggah gambar.',
      );
    } catch (e) {
      return MutationResult.failure(message: e.toString());
    }
  }

  Future<MutationResult> toggleClose(String nomor, {required bool isClose, String alasan = ''}) async {
    try {
      final encoded = Uri.encodeComponent(nomor);
      final response = await _api.dio.put(
        '${ApiConfig.salesOrder}/$encoded/close',
        data: {'isClose': isClose ? 'Y' : 'N', 'alasan': alasan},
      );
      final data = response.data;
      if (data != null && data['success'] == true) {
        return MutationResult.success(message: data['message']?.toString() ?? 'Status berhasil diubah.');
      }
      return MutationResult.failure(message: data?['message']?.toString() ?? 'Gagal mengubah status.');
    } on DioException catch (e) {
      return MutationResult.failure(
        message: e.response?.data?['message']?.toString() ?? 'Gagal mengubah status.',
      );
    } catch (e) {
      return MutationResult.failure(message: e.toString());
    }
  }

  Future<MutationResult> requestPin(String nomor, String alasan) async {
    try {
      final encoded = Uri.encodeComponent(nomor);
      final response = await _api.dio.post(
        '${ApiConfig.salesOrder}/$encoded/request-pin',
        data: {'alasan': alasan},
      );
      final data = response.data;
      if (data != null && data['success'] == true) {
        return MutationResult.success(message: data['message']?.toString() ?? 'Pengajuan PIN berhasil dikirim.');
      }
      return MutationResult.failure(message: data?['message']?.toString() ?? 'Gagal mengajukan PIN.');
    } on DioException catch (e) {
      return MutationResult.failure(
        message: e.response?.data?['message']?.toString() ?? 'Gagal mengajukan PIN.',
      );
    } catch (e) {
      return MutationResult.failure(message: e.toString());
    }
  }
}
