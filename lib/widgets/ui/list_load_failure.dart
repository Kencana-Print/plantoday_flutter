import 'package:flutter/material.dart';
import '../../core/network/load_failure.dart';
import '../../core/utils/app_toast.dart';

/// Penanganan gagal muat untuk halaman daftar.
mixin ListLoadFailure<W extends StatefulWidget> on State<W> {
  /// Terisi jika daftar tidak bisa ditampilkan karena gagal dimuat.
  String? loadError;

  /// [keepData] untuk muat ulang dengan filter yang sama: data lama tetap
  /// tampil dan cukup diberi tahu. Selain itu data lama dibuang lewat [clear],
  /// supaya tidak terbaca sebagai hasil filter yang baru.
  void showLoadFailure(
    Object error, {
    required bool keepData,
    required VoidCallback clear,
  }) {
    final message = LoadFailure.from(error).message;
    if (keepData) {
      AppToast.error(context, message);
      return;
    }
    setState(() {
      clear();
      loadError = message;
    });
  }
}
