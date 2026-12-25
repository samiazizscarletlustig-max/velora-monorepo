import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;

import 'competitor_analysis_screen.dart';
import '../../../billing/data/tier_repository.dart';
import '../../../billing/widgets/upgrade_dialog.dart';
import '../../../../core/config/app_colors.dart';
import '../../../../core/widgets/premium_widgets.dart';
import '../../data/competitors_repository.dart';
import '../providers/competitors_providers.dart';

// ============================================================
// COMPETITORS SCREEN — LINEAR-INSPIRED DATA TABLE
// ============================================================
class CompetitorsScreen extends ConsumerStatefulWidget {
  const CompetitorsScreen({super.key});

  @override
  ConsumerState<CompetitorsScreen> createState() => _CompetitorsScreenState();
}

class _CompetitorsScreenState extends ConsumerState<CompetitorsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late Timer _refreshTimer;

  CompetitorSortMode _sortMode = CompetitorSortMode.recentlyScanned;

  @override
  void initState() {
    super.initState();

    _refreshTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      if (mounted) {
        ref.invalidate(competitorsListProvider);
        ref.invalidate(competitorsStatsProvider);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer.cancel();
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleAddTap(BuildContext context, int currentCount) async {
    final tier = await TierRepository.getCurrentUserTier();
    final max = TierRepository.getMaxCompetitors(tier);

    if (!context.mounted) return;

    if (currentCount >= max) {
      if (tier == 'free') {
        UpgradeDialog.show(
          context,
          reason:
              "You've reached the $max-competitor limit on your ${tier.toUpperCase()} plan. Upgrade to track more competitors with faster scan intervals.",
          targetTier: 'pro',
        );
      }
      return;
    }

    _showPremiumAddDialog(context, ref);
  }

  @override
  Widget build(BuildContext context) {
    final competitorsAsync = ref.watch(competitorsListProvider);
    final statsAsync = ref.watch(competitorsStatsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: AnimatedGradientBackground(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(competitorsListProvider);
              ref.invalidate(competitorsStatsProvider);
              setState(() {});
              await Future.delayed(const Duration(milliseconds: 500));
            },
            color: Theme.of(context).colorScheme.primary,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            child: competitorsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (e, stack) => _ErrorState(
                error: e.toString(),
                onRetry: () => ref.invalidate(competitorsListProvider),
              ),
              data: (competitors) =>
                  _buildContent(context, competitors, statsAsync),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    List<Competitor> competitors,
    AsyncValue<CompetitorStats> statsAsync,
  ) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: _ScreenHeader(
            onAdd: () => _handleAddTap(context, competitors.length),
            competitorCount: competitors.length,
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: statsAsync.when(
              data: (stats) => _StatsRow(stats: stats),
              loading: () => const _StatsLoading(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: _SearchSortToolbar(
              searchController: _searchCtrl,
              focusNode: _searchFocusNode,
              sortMode: _sortMode,
              resultsCount: _filterAndSort(competitors).length,
              totalCount: competitors.length,
              onSearchChanged: (_) => setState(() {}),
              onSortChanged: (mode) => setState(() => _sortMode = mode),
            ),
          ),
        ),
        if (competitors.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              child: _EmptyCompetitorsState(
                onAdd: () => _handleAddTap(context, competitors.length),
              ),
            ),
          )
        else if (_filterAndSort(competitors).isEmpty)
          SliverToBoxAdapter(
            child: _NoResultsState(
              query: _searchCtrl.text,
              onClear: () {
                _searchCtrl.clear();
                setState(() {});
              },
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 80),
            sliver: _CompetitorsTable(
              competitors: _filterAndSort(competitors),
              onDelete: (c) => _handleDelete(context, c),
              onTap: (c) => _navigateToDetails(context, c),
              onScan: (c) => _handleQuickScan(context, c),
            ),
          ),
      ],
    );
  }

  bool _matches(String? value, String query) {
    return value?.toLowerCase().contains(query) ?? false;
  }

  List<Competitor> _filterAndSort(List<Competitor> competitors) {
    final query = _searchCtrl.text.trim().toLowerCase();
    var filtered = List<Competitor>.of(competitors);
    if (query.isNotEmpty) {
      filtered = filtered.where((c) {
        return c.name.toLowerCase().contains(query) ||
            _matches(c.website, query) ||
            _matches(c.domain, query);
      }).toList();
    }

    switch (_sortMode) {
      case CompetitorSortMode.nameAsc:
        filtered.sort((a, b) => a.name.compareTo(b.name));
        break;
      case CompetitorSortMode.nameDesc:
        filtered.sort((a, b) => b.name.compareTo(a.name));
        break;
      case CompetitorSortMode.productsDesc:
        filtered.sort((a, b) => b.productsCount.compareTo(a.productsCount));
        break;
      case CompetitorSortMode.recentlyScanned:
        filtered.sort((a, b) {
          final aDate = a.lastScanAt ?? DateTime(2000);
          final bDate = b.lastScanAt ?? DateTime(2000);
          return bDate.compareTo(aDate);
        });
        break;
      case CompetitorSortMode.newest:
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
    }
    return filtered;
  }

  Future<void> _handleDelete(BuildContext context, Competitor c) async {
    final confirmed = await _showConfirmDialog(context, c);
    if (!confirmed || !context.mounted) return;

    final result = await ref.read(deleteCompetitorProvider(c.id).future);
    if (!context.mounted) return;

    _showSnackBar(
      context,
      success: result,
      message: result
          ? '${c.name} removed successfully'
          : 'Failed to delete ${c.name}',
    );
  }

  Future<void> _handleQuickScan(BuildContext context, Competitor c) async {
    _showSnackBar(
      context,
      success: true,
      message: '🚀 AI Scan triggered for ${c.name}! Fetching data...',
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        ref.invalidate(competitorsListProvider);
      }
    });
  }

  Future<bool> _showConfirmDialog(BuildContext context, Competitor c) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => Dialog(
            backgroundColor: Colors.transparent,
            child: GlassCard(
              padding: const EdgeInsets.all(24),
              animate: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.danger,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Delete Competitor',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  Text(
                    'Are you sure you want to remove this competitor?',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkSurface2
                          : AppColors.lightSurface2,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                    child: Row(children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurface1
                              : AppColors.lightSurface1,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: c.faviconUrl != null
                              ? Image.network(c.faviconUrl!,
                                  errorBuilder: (_, __, ___) =>
                                      _FallbackAvatar(name: c.name, size: 36))
                              : _FallbackAvatar(name: c.name, size: 36),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            if (c.domain != null)
                              Text(
                                c.domain!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: isDark
                                          ? AppColors.darkSecondary
                                          : AppColors.lightSecondary,
                                    ),
                              ),
                          ],
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppColors.warning.withOpacity(0.2)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: AppColors.warning, size: 14),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'All ${c.productsCount} products and associated AI insights will be permanently deleted. This cannot be undone.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.warning,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Cancel',
                            style: TextStyle(fontSize: 13)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: AppColors.dangerGradient,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Delete',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13)),
                        ),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ) ??
        false;
  }

  void _navigateToDetails(BuildContext context, Competitor c) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CompetitorAnalysisScreen(
          competitorId: c.id,
          competitorName: c.name,
        ),
      ),
    );
  }

  void _showSnackBar(BuildContext context,
      {required bool success, required String message}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(
            success ? Icons.check_circle_rounded : Icons.error_rounded,
            color: success ? AppColors.success : AppColors.danger,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style:
                    const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
          ),
        ]),
        backgroundColor: Theme.of(context).colorScheme.surface,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _showPremiumAddDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => _PremiumAddDialog(ref: ref),
    );
  }
}

