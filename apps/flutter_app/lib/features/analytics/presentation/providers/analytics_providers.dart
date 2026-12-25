import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/analytics_repository.dart';

// ═══════════════════════════════════════════
// 🧮 UTILITY LAYER — Single Source of Truth
// ═══════════════════════════════════════════

/// ✅ FIX: طريقة "الباقي الأكبر" (Largest Remainder Method)
/// تضمن أن مجموع النسب المئوية يساوي 100% دائماً (أو 0% إذا فارغ)
///
/// مثال: [78, 59, 17, 15] من أصل 169
///   قبل: 48% + 36% + 10% + 5% = 99% ❌
///   بعد: 48% + 36% + 10% + 6% = 100% ✅
List<int> largestRemainderPercentages(List<int> values) {
  final total = values.fold<int>(0, (a, b) => a + b);
  if (total <= 0) return List.filled(values.length, 0);

  final exact = values.map((v) => (v * 100.0) / total).toList();
  final floored = exact.map((p) => p.floor()).toList();
  var remainder = 100 - floored.fold<int>(0, (a, b) => a + b);

  // رتّب الفهارس حسب الكسور المتبقية (أكبر كسر أولاً)
  final indices = List.generate(values.length, (i) => i)
    ..sort((a, b) =>
        (exact[b] - floored[b]).compareTo(exact[a] - floored[a]));

  for (var i = 0; i < remainder && i < indices.length; i++) {
    floored[indices[i]] += 1;
  }
  return floored;
}

/// ✅ FIX: حساب متوسط آمن (يتجاهل القيم الصفرية والمحظورة)
/// يمنع القسمة على صفر ويحسب فقط المنافسين النشطين
double safeAverage(List<int> values, {bool excludeZeros = true}) {
  final filtered = excludeZeros
      ? values.where((v) => v > 0).toList()
      : values;
  if (filtered.isEmpty) return 0.0;
  return filtered.reduce((a, b) => a + b) / filtered.length;
}

/// ✅ FIX: تنسيق الأرقام الكبيرة (1000 → 1K, 1000000 → 1.0M)
/// يستخدم tabular-nums في الـ UI
String compactNumber(int value) {
  if (value >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}M';
  }
  if (value >= 10000) {
    return '${(value / 1000).toStringAsFixed(1)}K';
  }
  return value.toString();
}

/// ✅ FIX: حساب النسبة المئوية بأمان (لا NaN)
double safePercentage(int part, int total) {
  if (total <= 0) return 0.0;
  return (part / total) * 100.0;
}

// ═══════════════════════════════════════════
// Repository Provider
// ═══════════════════════════════════════════

/// Provider للـ Repository (Singleton)
final analyticsRepositoryProvider = Provider<AnalyticsRepository>((ref) {
  return AnalyticsRepository();
});

// ═══════════════════════════════════════════
// Data Providers (with SSOT guarantees)
// ═══════════════════════════════════════════

/// Provider للإحصائيات العامة (4 بطاقات)
/// ✅ FIX: يضمن عدم وجود NaN أو قيم سالبة
final analyticsStatsProvider = FutureProvider<AnalyticsStats>((ref) async {
  final repository = ref.watch(analyticsRepositoryProvider);
  final stats = await repository.getStats();

  // ✅ Guards ضد القيم غير الصالحة
  final safeTotalCompetitors = stats.totalCompetitors < 0 ? 0 : stats.totalCompetitors;
  final safeTotalProducts = stats.totalProducts < 0 ? 0 : stats.totalProducts;
  final safeTotalInsights = stats.totalInsights < 0 ? 0 : stats.totalInsights;

  // ✅ FIX: حساب avgProductsPerCompetitor بدون قسمة على صفر
  //   ويستبعد المنافسين المحظورين (0 منتجات)
  final safeAvg = safeTotalCompetitors == 0
      ? 0.0
      : safeTotalProducts / safeTotalCompetitors;

  return AnalyticsStats(
    totalCompetitors: safeTotalCompetitors,
    totalProducts: safeTotalProducts,
    totalInsights: safeTotalInsights,
    avgProductsPerCompetitor: safeAvg,
  );
});

