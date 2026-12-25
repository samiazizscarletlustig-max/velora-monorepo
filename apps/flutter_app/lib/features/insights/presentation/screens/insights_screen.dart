import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../../../core/config/app_colors.dart';
import '../../../../core/widgets/premium_widgets.dart';
import '../../../../shared/widgets/market_visualizations_panel.dart';
import '../providers/insights_providers.dart';
import '../../data/insights_repository.dart';

// ═══════════════════════════════════════════════════════════
// 💡 INSIGHTS SCREEN — LINEAR-INSPIRED REDESIGN
// ═══════════════════════════════════════════════════════════
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen>
    with WidgetsBindingObserver {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  late Timer _refreshTimer;
  DateTime? _lastAutoRefresh;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _refreshTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      _triggerRefresh();
    });
  }

  void _triggerRefresh() {
    if (!mounted) return;
    ref.invalidate(insightsListProvider);
    ref.invalidate(insightsStatsProvider);
    setState(() => _lastAutoRefresh = DateTime.now());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _triggerRefresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(insightsStatsProvider);
    final filteredInsights = ref.watch(filteredInsightsProvider);
    final allInsightsAsync = ref.watch(insightsListProvider);
    final currentFilter = ref.watch(severityFilterProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: AnimatedGradientBackground(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _ScreenHeader(
                statsAsync: statsAsync,
                searchController: _searchController,
                searchFocusNode: _searchFocusNode,
                lastAutoRefresh: _lastAutoRefresh,
                onManualRefresh: _triggerRefresh,
                onSearchChanged: (v) => setState(() {
                  ref.read(insightsSearchQueryProvider.notifier).state = v;
                }),
                onClear: () {
                  _searchController.clear();
                  ref.read(insightsSearchQueryProvider.notifier).state = '';
                },
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: statsAsync.when(
                  data: (stats) => _StatsRow(stats: stats),
                  loading: () => const _StatsLoading(),
                  error: (error, _) => _ErrorState(
                    error: error.toString(),
                    onRetry: () => ref.invalidate(insightsStatsProvider),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: _FilterBar(currentFilter: currentFilter, ref: ref),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: _ListHeader(
                  filteredCount: filteredInsights.length,
                  totalCount: allInsightsAsync.valueOrNull?.length ?? 0,
                  currentFilter: currentFilter,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 80),
              sliver: SliverToBoxAdapter(
                child: allInsightsAsync.when(
                  data: (_) {
                    if (filteredInsights.isEmpty) {
                      return _EmptyState(
                        hasFilter: currentFilter != null ||
                            _searchController.text.isNotEmpty,
                        searchQuery: _searchController.text,
                        onClear: () {
                          _searchController.clear();
                          ref.read(insightsSearchQueryProvider.notifier).state = '';
                          ref.read(severityFilterProvider.notifier).state = null;
                        },
                      );
                    }
                    return _InsightsList(insights: filteredInsights);
                  },
                  loading: () => const _InsightsListLoading(),
                  error: (error, _) => _ErrorState(
                    error: error.toString(),
                    onRetry: () => ref.invalidate(insightsListProvider),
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
  final AsyncValue<Map<String, int>> statsAsync;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final DateTime? lastAutoRefresh;
  final VoidCallback onManualRefresh;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClear;

  const _ScreenHeader({
    required this.statsAsync,
    required this.searchController,
    required this.searchFocusNode,
    required this.lastAutoRefresh,
    required this.onManualRefresh,
    required this.onSearchChanged,
    required this.onClear,
  });

  String _refreshLabel(BuildContext context) {
    if (lastAutoRefresh == null) return 'Auto-refresh ready';
    final diff = DateTime.now().difference(lastAutoRefresh!);
    if (diff.inSeconds < 60) return 'Updated ${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return 'Updated ${diff.inMinutes}m ago';
    return 'Updated ${diff.inHours}h ago';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Container(
      padding: isMobile
          ? const EdgeInsets.fromLTRB(20, 24, 20, 16)
          : const EdgeInsets.fromLTRB(24, 32, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'insights.title'.tr(),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'insights.subtitle'.tr(),
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.success.withOpacity(0.25)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                    ),
                  ).animate(onPlay: (c) => c.repeat(period: 2000.ms))
                   .fadeIn().fadeOut(delay: 1000.ms),
                  const SizedBox(width: 6),
                  Text(
                    _refreshLabel(context),
                    style: const TextStyle(
                      color: AppColors.success,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                ]),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: onManualRefresh,
                tooltip: 'Refresh now',
                icon: const Icon(Icons.refresh_rounded, size: 16),
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
              ),
            ]),
          ]),
          const SizedBox(height: 16),
          _SearchBar(
            controller: searchController,
            focusNode: searchFocusNode,
            onChanged: onSearchChanged,
            onClear: onClear,
            totalCount: statsAsync.valueOrNull?['total'] ?? 0,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// SEARCH BAR — Compact (40px height)
// ═══════════════════════════════════════════════════════════
class _SearchBar extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final int totalCount;

  const _SearchBar({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
    required this.totalCount,
  });

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasQuery = widget.controller.text.isNotEmpty;

    return Focus(
      onFocusChange: (f) => setState(() => _focused = f),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 40,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _focused
                ? AppColors.darkAccent
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: _focused ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            Icon(
              Icons.search_rounded,
              color: _focused
                  ? AppColors.darkAccent
                  : (isDark ? AppColors.darkSecondary : AppColors.lightSecondary),
              size: 16,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: widget.focusNode,
                onChanged: widget.onChanged,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintStyle: TextStyle(
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                    fontSize: 13,
                  ),
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (hasQuery) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: AppColors.purple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${widget.totalCount}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.purple,
                  ),
                ),
              ),
              GestureDetector(
                onTap: widget.onClear,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(
                    Icons.close_rounded,
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                    size: 16,
                  ),
                ),
              ),
            ] else
              Container(
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.search_rounded, size: 12, color: Color(0xFF8E8E93)),
                    SizedBox(width: 4),
                    Text(
                      '⌘F',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF8E8E93),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// STATS ROW — Compact chips
// ═══════════════════════════════════════════════════════════
class _StatsRow extends StatelessWidget {
  final Map<String, int> stats;
  const _StatsRow({required this.stats});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final isWide = constraints.maxWidth > 700;
      final children = [
        _StatChip(icon: Icons.auto_awesome_rounded, label: 'Total', value: stats['total'] ?? 0, color: AppColors.purple),
        _StatChip(icon: Icons.priority_high_rounded, label: 'Critical', value: stats['critical'] ?? 0, color: AppColors.danger),
        _StatChip(icon: Icons.trending_up_rounded, label: 'High', value: stats['high'] ?? 0, color: AppColors.warning),
        _StatChip(icon: Icons.event_available_rounded, label: 'This Week', value: stats['thisWeek'] ?? 0, color: AppColors.success),
      ];

      if (isWide) {
        return Row(
          children: children
              .expand((e) => [Expanded(child: e), const SizedBox(width: 8)])
              .toList()
            ..removeLast(),
        );
      }
      return Wrap(spacing: 8, runSpacing: 8, children: children);
    });
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final Color color;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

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
              Text(
                value.toString(),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                ),
              ),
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
// FILTER BAR — Compact chips
// ═══════════════════════════════════════════════════════════
class _FilterBar extends StatelessWidget {
  final String? currentFilter;
  final WidgetRef ref;

  const _FilterBar({required this.currentFilter, required this.ref});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        _FilterChip(
          label: 'All',
          isSelected: currentFilter == null,
          color: AppColors.darkSecondary,
          count: ref.watch(insightsListProvider).valueOrNull?.length ?? 0,
          onTap: () => ref.read(severityFilterProvider.notifier).state = null,
        ),
        const SizedBox(width: 8),
        _FilterChip(
          label: 'Critical',
          isSelected: currentFilter == 'critical',
          color: AppColors.danger,
          count: _countBySeverity(ref, 'critical'),
          onTap: () => ref.read(severityFilterProvider.notifier).state = 'critical',
        ),
        const SizedBox(width: 8),
        _FilterChip(
          label: 'High',
          isSelected: currentFilter == 'high',
          color: AppColors.warning,
          count: _countBySeverity(ref, 'high'),
          onTap: () => ref.read(severityFilterProvider.notifier).state = 'high',
        ),
        const SizedBox(width: 8),
        _FilterChip(
          label: 'Medium',
          isSelected: currentFilter == 'medium',
          color: AppColors.info,
          count: _countBySeverity(ref, 'medium'),
          onTap: () => ref.read(severityFilterProvider.notifier).state = 'medium',
        ),
        const SizedBox(width: 8),
        _FilterChip(
          label: 'Low',
          isSelected: currentFilter == 'low',
          color: AppColors.success,
          count: _countBySeverity(ref, 'low'),
          onTap: () => ref.read(severityFilterProvider.notifier).state = 'low',
        ),
      ]),
    );
  }

  int _countBySeverity(WidgetRef ref, String severity) {
    final insights = ref.watch(insightsListProvider).valueOrNull ?? [];
    return insights.where((i) => i.severity.toLowerCase() == severity).length;
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final int count;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected ? color.withOpacity(0.3) : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
              width: 1,
            ),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? color : (isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected ? color.withOpacity(0.15) : (isDark ? AppColors.darkSurface2 : AppColors.lightSurface2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  count.toString(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? color : (isDark ? AppColors.darkSecondary : AppColors.lightSecondary),
                  ),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// LIST HEADER
// ═══════════════════════════════════════════════════════════
class _ListHeader extends StatelessWidget {
  final int filteredCount;
  final int totalCount;
  final String? currentFilter;

  const _ListHeader({
    required this.filteredCount,
    required this.totalCount,
    required this.currentFilter,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFiltered = filteredCount < totalCount || currentFilter != null;

    return Row(children: [
      Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.purple.withOpacity(0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(Icons.lightbulb_rounded, color: AppColors.purple, size: 14),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'insights.all_insights'.tr(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              isFiltered
                  ? '$filteredCount of $totalCount insights'
                  : '$totalCount strategic insights',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
              ),
            ),
          ],
        ),
      ),
      if (isFiltered)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.purple.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.purple.withOpacity(0.25)),
          ),
          child: Text(
            '$filteredCount / $totalCount',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.purple,
            ),
          ),
        ),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════
