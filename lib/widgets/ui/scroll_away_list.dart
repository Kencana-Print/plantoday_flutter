import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Halaman daftar dengan baris judul yang tetap di tempat, filter yang ikut
/// tergulir, dan tombol "Naik ke Atas" setelah pengguna menggulir cukup jauh.
class ScrollAwayList extends StatefulWidget {
  /// Baris judul (kembali, nama menu, muat ulang) yang selalu terlihat.
  final Widget pinned;

  /// Pencarian dan filter di atas daftar, ikut tergulir.
  final List<Widget> header;
  final bool isLoading;
  final bool isEmpty;
  final String emptyText;

  /// Jika terisi, pesan gagal muat tampil menggantikan daftar.
  final String? error;
  final Future<void> Function() onRefresh;

  /// Sliver berisi data, dipakai jika tidak sedang memuat dan tidak kosong.
  final Widget sliver;

  const ScrollAwayList({
    super.key,
    required this.pinned,
    required this.header,
    required this.isLoading,
    required this.isEmpty,
    required this.emptyText,
    required this.onRefresh,
    required this.sliver,
    this.error,
  });

  /// Jarak gulir sebelum tombol muncul, kira-kira beberapa kali geser.
  static const double showButtonAfter = 600;

  @override
  State<ScrollAwayList> createState() => _ScrollAwayListState();
}

class _ScrollAwayListState extends State<ScrollAwayList> {
  final _controller = ScrollController();
  bool _showButton = false;

  /// Isi sudah bergulir ke bawah baris judul.
  bool _scrolled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _update(ScrollMetrics metrics) {
    final show = metrics.pixels > ScrollAwayList.showButtonAfter;
    final scrolled = metrics.pixels > 0;
    if (show != _showButton || scrolled != _scrolled) {
      setState(() {
        _showButton = show;
        _scrolled = scrolled;
      });
    }
  }

  void _scrollToTop() {
    _controller.animateTo(
      0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  Widget _buildContent() {
    if (widget.isLoading) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
      );
    }
    final error = widget.error;
    if (error != null) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 40,
                color: AppColors.muted,
              ),
              const SizedBox(height: 10),
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => widget.onRefresh(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (widget.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Text(
              widget.emptyText,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }
    // Ruang bawah agar kartu terakhir tidak tertutup tombol.
    return SliverPadding(
      padding: const EdgeInsets.only(bottom: 72),
      sliver: widget.sliver,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: widget.pinned,
        ),
        // Garis tipis muncul saat isi bergulir di bawah judul.
        AnimatedOpacity(
          opacity: _scrolled ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          child: const Divider(height: 1, color: AppColors.border),
        ),
        Expanded(child: _buildScrollArea()),
      ],
    );
  }

  Widget _buildScrollArea() {
    // depth 0 menyaring gulir bersarang, misalnya deretan chip filter.
    return Stack(
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (n) {
            if (n.depth == 0) _update(n.metrics);
            return false;
          },
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (n) {
              if (n.depth == 0) _update(n.metrics);
              return false;
            },
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: widget.onRefresh,
              child: CustomScrollView(
                controller: _controller,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: Column(children: widget.header)),
                  _buildContent(),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 16,
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              // Muncul naik dari bawah sambil memudar, hilang sebaliknya.
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 0.8),
                    end: Offset.zero,
                  ).animate(animation),
                  child: ScaleTransition(
                    scale: Tween(begin: 0.9, end: 1.0).animate(animation),
                    child: child,
                  ),
                ),
              ),
              child: _showButton
                  ? _ScrollTopButton(onTap: _scrollToTop)
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}

class _ScrollTopButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ScrollTopButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(99));

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        // Glow biru yang lebar, ditambah bayangan tipis agar tetap terangkat.
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 20,
            spreadRadius: 1,
          ),
          const BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.08),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: AppColors.primary.withValues(alpha: 0.18)),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.arrow_upward_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                SizedBox(width: 8),
                Text(
                  'Naik ke Atas',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