// ============================================================
// SORT MODES
// ============================================================
enum CompetitorSortMode {
  recentlyScanned('Recently scanned', Icons.schedule_rounded),
  newest('Newest first', Icons.fiber_new_rounded),
  nameAsc('Name A → Z', Icons.sort_by_alpha_rounded),
  nameDesc('Name Z → A', Icons.sort_by_alpha_rounded),
  productsDesc('Most products', Icons.inventory_2_rounded);

  final String label;
  final IconData icon;
  const CompetitorSortMode(this.label, this.icon);
}

// ============================================================
// SCREEN HEADER
// ============================================================
class _ScreenHeader extends StatelessWidget {
  final VoidCallback onAdd;
  final int competitorCount;
  const _ScreenHeader({required this.onAdd, required this.competitorCount});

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
                    'Competitors',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Monitor & analyze your market rivals',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppColors.darkSecondary
                          : AppColors.lightSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _PlanUsageChip(count: competitorCount),
                ],
              ),
            ),
            if (!isMobile)
              SizedBox(
                height: 36,
                child: ElevatedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add Competitor',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
          ]),
          if (isMobile) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: ElevatedButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add Competitor',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// PLAN USAGE CHIP
// ============================================================
class _PlanUsageChip extends StatelessWidget {
  final int count;
  const _PlanUsageChip({required this.count});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: TierRepository.getCurrentUserTier(),
      builder: (context, snapshot) {
        final tier = snapshot.data ?? 'free';
        final max = TierRepository.getMaxCompetitors(tier);
        final isLimited = count >= max;
        final color = isLimited ? AppColors.warning : AppColors.darkAccent;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: color.withOpacity(0.25)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(
              tier == 'free' ? Icons.lock_outline : Icons.diamond_outlined,
              size: 10,
              color: color,
            ),
            const SizedBox(width: 6),
            Text(
              '${tier.toUpperCase()} • $count/$max',
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ]),
        );
      },
    );
  }
}

