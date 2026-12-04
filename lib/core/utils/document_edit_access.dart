import '../../models/map_model.dart';
import '../../models/sales_order_model.dart';
import '../../models/user_model.dart';

/// Alasan dokumen terkunci untuk diedit. Null berarti tidak terkunci.
///
/// Mengikuti validasi simpan di backend. Persetujuan perubahan diajukan lewat
/// MANKSI; aplikasi hanya membaca hasilnya.
String? editLockReason({
  required String statusEdit,
  required bool isClosed,
  bool isTutupBuku = false,
  bool hasSpkPpic = false,
  bool isSpkPpicClosed = false,
  bool hasApprovedUbah = false,
  bool isKaosanApprovedCmo = false,
  bool isLegacy = false,
}) {
  final status = statusEdit.trim().toUpperCase();
  if (isLegacy) return 'Data legacy hanya bisa dilihat.';
  if (isKaosanApprovedCmo) {
    return 'SO Kaosan yang sudah di-approve CMO hanya bisa diubah CMO lewat MANKSI.';
  }
  if (status == 'WAIT') return 'Pengajuan perubahan masih menunggu persetujuan.';
  if (status == 'TOLAK') return 'Pengajuan perubahan ditolak.';
  if (hasSpkPpic && !isSpkPpicClosed) {
    return 'SPK PPIC masih open. Minta PPIC close terlebih dahulu.';
  }
  if (hasSpkPpic && !hasApprovedUbah) {
    return 'SPK PPIC sudah di-close. Perlu persetujuan perubahan data di MANKSI.';
  }
  if (isTutupBuku) {
    return 'Periode sudah tutup buku. Perlu persetujuan perubahan di MANKSI.';
  }
  if (isClosed && status != 'ACC') return 'Transaksi sudah di-close.';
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
          (creator == salesKode ||
              creator == norm(user.nama) ||
              creator == '${user.id}'));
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
    isKaosanApprovedCmo: d.divisi.startsWith('3') && d.isCmoApproved,
    isLegacy: d.isLegacy,
  );
}
