import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plantoday_flutter/core/network/api_client.dart';
import 'package:plantoday_flutter/core/network/load_failure.dart';
import 'package:plantoday_flutter/repositories/permintaan_harga_repository.dart';

void main() {
  setUpAll(
    () => dotenv.testLoad(mergeWith: {'API_BASE_URL': 'http://localhost'}),
  );

  test('lookup Garmen yang gagal tidak menyamar jadi daftar kosong', () async {
    final api = ApiClient();
    api.dio.interceptors
      ..clear()
      ..add(
        InterceptorsWrapper(
          onRequest: (o, h) => h.reject(DioException(requestOptions: o)),
        ),
      );
    final repo = PermintaanHargaRepository(api);

    await expectLater(repo.getJenisKainLookup(), throwsA(isA<LoadFailure>()));
    await expectLater(repo.getTambahanLookup(), throwsA(isA<LoadFailure>()));
    await expectLater(repo.getCetakLookup(), throwsA(isA<LoadFailure>()));
  });
}
