import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Gambar dari server dengan keterangan memuat, gagal, dan tombol Coba Lagi.
///
/// [missingBuilder] dipakai bila foto memang tidak ada (URL kosong atau 404).
/// Kegagalan lain selalu menawarkan Coba Lagi.
/// [overlay] hanya dipasang setelah foto tampil, supaya tidak menutupi tombol.
class WebSafeNetworkImage extends StatefulWidget {
  final String imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final WidgetBuilder? missingBuilder;
  final Widget? overlay;

  const WebSafeNetworkImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.missingBuilder,
    this.overlay,
  });

  static bool isMissing(Object error) =>
      error is NetworkImageLoadException && error.statusCode == 404;

  @override
  State<WebSafeNetworkImage> createState() => _WebSafeNetworkImageState();
}

class _WebSafeNetworkImageState extends State<WebSafeNetworkImage> {
  int _attempt = 0;

  // Beda origin di web bisa kena CORS, jadi boleh jatuh ke <img>. Satu origin
  // tidak, supaya kode 404 tetap terbaca.
  WebHtmlElementStrategy get _webStrategy {
    final uri = Uri.base.resolve(widget.imageUrl);
    return kIsWeb && uri.origin != Uri.base.origin
        ? WebHtmlElementStrategy.fallback
        : WebHtmlElementStrategy.never;
  }

  Future<void> _retry() async {
    await NetworkImage(widget.imageUrl).evict();
    if (mounted) setState(() => _attempt++);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imageUrl.trim().isEmpty) return _missing(context);

    return Image.network(
      widget.imageUrl,
      key: ValueKey('${widget.imageUrl}#$_attempt'),
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      webHtmlElementStrategy: _webStrategy,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (frame == null && !wasSynchronouslyLoaded) {
          return _status(const [
            SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
            SizedBox(height: 8),
            Text('Memuat foto...', style: _textStyle),
          ]);
        }
        final overlay = widget.overlay;
        if (overlay == null) return child;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            child,
            Positioned.fill(child: overlay),
          ],
        );
      },
      errorBuilder: (context, error, _) {
        if (WebSafeNetworkImage.isMissing(error)) return _missing(context);
        return _status([
          const Icon(
            Icons.broken_image_outlined,
            size: 28,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(height: 4),
          const Text('Gagal memuat foto', style: _textStyle),
          TextButton.icon(
            onPressed: _retry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Coba Lagi'),
          ),
        ]);
      },
    );
  }

  static const _textStyle = TextStyle(fontSize: 11, color: Color(0xFF64748B));

  Widget _missing(BuildContext context) =>
      widget.missingBuilder?.call(context) ??
      _status(const [Text('Tidak ada foto', style: _textStyle)]);

  Widget _status(List<Widget> children) {
    return Container(
      width: widget.width ?? double.infinity,
      height: widget.height ?? 160,
      color: const Color(0xFFF1F5F9),
      alignment: Alignment.center,
      // Kotak pratinjau ada yang pendek; perkecil daripada meluap.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}
