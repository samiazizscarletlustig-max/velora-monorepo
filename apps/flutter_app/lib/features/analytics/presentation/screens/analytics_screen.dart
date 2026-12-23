import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../../core/config/app_colors.dart';
import '../../../../core/widgets/premium_widgets.dart';
import '../providers/analytics_providers.dart';
import '../../data/analytics_repository.dart';

// ═══════════════════════════════════════════════════════════
// 📊 ANALYTICS SCREEN — LINEAR-INSPIRED REDESIGN
// ═══════════════════════════════════════════════════════════
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(analyticsStatsProvider);
    final distributionAsync = ref.watch(insightsDistributionProvider);
    final timelineAsync = ref.watch(insightsTimelineProvider);
    final topCompetitorsAsync = ref.watch(topCompetitorsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: AnimatedGradientBackground(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _ScreenHeader(
                onRefresh: () {
                  ref.read(refreshAnalyticsProvider)(ref);
                },
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              sliver: SliverToBoxAdapter(
                child: statsAsync.when(
                  data: (stats) => _StatsRow(stats: stats),
                  loading: () => const _StatsLoading(),
                  error: (error, _) => _ErrorState(
                    error: error.toString(),
                    onRetry: () => ref.invalidate(analyticsStatsProvider),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              sliver: SliverToBoxAdapter(
                child: LayoutBuilder(builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 900;
                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: distributionAsync.when(
                            data: (slices) => _PieChartCard(slices: slices),
                            loading: () => const _ChartLoading(),
                            error: (e, _) => _ErrorState(
                              error: e.toString(),
                              onRetry: () => ref.invalidate(insightsDistributionProvider),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: timelineAsync.when(
                            data: (points) => _LineChartCard(points: points),
                            loading: () => const _ChartLoading(),
                            error: (e, _) => _ErrorState(
                              error: e.toString(),
                              onRetry: () => ref.invalidate(insightsTimelineProvider),
                            ),
                          ),
                        ),
                      ],
                    );
                  } else {
                    return Column(children: [
                      distributionAsync.when(
                        data: (slices) => _PieChartCard(slices: slices),
                        loading: () => const _ChartLoading(),
                        error: (e, _) => _ErrorState(
                          error: e.toString(),
                          onRetry: () => ref.invalidate(insightsDistributionProvider),
                        ),
                      ),
                      const SizedBox(height: 16),
                      timelineAsync.when(
                        data: (points) => _LineChartCard(points: points),
                        loading: () => const _ChartLoading(),
                        error: (e, _) => _ErrorState(
                          error: e.toString(),
                          onRetry: () => ref.invalidate(insightsTimelineProvider),
                        ),
                      ),
                    ]);
                  }
                }),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 80),
              sliver: SliverToBoxAdapter(
                child: topCompetitorsAsync.when(
                  data: (data) => _BarChartCard(data: data),
                  loading: () => const _ChartLoading(),
                  error: (error, _) => _ErrorState(
                    error: error.toString(),
                    onRetry: () => ref.invalidate(topCompetitorsProvider),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// SCREEN HEADER — Compact, Linear-like
// ═══════════════════════════════════════════════════════════
class _ScreenHeader extends StatelessWidget {
  final VoidCallback onRefresh;
  const _ScreenHeader({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'analytics.title'.tr(),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'analytics.subtitle'.tr(),
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 36,
          child: OutlinedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 14),
            label: const Text('Refresh', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// STATS ROW — Compact chips
// ═══════════════════════════════════════════════════════════
class _StatsRow extends StatelessWidget {
  final AnalyticsStats stats;
  const _StatsRow({required this.stats});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final isWide = constraints.maxWidth > 700;
      final cards = [
        _StatChip(icon: Icons.storefront_rounded, label: 'analytics.competitors'.tr(), value: stats.totalCompetitors, color: AppColors.darkAccent),
        _StatChip(icon: Icons.shopping_bag_rounded, label: 'analytics.products'.tr(), value: stats.totalProducts, color: AppColors.success),
        _StatChip(icon: Icons.auto_awesome_rounded, label: 'analytics.insights'.tr(), value: stats.totalInsights, color: AppColors.warning),
        _StatChip(icon: Icons.trending_up_rounded, label: 'analytics.avg_per_competitor'.tr(), value: stats.avgProductsPerCompetitor.round(), color: AppColors.info, suffix: '/store'),
      ];

      if (isWide) {
        return Row(
          children: cards
              .expand((e) => [Expanded(child: e), const SizedBox(width: 8)])
              .toList()
            ..removeLast(),
        );
      }
      return Wrap(spacing: 8, runSpacing: 8, children: cards);
    });
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final Color color;
  final String? suffix;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.suffix,
  });

  String _compact(int value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 10000) return '${(value / 1000).toStringAsFixed(1)}K';
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 14, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                    fontWeight: FontWeight.w500,
                  )),
              const SizedBox(height: 2),
              Row(children: [
                Text(
                  _compact(value),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                  ),
                ),
                if (suffix != null) ...[
                  const SizedBox(width: 2),
                  Text(suffix!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                      )),
                ],
              ]),
            ],
          ),
        ),
      ]),
    );
  }
}

