import 'package:flutter/material.dart';

/// Gambar contoh dicocokkan lewat nama item di master `tmintaharga_tambahan`.
/// Nama diubah atau item baru tanpa file PNG tampil sebagai ikon kosong.
String aksesorisAssetPath(String ket) {
  final slug = ket
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
  return 'assets/accesories/$slug.png';
}

/// Gambar kecil aksesoris; ketuk untuk memperbesar.
class AksesorisThumbnail extends StatelessWidget {
  final String ket;

  const AksesorisThumbnail({super.key, required this.ket});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 56,
      child: Image.asset(
        aksesorisAssetPath(ket),
        errorBuilder: (_, _, _) => const Icon(
          Icons.image_not_supported_outlined,
          color: Color(0xFFCBD5E1),
        ),
        frameBuilder: (context, child, frame, _) => Tooltip(
          message: 'Perbesar gambar $ket',
          child: InkWell(
            onTap: frame == null ? null : () => _perbesar(context),
            child: child,
          ),
        ),
      ),
    );
  }

  void _perbesar(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ket,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                AspectRatio(
                  aspectRatio: 1,
                  child: Image.asset(aksesorisAssetPath(ket)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
