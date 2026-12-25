import 'dart:async';
import 'dart:math' as math;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_colors.dart';
import '../../../../core/widgets/premium_widgets.dart';
import '../providers/dashboard_providers.dart';
import '../../data/dashboard_repository.dart';

// ═══════════════════════════════════════════════════════════
// 🎯 DASHBOARD SCREEN — LINEAR-INSPIRED REDESIGN (FIXED)
// ═══════════════════════════════════════════════════════════
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    final insightsAsync = ref.watch(recentInsightsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(child: _HeroHeader()),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              sliver: SliverToBoxAdapter(
                child: statsAsync.when(
                  data: (stats) => _StatsGrid(stats: stats),
                  loading: () => const _StatsGridLoading(),
                  error: (error, _) => _ErrorState(
                    error: error.toString(),
                    onRetry: () => ref.invalidate(dashboardStatsProvider),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              sliver: SliverToBoxAdapter(
                child: statsAsync.when(
                  data: (stats) => _SystemHealthCard(stats: stats),
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, 8),
              sliver: SliverToBoxAdapter(
                child: _QuickActions(),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
              sliver: SliverToBoxAdapter(
                child: _SectionHeader(
                  title: 'dashboard.recent_insights'.tr(),
                  subtitle: 'dashboard.insights_subtitle'.tr(),
                  actionLabel: 'dashboard.view_all'.tr(),
                  onAction: () => context.go('/insights'),
                  icon: Icons.auto_awesome_rounded,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              sliver: SliverToBoxAdapter(
                child: insightsAsync.when(
                  data: (insights) => _InsightsList(insights: insights),
                  loading: () => const _InsightsListLoading(),
                  error: (error, _) => _ErrorState(
                    error: error.toString(),
                    onRetry: () => ref.invalidate(recentInsightsProvider),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 🎨 HERO HEADER — Linear-like
// ═══════════════════════════════════════════════════════════
class _HeroHeader extends StatelessWidget {
  const _HeroHeader();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userName = _getUserName();
    final greeting = _getGreeting();

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _LogoBadge(),
              _UserProfile(userName: userName),
            ],
          ),
          const SizedBox(height: 32),
          Text(
            greeting,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  fontWeight: FontWeight.w500,
                  fontSize: 15,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            userName,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: 12),
          Text(
            'dashboard.subtitle'.tr(),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  height: 1.5,
                  fontSize: 14,
                ),
          ),
          const SizedBox(height: 20),
          Row(children: [
            const _LiveIndicator(),
            const SizedBox(width: 10),
            Text(
              _formatCurrentDate(),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
            ),
          ]),
        ],
      ),
    );
  }

  String _getUserName() {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final name = user?.userMetadata?['full_name'] as String?;
      if (name != null && name.isNotEmpty) return name.split(' ').first;
      final email = user?.email ?? '';
      if (email.isNotEmpty) return email.split('@').first;
    } catch (_) {}
    return 'Strategist';
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 18) return 'Good afternoon,';
    return 'Good evening,';
  }

  String _formatCurrentDate() {
    return DateFormat('EEEE, MMMM d, yyyy').format(DateTime.now());
  }
}

class _LogoBadge extends StatelessWidget {
  const _LogoBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: 7,
          height: 7,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
        SizedBox(width: 7),
        Text(
          'VELORA',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      ]),
    );
  }
}

class _UserProfile extends StatelessWidget {
  final String userName;
  const _UserProfile({required this.userName});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final avatarUrl = Supabase.instance.client.auth.currentUser?.userMetadata?['avatar_url'] as String?;

    return Row(mainAxisSize: MainAxisSize.min, children: [
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(
          userName,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          'Strategist',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                fontSize: 11,
              ),
        ),
      ]),
      const SizedBox(width: 10),
      Container(
        width: 38,
        height: 38,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.primaryGradient,
        ),
        child: ClipOval(
          child: avatarUrl != null
              ? Image.network(avatarUrl, fit: BoxFit.cover)
              : Center(
                  child: Text(
                    userName.isNotEmpty ? userName[0].toUpperCase() : 'V',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
        ),
      ),
    ]);
  }
}