// ============================================================
// STATS ROW
// ============================================================
class _StatsRow extends StatelessWidget {
  final CompetitorStats stats;
  const _StatsRow({required this.stats});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;
        final children = [
          _StatChip(
              icon: Icons.storefront_rounded,
              label: 'Total',
              value: stats.total,
              color: AppColors.darkAccent),
          _StatChip(
              icon: Icons.inventory_2_rounded,
              label: 'Products',
              value: stats.products,
              color: AppColors.success),
          _StatChip(
            icon: Icons.check_circle_rounded,
            label: 'Scanned',
            value: stats.scannedThisWeek,
            color: AppColors.info,
            trend: stats.total > 0
                ? '${((stats.scannedThisWeek / stats.total) * 100).round()}%'
                : null,
            trendUp: stats.scannedThisWeek > 0,
          ),
          _StatChip(
              icon: Icons.schedule_rounded,
              label: 'Pending',
              value: stats.pendingScan,
              color: AppColors.warning),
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
      },
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final Color color;
  final String? trend;
  final bool trendUp;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.trend,
    this.trendUp = true,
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
              Row(children: [
                Text(label,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? AppColors.darkSecondary
                          : AppColors.lightSecondary,
                      fontWeight: FontWeight.w500,
                    )),
                if (trend != null) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: (trendUp ? AppColors.success : AppColors.danger)
                          .withOpacity(0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(trend!,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color:
                              trendUp ? AppColors.success : AppColors.danger,
                        )),
                  ),
                ],
              ]),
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

// ============================================================
// SEARCH + SORT TOOLBAR
// ============================================================
class _SearchSortToolbar extends StatelessWidget {
  final TextEditingController searchController;
  final FocusNode focusNode;
  final CompetitorSortMode sortMode;
  final int resultsCount;
  final int totalCount;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<CompetitorSortMode> onSortChanged;

  const _SearchSortToolbar({
    required this.searchController,
    required this.focusNode,
    required this.sortMode,
    required this.resultsCount,
    required this.totalCount,
    required this.onSearchChanged,
    required this.onSortChanged,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;

        if (isWide) {
          return Row(children: [
            Expanded(
              flex: 3,
              child: _SearchBar(
                controller: searchController,
                focusNode: focusNode,
                onChanged: onSearchChanged,
                resultsCount: resultsCount,
                totalCount: totalCount,
              ),
            ),
            const SizedBox(width: 8),
            _SortDropdown(
              currentMode: sortMode,
              onChanged: onSortChanged,
            ),
          ]);
        }
        return Column(children: [
          _SearchBar(
            controller: searchController,
            focusNode: focusNode,
            onChanged: onSearchChanged,
            resultsCount: resultsCount,
            totalCount: totalCount,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: _SortDropdown(
              currentMode: sortMode,
              onChanged: onSortChanged,
            ),
          ),
        ]);
      },
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final int resultsCount;
  final int totalCount;

  const _SearchBar({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.resultsCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasQuery = controller.text.isNotEmpty;

    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Row(children: [
        const SizedBox(width: 12),
        Icon(Icons.search_rounded,
            color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
            size: 16),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: 'Search competitors...',
              hintStyle: TextStyle(
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                fontSize: 13,
              ),
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        if (hasQuery)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$resultsCount / $totalCount',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.warning,
              ),
            ),
          ),
        if (hasQuery)
          GestureDetector(
            onTap: () {
              controller.clear();
              onChanged('');
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Icon(Icons.close_rounded,
                  color: isDark
                      ? AppColors.darkSecondary
                      : AppColors.lightSecondary,
                  size: 16),
            ),
          )
        else
          Container(
            margin: const EdgeInsets.only(right: 10),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
            ),
            child: Text(
              '⌘K',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
              ),
            ),
          ),
      ]),
    );
  }
}