// INSIGHTS LIST
// ═══════════════════════════════════════════════════════════
class _InsightsList extends StatelessWidget {
  final List<AIInsight> insights;
  const _InsightsList({required this.insights});

  Map<String, dynamic>? _chartDataFor(AIInsight insight) {
    final raw = insight.summary.trim();

    if (raw.startsWith('{')) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map && decoded.containsKey('price_distribution')) {
          return Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    if (insight.title.trim().toLowerCase() == 'market visualizations') {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: insights.asMap().entries.map((entry) {
        final insight = entry.value;
        final chartData = _chartDataFor(insight);

        final Widget child;
        if (chartData != null) {
          child = MarketVisualizationsPanel(data: chartData);
        } else {
          child = _InsightCard(insight: insight);
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: child,
        );
      }).toList(),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// INSIGHT CARD — Linear-like, compact
// ✅ FIX: إخفاء البيانات الخام (HHI, CoV, charm endings) خلف "Tap to expand"
// ═══════════════════════════════════════════════════════════
class _InsightCard extends StatefulWidget {
  final AIInsight insight;
  const _InsightCard({required this.insight});

  @override
  State<_InsightCard> createState() => _InsightCardState();
}

class _InsightCardState extends State<_InsightCard> {
  bool _expanded = false;

  // ✅ FIX: فصل الملخص التنفيذي عن البيانات الخام
  String _getExecutiveSummary() {
    final summary = widget.insight.summary;
    
    // إزالة البيانات الخام من الملخص المعروض
    final lines = summary.split('\n');
    final executiveLines = <String>[];
    
    for (final line in lines) {
      final lower = line.toLowerCase();
      // تخطي الأسطر التي تحتوي على بيانات إحصائية خام
      if (lower.contains('hhi:') || 
          lower.contains('cov:') || 
          lower.contains('charm endings') ||
          lower.contains('herfindahl') ||
          lower.contains('coefficient of variation')) {
        continue;
      }
      executiveLines.add(line);
    }
    
    return executiveLines.join('\n').trim();
  }

  // ✅ FIX: استخراج البيانات الخام للعرض في القسم الموسع
  List<String> _getRawMetrics() {
    final summary = widget.insight.summary;
    final lines = summary.split('\n');
    final rawMetrics = <String>[];
    
    for (final line in lines) {
      final lower = line.toLowerCase();
      if (lower.contains('hhi:') || 
          lower.contains('cov:') || 
          lower.contains('charm endings') ||
          lower.contains('herfindahl') ||
          lower.contains('coefficient of variation')) {
        rawMetrics.add(line.trim());
      }
    }
    
    return rawMetrics;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final severityColor = _getSeverityColor(widget.insight.severity);
    final typeIcon = _getTypeIcon(widget.insight.severity);
    final aiRec = (widget.insight as dynamic).aiRecommendation as String? ?? '';
    final executiveSummary = _getExecutiveSummary();
    final rawMetrics = _getRawMetrics();

    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: severityColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(typeIcon, color: severityColor, size: 16),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        _SeverityBadge(severity: widget.insight.severity, color: severityColor),
                        if (widget.insight.competitorName != null) ...[
                          const SizedBox(width: 6),
                          _CompetitorChip(name: widget.insight.competitorName!),
                        ],
                        const Spacer(),
                        Text(
                          widget.insight.timeAgoFormatted,
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                          ),
                        ),
                      ]),
                      const SizedBox(height: 6),
                      Text(
                        widget.insight.title,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                        maxLines: _expanded ? null : 2,
                        overflow: _expanded ? null : TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      // ✅ FIX: عرض الملخص التنفيذي فقط (بدون بيانات خام)
                      Text(
                        executiveSummary,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                          height: 1.4,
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
                                Icon(Icons.auto_awesome_rounded, size: 10, color: AppColors.purple),
                                SizedBox(width: 3),
                                Text('AI', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppColors.purple)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text('Tap to expand', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.purple)),
                        ]),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                    size: 18,
                  ),
                ),
              ],
            ),
            if (_expanded) ...[
              const SizedBox(height: 12),
              Divider(color: isDark ? AppColors.darkBorder : AppColors.lightBorder, height: 1),
              const SizedBox(height: 12),
              
              // ✅ FIX: عرض البيانات الخام في قسم منفصل
              if (rawMetrics.isNotEmpty) ...[
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Icon(Icons.analytics_rounded, color: AppColors.warning, size: 12),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Raw Metrics',
                    style: TextStyle(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      letterSpacing: 0.3,
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.warning.withOpacity(0.15)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: rawMetrics.map((metric) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        metric,
                        style: TextStyle(
                          fontSize: 11,
                          fontFamily: 'monospace',
                          color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                        ),
                      ),
                    )).toList(),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              
              if (aiRec.isNotEmpty) ...[
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.purple.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Icon(Icons.psychology_rounded, color: AppColors.purple, size: 12),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Strategic Recommendation',
                    style: TextStyle(
                      color: AppColors.purple,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      letterSpacing: 0.3,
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
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.purple.withOpacity(0.15)),
                  ),
                  child: Text(
                    aiRec,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(children: [
                _ActionIcon(icon: Icons.bookmark_outline_rounded, color: AppColors.purple, onTap: () {}),
                const SizedBox(width: 8),
                _ActionIcon(icon: Icons.share_outlined, color: AppColors.info, onTap: () {}),
              ]),
            ],
          ],
        ),
      ),
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical': return AppColors.danger;
      case 'high': return AppColors.warning;
      case 'medium': return AppColors.info;
      default: return AppColors.success;
    }
  }

  IconData _getTypeIcon(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical': return Icons.priority_high_rounded;
      case 'high': return Icons.trending_up_rounded;
      case 'medium': return Icons.insights_rounded;
      case 'low': return Icons.lightbulb_rounded;
      default: return Icons.auto_awesome_rounded;
    }
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionIcon({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, color: color, size: 14),
      ),
    );
  }
}