class _LiveIndicator extends StatelessWidget {
  const _LiveIndicator();

  @override
  Widget build(BuildContext context) {
    return const Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 7,
        height: 7,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.success,
            shape: BoxShape.circle,
          ),
        ),
      ),
      SizedBox(width: 7),
      Text(
        'LIVE',
        style: TextStyle(
          color: AppColors.success,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
        ),
      ),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════
// 📊 STATS GRID — 4-TIER RESPONSIVE
// ═══════════════════════════════════════════════════════════
class _StatsGrid extends StatelessWidget {
  final DashboardStats stats;
  const _StatsGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        
        final isDesktop = width > 1200;
        final isLaptop = width > 900 && width <= 1200;
        final isTablet = width > 600 && width <= 900;

        // ✅ FIX: حساب blockedCount محلياً
        final blockedCount = stats.criticalInsights > stats.totalInsights 
            ? 0 
            : (stats.totalCompetitors - (stats.totalProducts > 0 ? 1 : 0)).clamp(0, stats.totalCompetitors);

        final cards = [
          _StatCardData(
            icon: Icons.storefront_rounded,
            label: 'dashboard.competitors'.tr(),
            value: stats.totalCompetitors,
            color: AppColors.darkAccent,
          ),
          _StatCardData(
            icon: Icons.shopping_bag_rounded,
            label: 'dashboard.products'.tr(),
            value: stats.totalProducts,
            color: AppColors.success,
          ),
          _StatCardData(
            icon: Icons.auto_awesome_rounded,
            label: 'dashboard.insights'.tr(),
            value: stats.totalInsights,
            color: AppColors.warning,
          ),
          _StatCardData(
            icon: Icons.block_rounded,
            label: 'Blocked',
            value: blockedCount,
            color: AppColors.danger,
            isCritical: blockedCount > 0,
          ),
        ];

        // Desktop / Laptop — 4 in a row
        if (isDesktop || isLaptop) {
          return Row(
            children: cards.asMap().entries.map((entry) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: entry.key == 0 ? 0 : 12),
                  child: _PremiumStatCard(data: entry.value),
                ),
              );
            }).toList(),
          );
        }
        
        // Tablet — 2x2 grid
        if (isTablet) {
          return Column(children: [
            Row(children: [
              Expanded(child: _PremiumStatCard(data: cards[0])),
              const SizedBox(width: 12),
              Expanded(child: _PremiumStatCard(data: cards[1])),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _PremiumStatCard(data: cards[2])),
              const SizedBox(width: 12),
              Expanded(child: _PremiumStatCard(data: cards[3])),
            ]),
          ]);
        }
        
        // Mobile — stacked
        return Column(
          children: cards.asMap().entries.map((entry) {
            return Padding(
              padding: EdgeInsets.only(top: entry.key == 0 ? 0 : 10),
              child: _PremiumStatCard(data: entry.value),
            );
          }).toList(),
        );
      },
    );
  }
}

class _StatCardData {
  final IconData icon;
  final String label;
  final int value;
  final Color color;
  final bool isCritical;

  const _StatCardData({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.isCritical = false,
  });
}

class _PremiumStatCard extends StatelessWidget {
  final _StatCardData data;
  const _PremiumStatCard({required this.data});

