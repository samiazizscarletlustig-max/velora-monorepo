import 'package:flutter/material.dart';

import '../../core/config/app_colors.dart';

// ═══════════════════════════════════════════════════════════
// 🎴 VELORA CARD — Linear-like container
// ═══════════════════════════════════════════════════════════
//
// A clean, minimal card component that matches the Velora
// design system (Linear-inspired).
//
// Features:
// - Subtle borders instead of heavy shadows
// - Uses AppColors tokens for consistency
// - Supports dark/light mode automatically
// - Customizable padding and border radius
//
// ═══════════════════════════════════════════════════════════
class VeloraCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool showBorder;

  const VeloraCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16.0),
    this.borderRadius = 8.0,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
        borderRadius: BorderRadius.circular(borderRadius),
        border: showBorder
            ? Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                width: 1,
              )
            : null,
      ),
      child: child,
    );
  }
}