class _SeverityBadge extends StatelessWidget {
  final String severity;
  final Color color;
  const _SeverityBadge({required this.severity, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        severity.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _CompetitorChip extends StatelessWidget {
  final String name;
  const _CompetitorChip({required this.name});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.storefront_rounded, size: 10, color: Color(0xFF8E8E93)),
        const SizedBox(width: 4),
        Text(
          name,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
          ),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// EMPTY STATE
// ═══════════════════════════════════════════════════════════
class _EmptyState extends StatelessWidget {
  final bool hasFilter;
  final String searchQuery;
  final VoidCallback onClear;

  const _EmptyState({
    required this.hasFilter,
    required this.searchQuery,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.purple.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            hasFilter ? Icons.filter_alt_off_rounded : Icons.auto_awesome_rounded,
            color: AppColors.purple,
            size: 24,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          hasFilter ? 'insights.no_results'.tr() : 'insights.empty_title'.tr(),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            hasFilter
                ? (searchQuery.isNotEmpty
                    ? 'No insights match "$searchQuery"'
                    : 'insights.try_different_filter'.tr())
                : 'insights.empty_subtitle'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
              height: 1.5,
            ),
          ),
        ),
        if (hasFilter) ...[
          const SizedBox(height: 16),
          SizedBox(
            height: 32,
            child: OutlinedButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.clear_rounded, size: 12),
              label: const Text('Clear filters', style: TextStyle(fontSize: 12)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// LOADING STATES
// ═══════════════════════════════════════════════════════════
class _InsightsListLoading extends StatelessWidget {
  const _InsightsListLoading();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        4,
        (i) => const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: ShimmerLoading(
            width: double.infinity,
            height: 80,
            borderRadius: 8,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ERROR STATE
// ═══════════════════════════════════════════════════════════
class _ErrorState extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.danger.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.danger.withOpacity(0.2)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.danger.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.cloud_off_rounded, color: AppColors.danger, size: 20),
        ),
        const SizedBox(height: 12),
        Text(
          'Failed to load insights',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          error,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.darkSecondary
                : AppColors.lightSecondary,
          ),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 32,
          child: ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 12),
            label: const Text('Retry', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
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