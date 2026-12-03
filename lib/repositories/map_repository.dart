import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../core/network/api_client.dart';
import '../models/map_model.dart';
import '../models/mutation_result.dart';
import '../providers/auth_provider.dart';

final mapRepositoryProvider = Provider<MapRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  return MapRepository(api);
});

class MapRepository {
  final ApiClient _api;

  MapRepository(this._api);

  Future<List<MapListItem>> getBrowseList({
    String? startDate,
    String? endDate,
    String? cabang,
    String? divisi,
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
      if (cabang != null && cabang != 'ALL' && cabang.isNotEmpty) {
        queryParams['cabang'] = cabang;
      }
      if (divisi != null && divisi != 'ALL' && divisi.isNotEmpty) {
        queryParams['divisi'] = divisi;
      }
      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }

      final response = await _api.dio.get(
        ApiConfig.map,
        queryParameters: queryParams,
      );

      final data = response.data;
      if (data != null && data['data'] is List) {
        return (data['data'] as List)
            .map((item) => MapListItem.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<MapDetailData?> getDetail(String nomor) async {
    try {
      final encoded = Uri.encodeComponent(nomor);
      Response response;
      try {
        response = await _api.dio.get('${ApiConfig.map}/$encoded');
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) {
          response = await _api.dio.get('${ApiConfig.map}/detail/$encoded');
        } else {
          rethrow;
        }
      }
      final data = response.data;
      if (data != null && data['data'] != null) {
        return MapDetailData.fromJson(data['data'] as Map<String, dynamic>);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> getPrintData(String nomor) async {
    try {
      final encoded = Uri.encodeComponent(nomor);
      final response = await _api.dio.get('${ApiConfig.map}/print/$encoded');
      final data = response.data;
      if (data != null && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> getInitGrids() async {
    try {
      final response = await _api.dio.get('${ApiConfig.map}/lookups/init-grids');
      final data = response.data;
      if (data != null && data['data'] != null) {
        final payload = data['data'];
        final sizesRaw = payload['sizes'] as List? ?? [];
        final kompRaw = payload['komponen'] as List? ?? [];
        return {
          'sizes': MapSizeItem.deduplicate(
            sizesRaw.map((s) => MapSizeItem.fromJson(s)),
          ),
          'komponen': kompRaw.map((k) => MapKomponenItem.fromJson(k)).toList(),
        };
      }
      return {'sizes': <MapSizeItem>[], 'komponen': <MapKomponenItem>[]};
    } catch (_) {
      return {'sizes': <MapSizeItem>[], 'komponen': <MapKomponenItem>[]};
    }
  }

  Future<MapSpkInformasi> getSpkInformasi(String divisi) async {
    try {
      final encoded = Uri.encodeComponent(divisi);
      final response = await _api.dio.get('${ApiConfig.map}/lookups/spk-informasi/$encoded');
      final data = response.data;
      if (data != null && data['data'] != null) {
        return MapSpkInformasi.fromJson(data['data']);
      }
      return const MapSpkInformasi();
    } catch (_) {
      return const MapSpkInformasi();
    }
  }

  Future<List<MapDuplikatItem>> checkDuplikatNama({
    required String nama,
    required String divisi,
    required String cusKode,
    String excludeNomor = '',
  }) async {
    try {
      final response = await _api.dio.get(
        '${ApiConfig.map}/lookups/check-duplikat',
        queryParameters: {
          'nama': nama,
          'divisi': divisi,
          'cusKode': cusKode,
          'excludeNomor': excludeNomor,
        },
      );
      final data = response.data;
      if (data != null && data['data'] is List) {
        return (data['data'] as List)
            .map((e) => MapDuplikatItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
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
            'alamat': e['Alamat']?.toString() ?? e['alamat']?.toString() ?? '',
          };
        }).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>?> loadMintaHarga(String nomor) async {
    try {
      final encoded = Uri.encodeComponent(nomor);
      final response = await _api.dio.get('${ApiConfig.map}/lookups/minta-harga/$encoded');
      final data = response.data;
      if (data != null && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<MutationResult> saveMap(Map<String, dynamic> payload) async {
    try {
      final response = await _api.dio.post(
        '${ApiConfig.map}/save',
        data: payload,
      );
      final data = response.data;
      if (data != null && data['success'] == true) {
        final nomor = data['nomor']?.toString() ?? '';
        return MutationResult.success(
          message: data['message']?.toString() ?? 'MAP berhasil disimpan.',
          nomor: nomor,
        );
      }
      return MutationResult.failure(
        message: data?['message']?.toString() ?? 'Gagal menyimpan MAP.',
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
    required String mapNomor,
    required String cabang,
    required String type, // 'MAIN' | 'PO' | 'ACC'
  }) async {
    try {
      final formData = FormData.fromMap({
        'gambar': MultipartFile.fromBytes(bytes, filename: filename),
        'mapNomor': mapNomor,
        'cabang': cabang,
        'type': type,
      });

      final response = await _api.dio.post(
        '${ApiConfig.map}/upload-gambar',
        data: formData,
      );

      final data = response.data;
      if (data != null && data['success'] == true) {
        return MutationResult.success(
          message: data['message']?.toString() ?? 'File berhasil diupload.',
          nomor: data['filename']?.toString(),
        );
      }
      return MutationResult.failure(
        message: data?['message']?.toString() ?? 'Gagal mengunggah lampiran.',
      );
    } on DioException catch (e) {
      return MutationResult.failure(
        message:
            e.response?.data?['message']?.toString() ??
            'Gagal mengunggah lampiran.',
      );
    } catch (e) {
      return MutationResult.failure(message: e.toString());
    }
  }

  Future<MutationResult> toggleClose(String nomor, String isClose) async {
    try {
      final encoded = Uri.encodeComponent(nomor);
      final response = await _api.dio.put(
        '${ApiConfig.map}/$encoded/close',
        data: {'isClose': isClose},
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

  Future<MutationResult> approveCmo(String nomor) async {
    try {
      final encoded = Uri.encodeComponent(nomor);
      final response = await _api.dio.put('${ApiConfig.map}/$encoded/approve');
      final data = response.data;
      if (data != null && data['success'] == true) {
        return MutationResult.success(message: data['message']?.toString() ?? 'Berhasil diapprove.');
      }
      return MutationResult.failure(message: data?['message']?.toString() ?? 'Gagal approve.');
    } on DioException catch (e) {
      return MutationResult.failure(
        message: e.response?.data?['message']?.toString() ?? 'Gagal approve.',
      );
    } catch (e) {
      return MutationResult.failure(message: e.toString());
    }
  }

  Future<MutationResult> batalApproveCmo(String nomor) async {
    try {
      final encoded = Uri.encodeComponent(nomor);
      final response = await _api.dio.put('${ApiConfig.map}/$encoded/batal-approve');
      final data = response.data;
      if (data != null && data['success'] == true) {
        return MutationResult.success(message: data['message']?.toString() ?? 'Approval dibatalkan.');
      }
      return MutationResult.failure(message: data?['message']?.toString() ?? 'Gagal membatalkan approval.');
    } on DioException catch (e) {
      return MutationResult.failure(
        message: e.response?.data?['message']?.toString() ?? 'Gagal membatalkan approval.',
      );
    } catch (e) {
      return MutationResult.failure(message: e.toString());
    }
  }

  Future<MutationResult> requestPin5(String nomor, String alasan) async {
    try {
      final encoded = Uri.encodeComponent(nomor);
      final response = await _api.dio.post(
        '${ApiConfig.map}/$encoded/pin5',
        data: {'alasan': alasan},
      );
      final data = response.data;
      if (data != null && data['success'] == true) {
        return MutationResult.success(message: data['message']?.toString() ?? 'Pengajuan PIN berhasil.');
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
