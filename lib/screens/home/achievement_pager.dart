import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../models/achievement_model.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Warna pencapaian, dipakai kartu bulan ini dan grafik tahunan.
Color achievementColor(double ach) => ach >= 80
    ? const Color(0xFF10B981)
    : ach >= 50
    ? const Color(0xFFF59E0B)
    : const Color(0xFFEF4444);

const _accent = Color(0xFF6366F1);

/// Panel dalam kartu beranda (sama dengan kotak Target/Realisasi).
BoxDecoration _panel({Color color = const Color(0xFFF8FAFC)}) => BoxDecoration(
  color: color,
  borderRadius: BorderRadius.circular(14),
  border: Border.all(color: const Color.fromRGBO(15, 23, 42, 0.06)),
);

/// Isi kartu achievement beranda: halaman "Bulan Ini" dan "Tahun Ini" yang
/// bisa digeser kanan-kiri.
class AchievementPager extends StatefulWidget {
  final Widget monthPage;

  /// Satu baris per bulan mulai Januari; null bila bulan itu tidak ada datanya.
  final Future<List<AchievementUserRow?>> Function() loadYear;
  final VoidCallback onDetail;

  const AchievementPager({
    super.key,
    required this.monthPage,
    required this.loadYear,
    required this.onDetail,
  });

  @override
  State<AchievementPager> createState() => _AchievementPagerState();
}

