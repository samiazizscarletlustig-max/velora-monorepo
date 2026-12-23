import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';

import '../config/app_colors.dart';

// ─────────────────────────────────────────────────────────────
// 🎴 GlassCard (Linear-like: subtle borders, no heavy shadows)
// ─────────────────────────────────────────────────────────────
class GlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool animate;
  final bool hoverable;
  final bool blur;
  final VoidCallback? onTap;
  final Gradient? gradientBorder;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 8,
    this.animate = true,
    this.hoverable = true,
    this.blur = false,
    this.onTap,
    this.gradientBorder,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _hovered = false; // ✅ مطلوب هنا لـ GlassCard

  void _setHover(bool value) {
    if (mounted && _hovered != value) setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool useBlur = widget.blur && !kIsWeb;

    Widget card = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      padding: widget.padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        color: isDark
            ? (_hovered ? AppColors.darkSurface2 : AppColors.darkSurface1)
            : (_hovered ? AppColors.lightSurface2 : AppColors.lightSurface1),
        border: widget.gradientBorder == null
            ? Border.all(
                color: isDark
                    ? (_hovered ? AppColors.darkBorderStrong : AppColors.darkBorder)
                    : (_hovered ? AppColors.lightBorderStrong : AppColors.lightBorder),
                width: 1,
              )
            : null,
      ),
      child: useBlur
          ? ClipRRect(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: widget.child,
              ),
            )
          : widget.child,
    );

    if (widget.gradientBorder != null) {
      card = Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius + 1),
          gradient: widget.gradientBorder,
        ),
        padding: const EdgeInsets.all(1),
        child: card,
      );
    }

    if (widget.margin != null) {
      card = Padding(padding: widget.margin!, child: card);
    }

    if (widget.onTap != null || widget.hoverable) {
      card = MouseRegion(
        onEnter: (_) => _setHover(true),
        onExit: (_) => _setHover(false),
        cursor: widget.onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: GestureDetector(
          onTap: widget.onTap,
          child: card,
        ),
      );
    }

    if (!widget.animate || kIsWeb) return card;

    return card.animate()
        .fadeIn(duration: 400.ms, curve: Curves.easeOutQuart)
        .slideY(begin: 0.05, end: 0, duration: 500.ms, curve: Curves.easeOutQuart);
  }
}

// ─────────────────────────────────────────────────────────────
// 🎨 GradientButton (Compact, Linear-like)
// ─────────────────────────────────────────────────────────────
class GradientButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final Gradient? gradient;
  final double height;
  final double borderRadius;

  const GradientButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.gradient,
    this.height = 36,
    this.borderRadius = 8,
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  late final Animation<double> _pressScale;

  bool get _isEnabled => widget.onPressed != null && !widget.isLoading;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _pressScale = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(parent: _pressController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pressScale,
      builder: (context, child) => Transform.scale(
        scale: _pressScale.value,
        child: child,
      ),
      child: MouseRegion(
        cursor: _isEnabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: GestureDetector(
          onTapDown: _isEnabled ? (_) => _pressController.forward() : null,
          onTapUp: (_) => _pressController.reverse(),
          onTapCancel: _pressController.reverse,
          onTap: _isEnabled ? widget.onPressed : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              gradient: _isEnabled
                  ? (widget.gradient ?? AppColors.primaryGradient)
                  : null,
              color: _isEnabled ? null : (Theme.of(context).brightness == Brightness.dark ? AppColors.darkSurface2 : AppColors.lightSurface2),
            ),
            child: Center(
              child: widget.isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(widget.icon, color: Colors.white, size: 16),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          widget.text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 📊 AnimatedStatCard (Compact)
// ─────────────────────────────────────────────────────────────
class AnimatedStatCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color? color;
  final String? suffix;
  final String? trend;
  final bool trendUp;

  const AnimatedStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color,
    this.suffix,
    this.trend,
    this.trendUp = true,
  });

  static String _compact(int value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 10000) return '${(value / 1000).toStringAsFixed(1)}K';
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = color ?? (isDark ? AppColors.darkAccent : AppColors.lightAccent);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Semantics(
        label: '$label: $value',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: accent, size: 18),
                ),
                if (trend != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: (trendUp ? AppColors.success : AppColors.danger).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          trendUp ? Icons.trending_up : Icons.trending_down,
                          size: 12,
                          color: trendUp ? AppColors.success : AppColors.danger,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          trend!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: trendUp ? AppColors.success : AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: value),
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOutCubic,
              builder: (context, val, child) => Text(
                '${_compact(val)}${suffix ?? ''}',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                  letterSpacing: -0.5,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// ⏳ ShimmerLoading
// ─────────────────────────────────────────────────────────────
class ShimmerLoading extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerLoading({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (kIsWeb) {
      return _WebPulse(
        width: width,
        height: height,
        borderRadius: borderRadius,
        color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
      );
    }

    return Shimmer.fromColors(
      baseColor: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
      highlightColor: isDark ? AppColors.darkSurface3 : AppColors.lightSurface3,
      period: const Duration(milliseconds: 1400),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

class _WebPulse extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final Color color;

  const _WebPulse({
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.color,
  });

  @override
  State<_WebPulse> createState() => _WebPulseState();
}

class _WebPulseState extends State<_WebPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 0.9).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      ),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 🏷️ PremiumChip (Compact)
// ─────────────────────────────────────────────────────────────
class PremiumChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? color;
  final bool selected;
  final VoidCallback? onTap;

  const PremiumChip({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = color ?? (isDark ? AppColors.darkAccent : AppColors.lightAccent);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? accent.withOpacity(0.1)
                : (isDark ? AppColors.darkSurface2 : AppColors.lightSurface2),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected ? accent.withOpacity(0.3) : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected
                      ? accent
                      : (isDark ? AppColors.darkSecondary : AppColors.lightSecondary),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? accent
                      : (isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 🌊 AnimatedGradientBackground
// ─────────────────────────────────────────────────────────────
class AnimatedGradientBackground extends StatefulWidget {
  final Widget child;

  const AnimatedGradientBackground({super.key, required this.child});

  @override
  State<AnimatedGradientBackground> createState() =>
      _AnimatedGradientBackgroundState();
}

class _AnimatedGradientBackgroundState extends State<AnimatedGradientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbController;

  @override
  void initState() {
    super.initState();
    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    );
    if (!kIsWeb) {
      _orbController.repeat(reverse: true);
    } else {
      _orbController.value = 0.5;
    }
  }

  @override
  void dispose() {
    _orbController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      children: [
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _orbController,
            builder: (context, _) => Stack(
              children: [
                Positioned(
                  top: -100 + (_orbController.value * 60),
                  left: -120,
                  child: _Orb(
                    size: 320,
                    color: AppColors.darkAccent,
                    opacity: isDark ? 0.15 : 0.08,
                  ),
                ),
                Positioned(
                  bottom: -120 - (_orbController.value * 60),
                  right: -120,
                  child: _Orb(
                    size: 420,
                    color: AppColors.purple,
                    opacity: isDark ? 0.12 : 0.06,
                  ),
                ),
                Positioned(
                  top: 40,
                  right: -80,
                  child: _Orb(
                    size: 200,
                    color: AppColors.pink,
                    opacity: isDark ? 0.08 : 0.04,
                  ),
                ),
              ],
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _Orb extends StatelessWidget {
  final double size;
  final Color color;
  final double opacity;

  const _Orb({
    required this.size,
    required this.color,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withOpacity(opacity), Colors.transparent],
        ),
      ),
    );
  }
}