class _StatsLoading extends StatelessWidget {
  const _StatsLoading();
  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(
        4,
        (i) => Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
            child: const ShimmerLoading(
              width: double.infinity,
              height: 48,
              borderRadius: 8,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// PIE CHART — Linear-like
// ═══════════════════════════════════════════════════════════
class _PieChartCard extends StatelessWidget {
  final List<PieSlice> slices;
  const _PieChartCard({required this.slices});

  Color _hexToColor(String hex) {
    try { return Color(int.parse('0xFF$hex')); } catch (_) { return AppColors.darkAccent; }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final double total = slices.fold<double>(0.0, (double sum, PieSlice s) => sum + s.value);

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
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.purple.withOpacity(0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(Icons.pie_chart_rounded, color: AppColors.purple, size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'analytics.insights_distribution'.tr(),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'analytics.by_severity'.tr(),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (slices.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.purple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.purple.withOpacity(0.25)),
              ),
              child: Text(
                total.toInt().toString(),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.purple,
                ),
              ),
            ),
        ]),
        const SizedBox(height: 16),
        if (slices.isEmpty)
          const _ChartEmptyState(icon: Icons.pie_chart_outline_rounded)
        else ...[
          SizedBox(
            height: 180,
            child: Stack(
              alignment: Alignment.center,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.easeOutCubic,
                  builder: (context, progress, _) => PieChart(
                    PieChartData(
                      sections: _buildSections(progress),
                      centerSpaceRadius: 45,
                      sectionsSpace: 2,
                      pieTouchData: PieTouchData(touchCallback: (event, response) {}),
                    ),
                  ),
                ),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(
                    total.toInt().toString(),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Total',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                    ),
                  ),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: slices.asMap().entries.map((MapEntry<int, PieSlice> entry) {
              final PieSlice slice = entry.value;
              final double percentage = total == 0.0 ? 0.0 : (slice.value / total * 100.0).toDouble();
              return _LegendItem(
                color: _hexToColor(slice.colorHex),
                label: slice.label,
                value: slice.value.toInt(),
                percentage: percentage,
              );
            }).toList(),
          ),
        ],
      ]),
    );
  }

  List<PieChartSectionData> _buildSections(double progress) {
    final double total = slices.fold<double>(0.0, (double sum, PieSlice s) => sum + s.value);
    if (total == 0.0) return <PieChartSectionData>[];

    return slices.map<PieChartSectionData>((PieSlice slice) {
      final double percentage = (slice.value / total * 100.0).toDouble();
      final Color color = _hexToColor(slice.colorHex);
      
      return PieChartSectionData(
        value: slice.value * progress,
        color: color,
        title: '',
        radius: 28,
        badgeWidget: percentage > 12.0
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${percentage.toInt()}%',
                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                ),
              )
            : null,
      );
    }).toList();
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final int value;
  final double percentage;
  const _LegendItem({required this.color, required this.label, required this.value, required this.percentage});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
        ),
      ),
      const SizedBox(width: 4),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          '$value (${percentage.toInt()}%)',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════