class _SortDropdown extends StatelessWidget {
  final CompetitorSortMode currentMode;
  final ValueChanged<CompetitorSortMode> onChanged;

  const _SortDropdown({
    required this.currentMode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopupMenuButton<CompetitorSortMode>(
      onSelected: onChanged,
      offset: const Offset(0, 40),
      color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      itemBuilder: (_) => CompetitorSortMode.values.map((mode) {
        return PopupMenuItem<CompetitorSortMode>(
          value: mode,
          child: Row(children: [
            Icon(mode.icon,
                size: 16,
                color: mode == currentMode
                    ? AppColors.darkAccent
                    : (isDark
                        ? AppColors.darkSecondary
                        : AppColors.lightSecondary)),
            const SizedBox(width: 10),
            Text(
              mode.label,
              style: TextStyle(
                color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                fontWeight:
                    mode == currentMode ? FontWeight.w600 : FontWeight.w500,
                fontSize: 13,
              ),
            ),
            const Spacer(),
            if (mode == currentMode)
              const Icon(Icons.check_rounded,
                  size: 14, color: AppColors.darkAccent),
          ]),
        );
      }).toList(),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(currentMode.icon,
              size: 16,
              color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 100),
            child: Text(
              currentMode.label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.keyboard_arrow_down_rounded,
              color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
              size: 16),
        ]),
      ),
    );
  }
}

// ============================================================
// COMPETITORS TABLE
// ============================================================
class _CompetitorsTable extends StatelessWidget {
  final List<Competitor> competitors;
  final void Function(Competitor) onDelete;
  final void Function(Competitor) onTap;
  final void Function(Competitor) onScan;

  const _CompetitorsTable({
    required this.competitors,
    required this.onDelete,
    required this.onTap,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _CompetitorRow(
              competitor: competitors[index],
              onDelete: () => onDelete(competitors[index]),
              onTap: () => onTap(competitors[index]),
              onScan: () => onScan(competitors[index]),
            ),
          );
        },
        childCount: competitors.length,
      ),
    );
  }
}

class _CompetitorRow extends StatefulWidget {
  final Competitor competitor;
  final VoidCallback onDelete;
  final VoidCallback onTap;
  final VoidCallback onScan;

  const _CompetitorRow({
    required this.competitor,
    required this.onDelete,
    required this.onTap,
    required this.onScan,
  });

  @override
  State<_CompetitorRow> createState() => _CompetitorRowState();
}

class _CompetitorRowState extends State<_CompetitorRow> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = widget.competitor;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _hovering
                ? (isDark ? AppColors.darkSurface2 : AppColors.lightSurface2)
                : (isDark ? AppColors.darkSurface1 : AppColors.lightSurface1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Row(children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface2 : AppColors.lightSurface2,
                borderRadius: BorderRadius.circular(6),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: c.faviconUrl != null
                    ? Image.network(c.faviconUrl!,
                        width: 32,
                        height: 32,
                        errorBuilder: (_, __, ___) =>
                            _FallbackAvatar(name: c.name, size: 32))
                    : _FallbackAvatar(name: c.name, size: 32),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.name,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (c.domain != null)
                    Text(
                      c.domain!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AppColors.darkSecondary
                                : AppColors.lightSecondary,
                            fontSize: 11,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _StatusBadge(competitor: c),
            const SizedBox(width: 16),
            SizedBox(
              width: 60,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${c.productsCount}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.darkPrimary
                          : AppColors.lightPrimary,
                    ),
                  ),
                  Text(
                    'products',
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark
                          ? AppColors.darkSecondary
                          : AppColors.lightSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 80,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    c.lastScanAt != null
                        ? timeago.format(c.lastScanAt!)
                        : 'Never',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: c.needsUrgentScan
                          ? AppColors.danger
                          : (isDark
                              ? AppColors.darkPrimary
                              : AppColors.lightPrimary),
                    ),
                  ),
                  Text(
                    'last scan',
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark
                          ? AppColors.darkSecondary
                          : AppColors.lightSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (_hovering)
              Row(mainAxisSize: MainAxisSize.min, children: [
                _ActionIcon(
                  icon: Icons.radar_rounded,
                  color: AppColors.success,
                  onTap: widget.onScan,
                ),
                const SizedBox(width: 4),
                _ActionIcon(
                  icon: Icons.delete_outline_rounded,
                  color: AppColors.danger,
                  onTap: widget.onDelete,
                ),
              ])
            else
              const SizedBox(width: 40),
          ]),
        ),
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionIcon({
    required this.icon,
    required this.color,
    required this.onTap,
  });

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

