/// Menyusun teks keterangan Permintaan Harga MMT untuk opsi selongsong.
///
/// Penanda otomatis lama (`Plus Selongsong ...`) dihapus lebih dulu supaya
/// saat centang diubah tidak menumpuk, lalu penanda baru ditambahkan sesuai
/// pilihan:
/// - Vertikal saja   -> `Plus Selongsong Vertikal`
/// - Horizontal saja -> `Plus Selongsong Horizontal`
/// - Keduanya        -> `Plus Selongsong Vertikal & Horizontal`
String buildSelongsongKeterangan(
  String current, {
  required bool vert,
  required bool horiz,
}) {
  var base = current.replaceAll(
    RegExp(r',?\s*Plus Selongsong[^,;]*', caseSensitive: false),
    '',
  );
  base = base.replaceAll(RegExp(r'^[,;\s]+|[,;\s]+$'), '').trim();

  String? token;
  if (vert && horiz) {
    token = 'Plus Selongsong Vertikal & Horizontal';
  } else if (vert) {
    token = 'Plus Selongsong Vertikal';
  } else if (horiz) {
    token = 'Plus Selongsong Horizontal';
  }

  if (token == null) return base;
  return base.isEmpty ? token : '$base, $token';
}