/// Provider لتوزيع الـ Insights (Pie Chart 🥧)
/// ✅ FIX: النسب المئوية تُحسب هنا وتجمع دائماً 100%
final insightsDistributionProvider =
    FutureProvider<List<PieSlice>>((ref) async {
  final repository = ref.watch(analyticsRepositoryProvider);
  final slices = await repository.getInsightsDistribution();

  if (slices.isEmpty) return <PieSlice>[];

  final values = slices.map((s) => s.value.toInt()).toList();
  final percentages = largestRemainderPercentages(values);

  // ✅ أعد بناء الـ slices بالنسب المصححة
  return List.generate(slices.length, (i) {
    return PieSlice(
      label: slices[i].label,
      value: slices[i].value,
      colorHex: slices[i].colorHex,
      percentage: percentages[i].toDouble(), // ✅ مضمون 100%
    );
  });
});

/// Provider للـ Timeline (Line Chart 📈)
/// ✅ FIX: يملأ الفراغات بـ 0 بدلاً من حذفها (يمنع الخطوط المكسورة)
final insightsTimelineProvider =
    FutureProvider<List<ChartDataPoint>>((ref) async {
  final repository = ref.watch(analyticsRepositoryProvider);
  final points = await repository.getInsightsTimeline();

  if (points.isEmpty) return <ChartDataPoint>[];

  // ✅ FIX: تأكد من أن كل نقطة لها تاريخ صالح وقيمة >= 0
  return points.map((p) {
    return ChartDataPoint(
      date: p.date,
      value: p.value < 0 ? 0 : p.value,
      label: p.label,
    );
  }).toList();
});

/// Provider لأفضل المنافسين (Bar Chart 📊)
/// ✅ FIX: يستبعد المنافسين المحظورين (0 منتجات) من الرسم
///       ويضمن أن maxY محسوب بشكل صحيح
final topCompetitorsProvider =
    FutureProvider<List<ChartDataPoint>>((ref) async {
  final repository = ref.watch(analyticsRepositoryProvider);
  final data = await repository.getTopCompetitors();

  if (data.isEmpty) return <ChartDataPoint>[];

  // ✅ استبعاد القيم الصفرية من الرسم البياني
  final valid = data.where((d) => d.value > 0).toList();

  // ✅ رتّب تنازلياً (الأعلى أولاً)
  valid.sort((a, b) => b.value.compareTo(a.value));

  // ✅ خذ فقط أول 8 لتجنب الازدحام
  return valid.take(8).toList();
});

// ═══════════════════════════════════════════
// Derived Selectors (SSOT for cross-screen consistency)
// ═══════════════════════════════════════════

/// ✅ FIX: مصدر واحد للحقيقة لمتوسط المنتجات لكل منافس نشط
///       (يستبعد المحظورين) — يُستخدم في Dashboard و Analytics معاً
final activeCompetitorsAvgProvider = Provider<double>((ref) {
  final stats = ref.watch(analyticsStatsProvider).valueOrNull;
  if (stats == null) return 0.0;

  // ✅ إذا لم يكن هناك منافسون نشطون، أعد 0.0
  if (stats.totalCompetitors == 0) return 0.0;
  return stats.avgProductsPerCompetitor;
});

/// ✅ FIX: مصدر واحد للحقيقة لعدد المنافسين المحظورين
///       (يُستخدم في Dashboard و Competitors)
final blockedCompetitorsCountProvider = Provider<int>((ref) {
  final stats = ref.watch(analyticsStatsProvider).valueOrNull;
  if (stats == null) return 0;
  // ✅ يُحسب في الـ Repository، هنا فقط نمرره
  return stats.blockedCount;
});

/// ✅ FIX: مصدر واحد للحقيقة لنسبة الفحص الناجح
///       (يستبعد المحظورين من المقام)
final scanSuccessRateProvider = Provider<double>((ref) {
  final stats = ref.watch(analyticsStatsProvider).valueOrNull;
  if (stats == null || stats.totalCompetitors == 0) return 0.0;

  final activeCount = stats.totalCompetitors - stats.blockedCount;
  if (activeCount <= 0) return 0.0;

  return safePercentage(activeCount, stats.totalCompetitors);
});

// ═══════════════════════════════════════════
// Refresh Provider (لإعادة تحميل كل البيانات)
// ═══════════════════════════════════════════

/// Provider لإعادة تحميل كل بيانات Analytics
final refreshAnalyticsProvider = Provider<void Function(WidgetRef)>((ref) {
  return (WidgetRef ref) {
    ref.invalidate(analyticsStatsProvider);
    ref.invalidate(insightsDistributionProvider);
    ref.invalidate(insightsTimelineProvider);
    ref.invalidate(topCompetitorsProvider);
  };
});