// ============================================================
// STATUS BADGE — ✅ مع إصلاح حالة BLOCKED
// ============================================================
class _StatusBadge extends StatelessWidget {
  final Competitor competitor;
  const _StatusBadge({required this.competitor});

  @override
  Widget build(BuildContext context) {
    // ✅ FIX: المنافسون المحظورون (0 منتجات + تم فحصهم)
    if (competitor.productsCount == 0 && competitor.lastScanAt != null) {
      return const _Badge(label: 'BLOCKED', color: AppColors.danger);
    }

    // ✅ المنافسون العاجلون (لم يُفحصوا منذ فترة طويلة)
    if (competitor.needsUrgentScan) {
      return const _Badge(label: 'URGENT', color: AppColors.warning);
    }

    // ✅ المنافسون المحدثون مؤخراً
    if (competitor.isRecentlyScanned) {
      return const _Badge(label: 'FRESH', color: AppColors.success);
    }

    // ✅ المنافسون النشطون
    return const _Badge(label: 'ACTIVE', color: AppColors.info);
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(label,
          style: TextStyle(
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          )),
    );
  }
}

class _FallbackAvatar extends StatelessWidget {
  final String name;
  final double size;
  const _FallbackAvatar({required this.name, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(size * 0.18),
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.45,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// EMPTY STATE
// ============================================================
class _EmptyCompetitorsState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyCompetitorsState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      animate: false,
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.storefront_rounded,
              color: Colors.white, size: 32),
        ),
        const SizedBox(height: 24),
        Text('No competitors yet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                )),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Text(
            'Add your first competitor to start tracking their products, prices, and strategic AI insights automatically.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDark
                      ? AppColors.darkSecondary
                      : AppColors.lightSecondary,
                  height: 1.5,
                  fontSize: 13,
                ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 40,
          child: ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Add Your First Competitor',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ============================================================
// NO RESULTS STATE
// ============================================================
class _NoResultsState extends StatelessWidget {
  final String query;
  final VoidCallback onClear;

  const _NoResultsState({required this.query, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
        animate: false,
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.search_off_rounded,
                color: AppColors.warning, size: 24),
          ),
          const SizedBox(height: 16),
          Text('No competitors found',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  )),
          const SizedBox(height: 6),
          Text(
            'No results for "$query"',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkSecondary
                      : AppColors.lightSecondary,
                  fontSize: 13,
                ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 36,
            child: OutlinedButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.clear_rounded, size: 14),
              label: const Text('Clear search',
                  style: TextStyle(fontSize: 13)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ============================================================
// ERROR STATE
// ============================================================
class _ErrorState extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          gradientBorder: AppColors.dangerGradient,
          padding: const EdgeInsets.all(24),
          animate: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.danger.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.cloud_off_rounded,
                    color: AppColors.danger, size: 24),
              ),
              const SizedBox(height: 16),
              Text('Failed to load competitors',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      )),
              const SizedBox(height: 6),
              Text(error,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkSecondary
                            : AppColors.lightSecondary,
                        fontSize: 13,
                      ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 20),
              SizedBox(
                height: 36,
                child: ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 14),
                  label: const Text('Retry',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// PREMIUM ADD DIALOG
// ============================================================
class _PremiumAddDialog extends ConsumerStatefulWidget {
  final WidgetRef ref;
  const _PremiumAddDialog({required this.ref});

  @override
  ConsumerState<_PremiumAddDialog> createState() => _PremiumAddDialogState();
}

class _PremiumAddDialogState extends ConsumerState<_PremiumAddDialog> {
  final _nameCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  final _shopifyCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _websiteCtrl.dispose();
    _shopifyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    // ✅ FIX: حفظ الـ references قبل الـ await
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final theme = Theme.of(context);

    try {
      final result = await widget.ref
          .read(addCompetitorProvider(AddCompetitorParams(
            name: _nameCtrl.text.trim(),
            website: _websiteCtrl.text.trim().isNotEmpty
                ? _websiteCtrl.text.trim()
                : null,
            shopifyStore: _shopifyCtrl.text.trim().isNotEmpty
                ? _shopifyCtrl.text.trim()
                : null,
          ))
          .future);

      // ✅ FIX: استخدام mounted من State (لا يشتكي منه المحلل)
      if (!mounted) return;

      if (result) {
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.auto_awesome_rounded,
                  color: AppColors.success, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    '${_nameCtrl.text.trim()} added! AI Scraper will analyze it shortly.',
                    style: const TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 13)),
              ),
            ]),
            backgroundColor: theme.colorScheme.surface,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
            duration: const Duration(seconds: 4),
          ),
        );
      } else {
        if (mounted) {
          setState(() => _error = 'Failed to add competitor. Please try again.');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        child: GlassCard(
          padding: const EdgeInsets.all(24),
          animate: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.add_business_rounded,
                          color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Add Competitor',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text('Track products, prices & AI insights',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: isDark
                                        ? AppColors.darkSecondary
                                        : AppColors.lightSecondary,
                                    fontSize: 12,
                                  )),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded,
                          color: isDark
                              ? AppColors.darkSecondary
                              : AppColors.lightSecondary,
                          size: 18),
                    ),
                  ]),
                  const SizedBox(height: 20),
                  _PremiumTextField(
                    controller: _nameCtrl,
                    label: 'Competitor Name',
                    hint: 'Enter competitor name',
                    icon: Icons.business_rounded,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty)
                            ? 'Name is required'
                            : null,
                  ),
                  const SizedBox(height: 14),
                  _PremiumTextField(
                    controller: _websiteCtrl,
                    label: 'Website',
                    hint: 'https://example.com',
                    icon: Icons.language_rounded,
                    keyboardType: TextInputType.url,
                  ),
                  const SizedBox(height: 14),
                  _PremiumTextField(
                    controller: _shopifyCtrl,
                    label: 'Shopify Store URL (optional)',
                    hint: 'https://store.myshopify.com',
                    icon: Icons.store_rounded,
                    keyboardType: TextInputType.url,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.info.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.info.withOpacity(0.2)),
                    ),
                    child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.auto_awesome_rounded,
                              color: AppColors.info, size: 14),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Our AI will auto-detect the platform (Shopify, WooCommerce, etc.) and generate strategic insights automatically upon first scan.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.info,
                                height: 1.4,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ]),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: AppColors.danger.withOpacity(0.3)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.error_outline_rounded,
                            color: AppColors.danger, size: 14),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!,
                              style: const TextStyle(
                                  color: AppColors.danger, fontSize: 12)),
                        ),
                      ]),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isLoading ? null : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Cancel',
                            style: TextStyle(fontSize: 13)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: GradientButton(
                          text: _isLoading ? 'Adding...' : 'Add Competitor',
                          icon: _isLoading ? null : Icons.check_rounded,
                          isLoading: _isLoading,
                          onPressed: _submit,
                        ),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PremiumTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _PremiumTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
            )),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          enableSuggestions: false,
          autocorrect: false,
          autofillHints: const [],
          style: TextStyle(
            fontSize: 13,
            color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
              fontSize: 13,
            ),
            prefixIcon: Icon(icon,
                size: 16,
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            filled: true,
            fillColor: isDark ? AppColors.darkSurface1 : AppColors.lightSurface1,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  const BorderSide(color: AppColors.darkAccent, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.danger),
            ),
          ),
        ),
      ],
    );
  }
}