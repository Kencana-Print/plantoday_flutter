import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/responsive_helper.dart';
import '../app_reload_button.dart';
import '../web_safe_network_image.dart';
import 'app_button.dart';
import 'app_card.dart';

// Komponen layar detail dokumen. Gaya visualnya mengikuti detail Permintaan
// Harga dan Penawaran.

const _kShortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Mengambil tanggal dari awalan `yyyy-MM-dd`. Null jika formatnya lain.
DateTime? _parseYmd(String? raw) {
  final clean = (raw ?? '').trim().split('T')[0].split(' ')[0];
  final parts = clean.split('-').map(int.tryParse).toList();
  if (parts.length != 3 || parts.contains(null)) return null;
  final month = parts[1]!;
  final day = parts[2]!;
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  return DateTime(parts[0]!, month, day);
}

String formatDetailDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '-';
  final date = _parseYmd(raw);
  if (date == null) return raw;
  return '${date.day} ${_kShortMonths[date.month - 1]} ${date.year}';
}

/// Dimensi dalam meter, sesuai satuan input di form MAP dan SO.
String formatDetailDimension(double panjang, double lebar) {
  String trim(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  return '${trim(panjang)} m x ${trim(lebar)} m';
}

void _copyToClipboard(BuildContext context, String label, String value) {
  Clipboard.setData(ClipboardData(text: value));
  AppToast.info(context, '$label disalin ke clipboard');
}

/// Kerangka layar detail: header, state muat/gagal, isi bergulir, aksi bawah.
class DetailScaffold extends StatelessWidget {
  final String title;
  final String nomor;

  /// Tujuan tombol kembali saat layar dibuka langsung lewat URL.
  final String fallbackRoute;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onReload;
  final List<Widget> Function(BuildContext context) childrenBuilder;
  final WidgetBuilder? bottomBuilder;

  const DetailScaffold({
    super.key,
    required this.title,
    required this.nomor,
    required this.fallbackRoute,
    required this.isLoading,
    required this.errorMessage,
    required this.onReload,
    required this.childrenBuilder,
    this.bottomBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final isReady = !isLoading && errorMessage == null;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.bgTop, AppColors.bgBottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: ResponsiveContainer(
            maxWidth: ResponsiveHelper.formWidth(context),
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(child: _buildBody(context)),
                if (isReady && bottomBuilder != null) bottomBuilder!(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Tooltip(
            message: 'Kembali',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.canPop()
                  ? context.pop()
                  : context.go(fallbackRoute),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppShadows.softCard,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  nomor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AppReloadButton(onTap: onReload, isLoading: isLoading, size: 40),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                text: 'Coba Lagi',
                variant: ButtonVariant.primary,
                onPressed: onReload,
                width: 140,
              ),
            ],
          ),
        ),
      );
    }

    final children = childrenBuilder(context);
    return RefreshIndicator(
      onRefresh: onReload,
      color: AppColors.primary,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: children.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, index) => children[index],
      ),
    );
  }
}

class DetailSectionCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final VoidCallback? onHeaderTap;
  final List<Widget> children;

  const DetailSectionCard({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.onHeaderTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderRadius: AppRadius.large,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onHeaderTap,
            borderRadius: BorderRadius.circular(AppRadius.small),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              ],
            ),
          ),
          const Divider(height: 20, color: AppColors.soft),
          ...children,
        ],
      ),
    );
  }
}

/// Kartu pertama layar detail: nomor dokumen, status, lalu ringkasan.
class DetailHeaderCard extends StatelessWidget {
  final String label;
  final String nomor;
  final Widget status;
  final List<Widget> children;

