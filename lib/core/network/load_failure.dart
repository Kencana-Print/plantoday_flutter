import 'package:dio/dio.dart';

/// Pengambilan data gagal. Dibedakan dari hasil yang memang kosong.
class LoadFailure implements Exception {
  final String message;

  const LoadFailure(this.message);

  factory LoadFailure.from(Object error) {
    if (error is LoadFailure) return error;
    if (error is! DioException) {
      return const LoadFailure('Data dari server tidak dapat dibaca.');
    }
    final data = error.response?.data;
    final message = data is Map ? data['message']?.toString() : null;
    if (message != null && message.isNotEmpty) return LoadFailure(message);
    final status = error.response?.statusCode;
    return LoadFailure(
      status == null
          ? 'Tidak dapat terhubung ke server. Periksa koneksi Anda.'
          : 'Server gagal memuat data (kode $status).',
    );
  }

  @override
  String toString() => message;
}
