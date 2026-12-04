import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Border biru dan glow tipis penanda kartu yang baru saja dibuka.
class RecentHighlight extends StatelessWidget {
  final bool active;
  final double radius;
  final Widget child;

  const RecentHighlight({
    super.key,
    required this.active,
    required this.child,
    this.radius = AppRadius.card,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: active ? 0.16 : 0),
            blurRadius: 12,
          ),
        ],
      ),
      // Di lapisan depan agar border tidak mengubah ukuran kartu.
      foregroundDecoration: BoxDecoration(
        borderRadius: borderRadius,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: active ? 0.55 : 0),
          width: 1.2,
        ),
      ),
      child: child,
    );
  }
}