  const DetailHeaderCard({
    super.key,
    required this.label,
    required this.nomor,
    required this.status,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderRadius: AppRadius.large,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.muted,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            nomor,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        _CopyIcon(label: label, value: nomor),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              status,
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}

/// Kotak dateline dengan sisa hari. Sisa hari disembunyikan bila sudah close.
class DetailDatelineBox extends StatelessWidget {
  final String dateline;
  final bool isClosed;

  const DetailDatelineBox({
    super.key,
    required this.dateline,
    required this.isClosed,
  });

  @override
  Widget build(BuildContext context) {
    final target = _parseYmd(dateline);
    var color = AppColors.muted;
    var suffix = '';

    if (target != null && !isClosed) {
      final now = DateTime.now();
      final days = target
          .difference(DateTime(now.year, now.month, now.day))
          .inDays;
      if (days < 0) {
        color = StatusColors.tolak;
        suffix = ' • Lewat ${days.abs()} hari';
      } else if (days == 0) {
        color = AppColors.warningText;
        suffix = ' • Hari ini';
      } else {
        color = AppColors.info;
        suffix = ' • Sisa $days hari';
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(AppRadius.small),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text.rich(
        TextSpan(
          text: 'Dateline: ',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
          children: [
            TextSpan(
              text: '${formatDetailDate(dateline)}$suffix',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class DetailCell extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  final bool fullWidth;
  final bool copyable;
  final Color? valueColor;

  const DetailCell(
    this.label,
    this.value, {
    super.key,
    this.highlight = false,
    this.fullWidth = false,
    this.copyable = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final text = value.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: Text(
                text.isEmpty ? '-' : text,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: highlight ? FontWeight.w900 : FontWeight.w700,
                  color:
                      valueColor ??
                      (highlight ? AppColors.primary : AppColors.ink),
                ),
              ),
            ),
            if (copyable && text.isNotEmpty)
              _CopyIcon(label: label, value: text),
          ],
        ),
      ],
    );
  }
}

/// Menyusun sel dua kolom. Sel `fullWidth` menempati satu baris sendiri.
class DetailCellGrid extends StatelessWidget {
  final List<DetailCell> cells;

  const DetailCellGrid(this.cells, {super.key});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    var i = 0;
    while (i < cells.length) {
      final cell = cells[i];
      final next = i + 1 < cells.length ? cells[i + 1] : null;
      if (cell.fullWidth || next == null || next.fullWidth) {
        rows.add(cell);
        i++;
      } else {
        rows.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: cell),
              const SizedBox(width: 10),
              Expanded(child: next),
            ],
          ),
        );
        i += 2;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index > 0) const SizedBox(height: 10),
          row,
        ],
      ],
    );
  }
}

class DetailNoteBox extends StatelessWidget {
  final String label;
  final String value;

  const DetailNoteBox(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(AppRadius.small),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label:',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class DetailEmptyText extends StatelessWidget {
  final String text;

  const DetailEmptyText(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          color: AppColors.muted,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }
}

class DetailTable extends StatelessWidget {
  final List<String> headers;
  final List<List<String>> rows;

  const DetailTable({super.key, required this.headers, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Table(
      border: TableBorder.all(color: const Color(0xFFE2E8F0)),
      children: [
        TableRow(
          decoration: const BoxDecoration(color: AppColors.soft),
          children: [
            for (final text in headers)
              _cell(text, FontWeight.w800, AppColors.muted),
          ],
        ),
        for (final row in rows)
          TableRow(
            children: [
              for (final text in row)
                _cell(text, FontWeight.w700, AppColors.ink),
            ],
          ),
      ],
    );
  }

  Widget _cell(String text, FontWeight weight, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, fontWeight: weight, color: color),
      ),
    );
  }
}

class DetailCheckRow extends StatelessWidget {
  final bool isChecked;
  final String label;
  final String note;