// LINE CHART — Linear-like
// ═══════════════════════════════════════════════════════════
class _LineChartCard extends StatelessWidget {
  final List<ChartDataPoint> points;
  const _LineChartCard({required this.points});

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
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.info.withOpacity(0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(Icons.show_chart_rounded, color: AppColors.info, size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'analytics.insights_timeline'.tr(),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'analytics.last_30_days'.tr(),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (points.isNotEmpty) _TrendIndicator(points: points),
        ]),
        const SizedBox(height: 16),
        if (points.isEmpty)
          const _ChartEmptyState(icon: Icons.show_chart_rounded)
        else
          SizedBox(
            height: 180,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOutCubic,
              builder: (context, progress, _) => LineChart(_buildLineChartData(isDark, progress)),
            ),
          ),
      ]),
    );
  }

  LineChartData _buildLineChartData(bool isDark, double progress) {
    final spots = points.asMap().entries.map((entry) => FlSpot(entry.key.toDouble(), entry.value.value * progress)).toList();
    final maxY = points.isEmpty ? 1.0 : points.map((p) => p.value).reduce((a, b) => a > b ? a : b) * 1.2;

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: maxY / 4,
        getDrawingHorizontalLine: (value) => FlLine(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          strokeWidth: 1,
          dashArray: [4, 4],
        ),
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 24,
            interval: points.isEmpty ? 1 : (points.length / 4).ceil().toDouble(),
            getTitlesWidget: (value, meta) {
              final index = value.toInt();
              if (index < 0 || index >= points.length) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  DateFormat('d/M').format(points[index].date),
                  style: TextStyle(
                    fontSize: 9,
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  ),
                ),
              );
            },
          ),
        ),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: false),
      minX: 0,
      maxX: points.isEmpty ? 1 : (points.length - 1).toDouble(),
      minY: 0,
      maxY: maxY,
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (spot) => (isDark ? AppColors.darkSurface1 : AppColors.lightSurface1).withOpacity(0.95),
          tooltipRoundedRadius: 6,
          tooltipBorder: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
          getTooltipItems: (spots) {
            return spots.map((spot) {
              final index = spot.x.toInt();
              if (index < 0 || index >= points.length) return null;
              return LineTooltipItem(
                DateFormat('MMM d').format(points[index].date),
                TextStyle(
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  fontSize: 10,
                ),
                children: [
                  TextSpan(
                    text: '\n${points[index].value.toInt()} insights',
                    style: const TextStyle(
                      color: AppColors.darkAccent,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              );
            }).toList();
          },
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          curveSmoothness: 0.3,
          color: AppColors.darkAccent,
          barWidth: 2,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
              radius: 3,
              color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
              strokeWidth: 2,
              strokeColor: AppColors.darkAccent,
            ),
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.darkAccent.withOpacity(0.2),
                AppColors.darkAccent.withOpacity(0.0),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TrendIndicator extends StatelessWidget {
  final List<ChartDataPoint> points;
  const _TrendIndicator({required this.points});

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return const SizedBox.shrink();
    final recent = points.takeLast(3).map((p) => p.value).toList();
    final older = points.takeLast(6).take(3).map((p) => p.value).toList();
    if (recent.isEmpty || older.isEmpty) return const SizedBox.shrink();

    final recentAvg = recent.reduce((a, b) => a + b) / recent.length;
    final olderAvg = older.reduce((a, b) => a + b) / older.length;
    if (olderAvg == 0) return const SizedBox.shrink();

    final change = ((recentAvg - olderAvg) / olderAvg * 100).round();
    final isUp = change >= 0;
    final color = isUp ? AppColors.success : AppColors.danger;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(
          isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded,
          color: color,
          size: 12,
        ),
        const SizedBox(width: 4),
        Text(
          '${isUp ? '+' : ''}$change%',
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ]),
    );
  }
}