class _AchievementPagerState extends State<AchievementPager> {
  static const _titles = ['Bulan Ini', 'Tahun Ini'];

  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page) => _controller.animateToPage(
    page,
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
  );

  Widget _tab(int i) {
    final selected = _page == i;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _goTo(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 7),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? const Color.fromRGBO(15, 23, 42, 0.08)
                  : Colors.transparent,
            ),
            boxShadow: selected ? AppShadows.softCard : null,
          ),
          child: Text(
            _titles[i],
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.primary : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Ikut membesar bila ukuran huruf perangkat diperbesar.
    final extra = math.max(0.0, MediaQuery.textScalerOf(context).scale(1) - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.stars_rounded, size: 20, color: Color(0xFF6366F1)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Achievement ${_titles[_page]}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
            ),
            GestureDetector(
              onTap: widget.onDetail,
              child: const Row(
                children: [
                  Text(
                    'Detail',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: _panel(),
          child: Row(
            children: [
              for (var i = 0; i < _titles.length; i++) Expanded(child: _tab(i)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: (_page == 0 ? 108 : 196) + extra * 60,
          // Di web/desktop geser juga bisa memakai mouse.
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: PointerDeviceKind.values.toSet(),
              scrollbars: false,
            ),
            child: PageView(
              controller: _controller,
              onPageChanged: (page) => setState(() => _page = page),
              children: [
                // Tinggi wadah sedang beranimasi: isi tidak ikut dipaksa pas.
                SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: widget.monthPage,
                ),
                SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: SizedBox(
                    height: 196 + extra * 60,
                    child: _YearChart(load: widget.loadYear),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _YearChart extends StatefulWidget {
  final Future<List<AchievementUserRow?>> Function() load;
  const _YearChart({required this.load});

  @override
  State<_YearChart> createState() => _YearChartState();
}

class _YearChartState extends State<_YearChart>
    with AutomaticKeepAliveClientMixin {
  late Future<List<AchievementUserRow?>> _data = widget.load();
  int? _selected;

  // Supaya geser bolak-balik tidak memuat ulang.
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Gagal memuat achievement tahun ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _data = widget.load();
                  }),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          );
        }
        return _chart(snapshot.requireData);
      },
    );
  }

  Widget _chart(List<AchievementUserRow?> rows) {
    // Bulan tanpa target dan realisasi tidak digambar sebagai 0%.
    final values = [
      for (final r in rows)
        r == null || (r.target <= 0 && r.realisasi <= 0) ? null : r.ach,
    ];
    final top = values.fold<double>(100, (m, v) => math.max(m, v ?? 0));

    return TapRegion(
      onTapOutside: (_) => setState(() => _selected = null),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
        decoration: _panel(),
        child: LayoutBuilder(
          builder: (context, box) {
            const labelBand = 22.0;
            const headroom = 20.0;
            final plot = box.maxHeight - labelBand - headroom;
            final slot = box.maxWidth / values.length;
            double y(double v) => headroom + plot * (1 - v / top);

            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _LinePainter(
                      baseY: headroom + plot,
                      values: values,
                      points: [
                        for (var i = 0; i < values.length; i++)
                          values[i] == null
                              ? null
                              : Offset(slot * (i + .5), y(values[i]!)),
                      ],
                      targetY: y(100),
                      selected: _selected,
                    ),
                  ),
                ),
                for (var i = 0; i < values.length; i++) ...[
                  Positioned(
                    left: slot * i,
                    width: slot,
                    top: y(values[i] ?? 0) - headroom,
                    height: 14,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        values[i] == null ? '—' : '${values[i]!.round()}%',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: values[i] == null
                              ? AppColors.muted
                              : achievementColor(values[i]!),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: slot * i,
                    width: slot,
                    top: 0,
                    bottom: 0,
                    child: Semantics(
                      button: true,
                      label: 'Rincian ${_months[i]}',
                      child: GestureDetector(
                        key: ValueKey('bulan-$i'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(
                          () => _selected = _selected == i ? null : i,
                        ),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            height: 18,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _selected == i
                                  ? const Color(0xFFEEF2FF)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _months[i],
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: _selected == i
                                      ? AppColors.primary
                                      : AppColors.muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                if (_selected case final i? when i < rows.length)
                  _popover(i, rows[i], values[i], box, slot, y(values[i] ?? 0)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _popover(
    int i,
    AchievementUserRow? row,
    double? value,
    BoxConstraints box,
    double slot,
    double pointY,
  ) {
    final width = math.min(210.0, box.maxWidth);
    final left = (slot * (i + .5) - width / 2).clamp(0.0, box.maxWidth - width);
    final money = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    const style = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: AppColors.muted,
    );
    final color = value == null ? AppColors.muted : achievementColor(value);

    Widget line(String label, String text, Color textColor) => Row(
      children: [
        Text(label, style: style),
        const SizedBox(width: 8),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              text,
              style: style.copyWith(
                fontWeight: FontWeight.w900,
                color: textColor,
              ),
            ),
          ),
        ),
      ],
    );

    // Muncul di sisi yang berlawanan dengan titik supaya titiknya terlihat.
    final below = pointY < box.maxHeight / 2;
    return Positioned(
      left: left,
      width: width,
      top: below ? null : 0,
      bottom: below ? 24 : null,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: _panel(color: Colors.white).copyWith(
            border: Border.all(color: _accent.withValues(alpha: .35)),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      value == null
                          ? '${_months[i]} • belum ada data'
                          : _months[i],
                      style: style.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  if (value != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: color.withValues(alpha: .35)),
                      ),
                      child: Text(
                        '${value.toStringAsFixed(1)}%',
                        style: style.copyWith(
                          fontWeight: FontWeight.w900,
                          color: color,
                        ),
                      ),
                    ),
                ],
              ),
              if (row != null) ...[
                const SizedBox(height: 8),
                line('Target', money.format(row.target), AppColors.ink),
                const SizedBox(height: 2),
                line(
                  'Realisasi',
                  money.format(row.realisasi),
                  const Color(0xFF10B981),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<Offset?> points;
  final List<double?> values;
  final double targetY;
  final double baseY;
  final int? selected;

  _LinePainter({
    required this.points,
    required this.values,
    required this.targetY,
    required this.baseY,
    this.selected,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Garis putus-putus penanda 100% target.
    final guide = Paint()
      ..color = AppColors.success.withValues(alpha: .45)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, targetY), Offset(x + 4, targetY), guide);
    }

    // Arsiran memudar di bawah garis, senada dengan semburat atas kartu.
    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_accent.withValues(alpha: .18), _accent.withValues(alpha: 0)],
      ).createShader(Rect.fromLTRB(0, 0, size.width, baseY));
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      if (a == null || b == null) continue;
      canvas.drawPath(
        Path()
          ..addPolygon([a, b, Offset(b.dx, baseY), Offset(a.dx, baseY)], true),
        fill,
      );
    }

    final line = Paint()
      ..color = _accent
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      if (a != null && b != null) canvas.drawLine(a, b, line);
    }
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      if (p == null) continue;
      final r = i == selected ? 5.5 : 3.5;
      canvas.drawCircle(p, r + 1.5, Paint()..color = Colors.white);
      canvas.drawCircle(p, r, Paint()..color = achievementColor(values[i]!));
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => true;
}