  String _compact(int value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 10000) return '${(value / 1000).toStringAsFixed(1)}K';
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: data.isCritical 
              ? AppColors.danger.withOpacity(0.3)
              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          width: data.isCritical ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: data.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(data.icon, color: data.color, size: 18),
            ),
          ]),
          const SizedBox(height: 14),
          Text(
            _compact(data.value),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: data.isCritical 
                  ? AppColors.danger
                  : (isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
              letterSpacing: -0.5,
              height: 1.1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 💚 SYSTEM HEALTH CARD — Local Calculation
// ═══════════════════════════════════════════════════════════
class _SystemHealthCard extends StatelessWidget {
  final DashboardStats stats;
  const _SystemHealthCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // ✅ FIX: حساب scanSuccessRate محلياً
    final scanSuccessRate = stats.totalCompetitors == 0
        ? 0.0
        : ((stats.totalCompetitors - stats.criticalInsights).toDouble() / stats.totalCompetitors).clamp(0.0, 1.0);
    
    final insightsScore = (stats.totalInsights / 10).clamp(0.0, 1.0);
    final healthScore = ((scanSuccessRate * 0.6 + insightsScore * 0.4) * 100)
        .clamp(0.0, 100.0)
        .round();

    Color healthColor;
    String healthLabel;
    IconData healthIcon;
    if (healthScore >= 80) {
      healthColor = AppColors.success; 
      healthLabel = 'Excellent'; 
      healthIcon = Icons.verified_rounded;
    } else if (healthScore >= 60) {
      healthColor = AppColors.info; 
      healthLabel = 'Good'; 
      healthIcon = Icons.check_circle_rounded;
    } else if (healthScore >= 40) {
      healthColor = AppColors.warning; 
      healthLabel = 'Fair'; 
      healthIcon = Icons.warning_amber_rounded;
    } else {
      healthColor = AppColors.danger; 
      healthLabel = 'Needs Attention'; 
      healthIcon = Icons.error_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Row(children: [
        SizedBox(
          width: 52,
          height: 52,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox(
              width: 52,
              height: 52,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: healthScore / 100),
                duration: const Duration(milliseconds: 1200),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) => CustomPaint(
                  painter: _RingPainter(progress: value, color: healthColor, strokeWidth: 3),
                ),
              ),
            ),
            Text(
              '$healthScore',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(healthIcon, color: healthColor, size: 16),
              const SizedBox(width: 6),
              Text(
                'System Health: $healthLabel',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
              ),
            ]),
            const SizedBox(height: 3),
            Text(
              'Your competitive intelligence system is operating at $healthScore% efficiency.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                    height: 1.4,
                    fontSize: 12,
                  ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _RingPainter({required this.progress, required this.color, this.strokeWidth = 2});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - strokeWidth;
    canvas.drawCircle(
      center, radius,
      Paint()..color = color.withOpacity(0.15)..style = PaintingStyle.stroke..strokeWidth = strokeWidth,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = strokeWidth..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress || old.color != color;
}

// ═══════════════════════════════════════════════════════════
// ⚡ QUICK ACTIONS — Linear-like
// ═══════════════════════════════════════════════════════════
class _QuickActions extends ConsumerStatefulWidget {
  const _QuickActions();

  @override
  ConsumerState<_QuickActions> createState() => _QuickActionsState();
}

class _QuickActionsState extends ConsumerState<_QuickActions> {
  Timer? _autoRefreshTimer;
  int _refreshCount = 0;
  static const int _maxRefreshes = 10;

  @override
  void initState() {
    super.initState();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  void _startAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _refreshCount = 0;
    
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_refreshCount >= _maxRefreshes) {
        timer.cancel();
        return;
      }
      
      ref.invalidate(recentInsightsProvider);
      ref.invalidate(dashboardStatsProvider);
      _refreshCount++;
      
      if (kDebugMode) {
        debugPrint('[AUTO-REFRESH] Refreshing insights (count: $_refreshCount/$_maxRefreshes)');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.bolt_rounded, color: AppColors.warning, size: 16),
          ),
          const SizedBox(width: 10),
          Text(
            'Quick Actions',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          const Spacer(),
          Text(
            'Shortcuts',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  fontSize: 11,
                ),
          ),
        ]),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, constraints) {
          final isWide = constraints.maxWidth > 700;
          final children = [
            _ActionButton(
              icon: Icons.add_rounded, 
              label: 'Add Competitor', 
              shortcut: 'N', 
              gradient: AppColors.primaryGradient, 
              onTap: () => context.go('/competitors'),
            ),
            _ActionButton(
              icon: Icons.analytics_rounded, 
              label: 'Analytics', 
              shortcut: '⌘A', 
              gradient: AppColors.warningGradient, 
              onTap: () => context.go('/analytics'),
            ),
            _ActionButton(
              icon: Icons.sticky_note_2_rounded, 
              label: 'Strategic Notes', 
              shortcut: '⌘⇧N', 
              gradient: const LinearGradient(colors: [Color(0xFFEC4899), Color(0xFF8B5CF6)]), 
              onTap: () => context.go('/notes'),
            ),
          ];

          if (isWide) {
            return Row(children: children.expand((e) => [Expanded(child: e), const SizedBox(width: 10)]).toList()..removeLast());
          }
          return Column(children: children.expand((e) => [e, const SizedBox(height: 10)]).toList()..removeLast());
        }),
      ]),
    );
  }
}