extension _TakeLast<T> on Iterable<T> {
  Iterable<T> takeLast(int n) {
    final list = toList();
    return list.length <= n ? list : list.sublist(list.length - n);
  }
}

// ═══════════════════════════════════════════════════════════
// BAR CHART — Linear-like
// ═══════════════════════════════════════════════════════════
class _BarChartCard extends StatelessWidget {
  final List<ChartDataPoint> data;
  const _BarChartCard({required this.data});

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
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(Icons.bar_chart_rounded, color: AppColors.success, size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'analytics.top_competitors'.tr(),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'analytics.by_products_count'.tr(),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (data.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.success.withOpacity(0.25)),
              ),
              child: Text(
                '${data.length} competitors',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.success,
                ),
              ),
            ),
        ]),
        const SizedBox(height: 16),
        if (data.isEmpty)
          const _ChartEmptyState(icon: Icons.bar_chart_rounded)
        else
          SizedBox(
            height: 220,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOutCubic,
              builder: (context, progress, _) => BarChart(_buildBarChartData(isDark, progress)),
            ),
          ),
      ]),
    );
  }

  BarChartData _buildBarChartData(bool isDark, double progress) {
    final maxY = data.isEmpty ? 1.0 : data.map((d) => d.value).reduce((a, b) => a > b ? a : b) * 1.2;
    return BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: maxY,
      barTouchData: BarTouchData(
        enabled: true,
        touchTooltipData: BarTouchTooltipData(
          getTooltipColor: (group) => (isDark ? AppColors.darkSurface1 : AppColors.lightSurface1).withOpacity(0.95),
          tooltipRoundedRadius: 6,
          tooltipBorder: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
          getTooltipItem: (group, groupIndex, rod, rodIndex) {
            final index = group.x.toInt();
            if (index < 0 || index >= data.length) return null;
            final label = data[index].label ?? 'Unknown';
            return BarTooltipItem(
              label,
              TextStyle(
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                fontSize: 10,
              ),
              children: [
                TextSpan(
                  text: '\n${rod.toY.toInt()} products',
                  style: const TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            );
          },
        ),
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
            getTitlesWidget: (value, meta) {
              final index = value.toInt();
              if (index < 0 || index >= data.length) return const SizedBox.shrink();
              final label = data[index].label ?? 'Unknown';
              final display = label.length > 10 ? '${label.substring(0, 10)}...' : label;
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  display,
                  style: TextStyle(
                    fontSize: 10,
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              );
            },
          ),
        ),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: maxY / 4,
        getDrawingHorizontalLine: (value) => FlLine(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          strokeWidth: 1,
          dashArray: [4, 4],
        ),
      ),
      borderData: FlBorderData(show: false),
      barGroups: data.asMap().entries.map((entry) {
        return BarChartGroupData(
          x: entry.key,
          barRods: [
            BarChartRodData(
              toY: entry.value.value * progress,
              gradient: const LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Color(0xFF10B981), Color(0xFF34D399)],
              ),
              width: 20,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            ),
          ],
        );
      }).toList(),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// EMPTY & LOADING STATES
// ═══════════════════════════════════════════════════════════
class _ChartEmptyState extends StatelessWidget {
  final IconData icon;
  const _ChartEmptyState({required this.icon});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 180,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.darkAccent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 20,
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'analytics.no_data'.tr(),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'analytics.run_scraper'.tr(),
              style: TextStyle(
                fontSize: 11,
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartLoading extends StatelessWidget {
  const _ChartLoading();
  @override
  Widget build(BuildContext context) => const ShimmerLoading(
        width: double.infinity,
        height: 300,
        borderRadius: 8,
      );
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
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.danger.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Icon(Icons.cloud_off_rounded, color: AppColors.danger, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Something went wrong',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                error,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          height: 32,
          child: OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 12),
            label: const Text('Retry', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}