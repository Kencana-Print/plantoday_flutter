import '../../models/map_model.dart';
import '../../models/sales_order_model.dart';
import '../../models/user_model.dart';

/// Alasan dokumen terkunci untuk diedit. Null berarti tidak terkunci.
///
/// Mengikuti validasi simpan di form MAP/SO dan backend. PIN 5 yang sudah ACC
/// membuka kunci, kecuali SPK PPIC turunannya masih open.
String? editLockReason({
  required String statusEdit,
  required bool isClosed,
  bool isTutupBuku = false,
  bool hasSpkPpic = false,
  bool isSpkPpicClosed = false,
  bool hasApprovedUbah = false,
}) {
  final status = statusEdit.trim().toUpperCase();
  if (status == 'WAIT') return 'Pengajuan PIN 5 masih menunggu persetujuan.';
  if (status == 'TOLAK') return 'Pengajuan PIN 5 ditolak.';
  if (hasSpkPpic && !isSpkPpicClosed) {
    return 'SPK PPIC masih open. Minta PPIC close terlebih dahulu.';
  }
  if (status == 'ACC') return null;
  if (isClosed) return 'Transaksi sudah di-close.';
  if (isTutupBuku) return 'Periode sudah tutup buku. Ajukan PIN 5 dahulu.';
  if (hasSpkPpic && !hasApprovedUbah) {
    return 'SPK PPIC sudah di-close. Ajukan PIN 5 dahulu.';
  }
  return null;
}

bool _isOwner(UserModel? user, String docSalesKode, String docUserCreate) {
  if (user == null) return false;
  if (user.isManager) return true;

  String norm(String? v) => (v ?? '').trim().toUpperCase();
  final salesKode = norm(user.salesKode ?? user.salKode ?? user.kodeSales);
  final creator = norm(docUserCreate);
  return (salesKode.isNotEmpty && salesKode == norm(docSalesKode)) ||
      (creator.isNotEmpty &&
          (creator == salesKode || creator == norm(user.nama)));
}

String? mapEditBlockReason(UserModel? user, MapDetailData d) {
  if (!_isOwner(user, d.salKode, d.userCreate)) {
    return 'MAP ini milik sales lain.';
  }
  return editLockReason(
    statusEdit: d.statusEdit,
    isClosed: d.isClosed,
    isTutupBuku: d.isTutupBuku,
  );
}

String? soEditBlockReason(UserModel? user, SalesOrderDetailData d) {
  if (!_isOwner(user, d.salKode, d.userCreate)) {
    return 'SO ini milik sales lain.';
  }
  return editLockReason(
    statusEdit: d.statusEdit,
    isClosed: d.isClosed,
    isTutupBuku: d.isTutupBuku,
    hasSpkPpic: d.hasSpkPpic,
    isSpkPpicClosed: d.isSpkPpicClosed,
    hasApprovedUbah: d.hasApprovedUbah,
  );
}
