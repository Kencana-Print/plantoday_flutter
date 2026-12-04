import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'app_badge.dart';
import 'app_card.dart';
import 'document_list.dart';

/// Kartu visit dan visit plan: ringkasan, lalu tautan dan aksi di bawahnya.
class ActivityCard extends StatelessWidget {
  final String customer;
  final String date;
  final String address;
  final String note;
  final bool isDone;

  /// Tautan pendukung seperti peta dan foto.
  final List<CardActionChip> links;
  final List<CardActionChip> actions;

  const ActivityCard({
    super.key,
    required this.customer,
    required this.date,
    required this.address,
    required this.isDone,
    this.note = '',
    this.links = const [],
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    const metaStyle = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w500,
      color: AppColors.muted,
    );

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      customer.isEmpty ? '-' : customer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppBadge(
                    label: isDone ? 'DONE' : 'BELUM',
                    variant: isDone
                        ? BadgeVariant.success
                        : BadgeVariant.neutral,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 12,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 5),
                  Flexible(child: Text(date, style: metaStyle)),
                ],
              ),
              if (address.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: metaStyle,
                ),
              ],
              if (note.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  'Tujuan: $note',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: metaStyle.copyWith(
                    color: AppColors.ink,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
          if (links.isNotEmpty || actions.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Wrap(spacing: 6, runSpacing: 6, children: links),
                    Wrap(spacing: 6, runSpacing: 6, children: actions),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