class _ActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final String shortcut;
  final Gradient gradient;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon, 
    required this.label, 
    required this.shortcut, 
    required this.gradient, 
    required this.onTap,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        onHover: (h) => setState(() => _hovering = h),
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _hovering 
                  ? AppColors.darkAccent.withOpacity(0.4) 
                  : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
              width: 1,
            ),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: widget.gradient, 
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(widget.icon, color: Colors.white, size: 14),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                widget.label,
                style: TextStyle(
                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary, 
                  fontWeight: FontWeight.w600, 
                  fontSize: 12,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              child: Text(
                widget.shortcut,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 📋 SECTION HEADER — Linear-like
// ═══════════════════════════════════════════════════════════
class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;
  final IconData icon;

  const _SectionHeader({
    required this.title, 
    required this.subtitle, 
    required this.actionLabel, 
    required this.onAction, 
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: Colors.white, size: 16),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700, 
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  fontSize: 12,
                ),
          ),
        ]),
      ),
      TextButton.icon(
        onPressed: onAction,
        icon: Icon(Icons.arrow_forward_rounded, size: 14, color: isDark ? AppColors.darkAccent : AppColors.lightAccent),
        label: Text(
          actionLabel,
          style: TextStyle(
            color: isDark ? AppColors.darkAccent : AppColors.lightAccent, 
            fontWeight: FontWeight.w600, 
            fontSize: 12,
          ),
        ),
      ),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════
// 💡 INSIGHTS LIST — Linear-like
// ═══════════════════════════════════════════════════════════
class _InsightsList extends StatelessWidget {
  final List<InsightPreview> insights;
  const _InsightsList({required this.insights});

  @override
  Widget build(BuildContext context) {
    if (insights.isEmpty) {
      return const _EmptyInsightsState();
    }

    return Column(
      children: insights.asMap().entries.map((entry) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _PremiumInsightCard(insight: entry.value),
        );
      }).toList(),
    );
  }
}

class _PremiumInsightCard extends StatefulWidget {
  final InsightPreview insight;
  const _PremiumInsightCard({required this.insight});

  @override
  State<_PremiumInsightCard> createState() => _PremiumInsightCardState();
}

