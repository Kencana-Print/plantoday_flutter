import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'app_card.dart';

/// Daftar kartu 1, 2, atau 3 kolom sesuai lebar. Kartu dalam satu baris sama
/// tinggi mengikuti isinya, jadi badge yang banyak tidak terpotong.
class ResponsiveCardSliver extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double horizontalPadding;

  const ResponsiveCardSliver({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.horizontalPadding,
  });

  static int columnsFor(double width) {
    if (width >= 1000) return 3;
    if (width >= 640) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns = columnsFor(constraints.crossAxisExtent);
        final gap = columns == 1 ? 10.0 : 12.0;

        return SliverPadding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 6,
          ),
          sliver: SliverList.separated(
            itemCount: (itemCount / columns).ceil(),
            separatorBuilder: (_, _) => SizedBox(height: gap),
            itemBuilder: (context, row) {
              final first = row * columns;
              if (columns == 1) return itemBuilder(context, first);
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0) SizedBox(width: gap),
                      Expanded(
                        child: first + column < itemCount
                            ? itemBuilder(context, first + column)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// Kartu ringkas dokumen, selaras dengan kartu Penawaran.
class DocumentCard extends StatelessWidget {
  final String nomor;
  final Widget status;
  final String customer;
  final String title;
  final String meta;
  final String sales;
  final List<Widget> badges;
  final String amount;
  final VoidCallback onTap;
  final VoidCallback? onEdit;

  const DocumentCard({
    super.key,
    required this.nomor,
    required this.status,
    required this.customer,
    required this.title,
    required this.meta,
    required this.sales,
    required this.badges,
    required this.amount,
    required this.onTap,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    const metaStyle = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w500,
      color: AppColors.muted,
    );

    Widget line(String text, TextStyle style, {int maxLines = 1}) => Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );

    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: line(
                      nomor,
                      const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  status,
                ],
              ),
              const SizedBox(height: 6),
              line(
                customer.isNotEmpty ? customer : '-',
                const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              line(
                title.isNotEmpty ? title : '-',
                const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              line(meta, metaStyle, maxLines: 2),
              const SizedBox(height: 1),
              line('Sales: ${sales.isNotEmpty ? sales : '-'}', metaStyle),
              if (badges.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 4, children: badges),
              ],
            ],
          ),
          // spaceBetween menahan footer di dasar saat kartu diregangkan.
          Column(
            children: [
              const SizedBox(height: 10),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: line(
                      amount,
                      const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  if (onEdit != null) ...[
                    CardActionChip(
                      icon: Icons.edit_rounded,
                      label: 'Edit',
                      onTap: onEdit!,
                    ),
                    const SizedBox(width: 8),
                  ],
                  const Text(
                    'Lihat detail',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: AppColors.muted,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tombol kecil di dalam kartu daftar.
class CardActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const CardActionChip({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Daftar kartu buka-tutup dalam 1, 2, atau 3 kolom. Tiap kolom punya tinggi
/// sendiri, jadi membuka satu kartu tidak meregangkan kartu di sebelahnya.
class ResponsiveColumnsSliver extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double horizontalPadding;

  const ResponsiveColumnsSliver({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.horizontalPadding,
  });

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns = ResponsiveCardSliver.columnsFor(
          constraints.crossAxisExtent,
        );
        const gap = 12.0;

        return SliverPadding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 6,
          ),
          sliver: SliverCrossAxisGroup(
            slivers: [
              for (var column = 0; column < columns; column++)
                SliverPadding(
                  padding: EdgeInsets.only(
                    left: column == 0 ? 0 : gap / 2,
                    right: column == columns - 1 ? 0 : gap / 2,
                  ),
                  sliver: SliverList.builder(
                    itemCount: (itemCount - column + columns - 1) ~/ columns,
                    itemBuilder: (context, row) => Padding(
                      padding: const EdgeInsets.only(bottom: gap),
                      child: itemBuilder(context, row * columns + column),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Chip filter status dokumen. Nilai: 'ALL', 'OPEN', atau 'CLOSED'.
class OpenClosedFilter extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const OpenClosedFilter({
    super.key,
    required this.value,
    required this.onChanged,
  });

  static const _options = [
    ('ALL', 'Semua Status', Color(0xFF4F46E5)),
    ('OPEN', 'Open', Color(0xFF15803D)),
    ('CLOSED', 'Closed', Color(0xFFDC2626)),
  ];

  static bool matches(String filter, {required bool isClosed}) =>
      filter == 'ALL' || (filter == 'CLOSED') == isClosed;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (key, label, color) in _options)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (key != 'ALL') ...[
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: value == key ? Colors.white : color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(label),
                  ],
                ),
                selected: value == key,
                showCheckmark: false,
                selectedColor: color,
                backgroundColor: color.withValues(alpha: 0.08),
                side: BorderSide(
                  color: value == key ? color : color.withValues(alpha: 0.3),
                  width: 1.2,
                ),
                labelStyle: TextStyle(
                  color: value == key ? Colors.white : color,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
                onSelected: (_) => onChanged(key),
              ),
            ),
        ],
      ),
    );
  }
}