  const DetailCheckRow({
    super.key,
    required this.isChecked,
    required this.label,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    final text = note.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isChecked ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: isChecked ? AppColors.primary : AppColors.muted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text.isEmpty ? label : '$label: $text',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isChecked ? FontWeight.w700 : FontWeight.w500,
                color: isChecked ? AppColors.ink : AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dokumen terkait. Tanpa [route], ketukan hanya menyalin nomornya.
class DetailDocTile extends StatelessWidget {
  final String label;
  final String nomor;
  final IconData icon;
  final String? route;

  const DetailDocTile({
    super.key,
    required this.label,
    required this.nomor,
    required this.icon,
    this.route,
  });

  @override
  Widget build(BuildContext context) {
    final target = route;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: const Color(0xFFF8FAFC),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => target == null
              ? _copyToClipboard(context, label, nomor)
              : context.push(target),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 20, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(child: DetailCell(label, nomor)),
                if (target != null) _CopyIcon(label: label, value: nomor),
                const SizedBox(width: 8),
                Text(
                  target == null ? 'Salin' : 'Buka',
                  style: const TextStyle(
                    fontSize: 11.5,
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

class _CopyIcon extends StatelessWidget {
  final String label;
  final String value;

  const _CopyIcon({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Salin $label',
      child: InkWell(
        onTap: () => _copyToClipboard(context, label, value),
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Icon(Icons.copy_rounded, size: 15, color: AppColors.muted),
        ),
      ),
    );
  }
}

/// Pratinjau gambar yang bisa diperbesar.
class DetailImagePreview extends StatelessWidget {
  final String label;
  final String imageUrl;
  final String zoomTitle;
  final String emptyText;
  final double height;
  final VoidCallback? onError;

  const DetailImagePreview({
    super.key,
    required this.label,
    required this.imageUrl,
    required this.zoomTitle,
    required this.emptyText,
    this.height = 150,
    this.onError,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: height,
            color: AppColors.soft,
            child: Stack(
              fit: StackFit.expand,
              children: [
                WebSafeNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) {
                    onError?.call();
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          emptyText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                // Lapisan ketuk di atas gambar, karena <img> web menelan klik.
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () =>
                        showDetailImageZoom(context, imageUrl, zoomTitle),
                    child: Align(
                      alignment: Alignment.bottomRight,
                      child: Container(
                        margin: const EdgeInsets.all(6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Lihat Foto',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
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

void showDetailImageZoom(BuildContext context, String imageUrl, String title) {
  final size = MediaQuery.sizeOf(context);
  final width = (size.width * 0.9).clamp(280.0, 900.0);
  final height = (size.height * 0.85).clamp(320.0, 720.0);

  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(12),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.ink.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(AppRadius.large),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.5,
                  child: WebSafeNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                    errorBuilder: (_, _, _) => const Center(
                      child: Text(
                        'Gambar tidak dapat dimuat atau belum diunggah',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Bar aksi bawah: satu aksi utama, lalu aksi pendukung di baris kedua.
/// Jika [blockedReason] terisi, keterangannya tampil menggantikan aksi utama.
class DetailBottomBar extends StatelessWidget {
  final DetailActionButton primary;
  final String? blockedReason;
  final List<DetailActionButton> secondary;

  const DetailBottomBar({
    super.key,
    required this.primary,
    this.secondary = const [],
    this.blockedReason,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (blockedReason == null)
            primary
          else
            Text(
              'Tidak bisa diedit: $blockedReason',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
          if (secondary.isNotEmpty) const SizedBox(height: 8),
          Row(
            children: [
              for (final (index, button) in secondary.indexed) ...[
                if (index > 0) const SizedBox(width: 8),
                Expanded(child: button),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class DetailActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color color;
  final bool filled;

  const DetailActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.color = AppColors.primary,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: filled ? color : AppColors.card,
          foregroundColor: filled ? Colors.white : color,
          side: BorderSide(color: color),
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: onPressed,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog konfirmasi layar detail.
class DetailDialog extends StatelessWidget {
  final String title;
  final String? message;
  final TextEditingController? controller;
  final String? fieldHint;
  final String confirmText;

  /// Isian khusus selain teks bebas, misalnya dropdown.
  final Widget? field;

  /// Null menonaktifkan tombol konfirmasi.
  final VoidCallback? onConfirm;

  const DetailDialog({
    super.key,
    required this.title,
    required this.confirmText,
    required this.onConfirm,
    this.message,
    this.controller,
    this.fieldHint,
    this.field,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w900,
          color: AppColors.ink,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message != null)
            Text(
              message!,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          if (message != null && controller != null) const SizedBox(height: 14),
          if (controller != null)
            TextField(
              controller: controller,
              maxLines: 3,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(hintText: fieldHint),
            ),
          if (field != null) ...[const SizedBox(height: 14), field!],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Batal',
            style: TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ElevatedButton(onPressed: onConfirm, child: Text(confirmText)),
      ],
    );
  }
}