class _PremiumInsightCardState extends State<_PremiumInsightCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final severityColor = _getSeverityColor(widget.insight.severity);
    final typeIcon = _getTypeIcon((widget.insight as dynamic).type ?? widget.insight.severity);
    final aiRec = (widget.insight as dynamic).aiRecommendation as String? ?? '';

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 3,
                height: 48,
                decoration: BoxDecoration(
                  color: severityColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: severityColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(typeIcon, color: severityColor, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(
                        widget.insight.title,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                      ),
                    ),
                    _SeverityBadge(severity: widget.insight.severity, color: severityColor),
                  ]),
                  const SizedBox(height: 6),
                  Text(
                    widget.insight.summary,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                          height: 1.4,
                          fontSize: 12,
                        ),
                    maxLines: _expanded ? null : 2,
                    overflow: _expanded ? null : TextOverflow.ellipsis,
                  ),
                  if (!_expanded) ...[
                    const SizedBox(height: 8),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.purple.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.auto_awesome_rounded, size: 9, color: AppColors.purple),
                            SizedBox(width: 3),
                            Text('AI', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppColors.purple)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Text('Tap to expand', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.purple)),
                    ]),
                  ],
                ]),
              ),
              const SizedBox(width: 8),
              AnimatedRotation(
                turns: _expanded ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.keyboard_arrow_down_rounded, color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary, size: 18),
              ),
            ]),
          ),
        ),

        if (_expanded)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Divider(color: isDark ? AppColors.darkBorder : AppColors.lightBorder, height: 1),
              const SizedBox(height: 12),
              
              if (aiRec.isNotEmpty) ...[
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: AppColors.purple.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.psychology_rounded, color: AppColors.purple, size: 12),
                  ),
                  const SizedBox(width: 7),
                  const Text(
                    'Strategic Recommendation',
                    style: TextStyle(
                      color: AppColors.purple,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.purple.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'AI',
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppColors.purple),
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.purple.withOpacity(0.15)),
                  ),
                  child: Text(
                    aiRec,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          height: 1.5,
                          color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                          fontSize: 12,
                        ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              
              Row(children: [
                Icon(Icons.access_time_rounded, size: 12, color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary),
                const SizedBox(width: 5),
                Text(
                  _formatDate(widget.insight.createdAt),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                        fontSize: 11,
                      ),
                ),
              ]),
            ]),
          ),
      ]),
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical': return AppColors.danger;
      case 'high': return AppColors.warning;
      case 'medium': return AppColors.info;
      case 'low': return AppColors.success;
      default: return AppColors.darkAccent; 
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'risk_assessment': return Icons.warning_amber_rounded;
      case 'competitive_threat': return Icons.trending_up_rounded;
      case 'strategic_timeline': return Icons.timeline_rounded;
      case 'quick_wins': return Icons.bolt_rounded;
      case 'financial_blueprint': return Icons.account_balance_rounded;
      case 'product_gap': return Icons.grid_3x3_rounded;
      case 'category_dominance': return Icons.pie_chart_rounded;
      case 'pricing_warfare': return Icons.currency_exchange_rounded;
      default: return Icons.auto_awesome_rounded;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d, yyyy').format(date);
  }
}

class _SeverityBadge extends StatelessWidget {
  final String severity;
  final Color color;
  const _SeverityBadge({required this.severity, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        severity.toUpperCase(),
        style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.5),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 📭 EMPTY / LOADING / ERROR STATES
// ═══════════════════════════════════════════════════════════
class _EmptyInsightsState extends StatelessWidget {
  const _EmptyInsightsState();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.purple.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.auto_awesome_rounded, size: 32, color: AppColors.purple),
        ),
        const SizedBox(height: 16),
        Text(
          'dashboard.no_insights'.tr(),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Insights will appear here once your competitors are scanned.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                fontSize: 12,
              ),
        ),
      ]),
    );
  }
}

class _StatsGridLoading extends StatelessWidget {
  const _StatsGridLoading();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final isDesktop = width > 1200;
      final isLaptop = width > 900 && width <= 1200;
      final isTablet = width > 600 && width <= 900;
      const card = SizedBox(height: 110, child: ShimmerLoading(width: double.infinity, height: double.infinity, borderRadius: 8));

      if (isDesktop || isLaptop) {
        return Row(children: List.generate(4, (i) => Expanded(child: Padding(padding: EdgeInsets.only(left: i == 0 ? 0 : 12), child: card))));
      } else if (isTablet) {
        return const Column(children: [
          Row(children: [Expanded(child: card), SizedBox(width: 12), Expanded(child: card)]),
          SizedBox(height: 12),
          Row(children: [Expanded(child: card), SizedBox(width: 12), Expanded(child: card)]),
        ]);
      } else {
        return Column(children: List.generate(4, (i) => Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 10), child: card)));
      }
    });
  }
}

class _InsightsListLoading extends StatelessWidget {
  const _InsightsListLoading();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        3,
        (i) => const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: ShimmerLoading(width: double.infinity, height: 100, borderRadius: 8),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.danger.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.danger.withOpacity(0.2)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.danger.withOpacity(0.1), 
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              'Something went wrong', 
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              error,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                fontSize: 12,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ]),
        ),
        const SizedBox(width: 12),
        SizedBox(
          height: 32,
          child: OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 14),
            label: const Text('Retry', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger, width: 1),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),
      ]),
    );
  }
}