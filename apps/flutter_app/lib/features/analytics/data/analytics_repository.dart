import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ═══════════════════════════════════════════
// Data Classes (مع إصلاحات سلامة البيانات)
// ═══════════════════════════════════════════

/// نقطة بيانات للرسم البياني (Line/Bar)
class ChartDataPoint {
  final DateTime date;
  final double value;
  final String? label;

  ChartDataPoint({
    required this.date,
    required this.value,
    this.label,
  });

  /// ✅ FIX: factory آمن للقيم السالبة أو الفارغة
  factory ChartDataPoint.safe({
    required DateTime date,
    required double value,
    String? label,
  }) {
    return ChartDataPoint(
      date: date,
      value: value < 0 ? 0 : value, // ✅ لا قيم سالبة
      label: label,
    );
  }
}

/// قطاع في Pie Chart
class PieSlice {
  final String label;
  final double value;
  final String colorHex;
  final double percentage; // ✅ FIX: حقل جديد للنسبة المئوية

  PieSlice({
    required this.label,
    required this.value,
    required this.colorHex,
    this.percentage = 0.0, // ✅ قيمة افتراضية للتوافق الرجعي
  });

  /// ✅ FIX: نسخة مع نسبة مئوية محدثة
  PieSlice copyWithPercentage(double newPercentage) {
    return PieSlice(
      label: label,
      value: value,
      colorHex: colorHex,
      percentage: newPercentage,
    );
  }
}

/// بيانات إحصائيات Analytics العامة
class AnalyticsStats {
  final int totalCompetitors;
  final int totalProducts;
  final int totalInsights;
  final double avgProductsPerCompetitor;
  final int blockedCount; // ✅ FIX: حقل جديد للمحظورين (0 منتجات)
  final int activeCount; // ✅ FIX: المنافسون النشطون فقط

  AnalyticsStats({
    required this.totalCompetitors,
    required this.totalProducts,
    required this.totalInsights,
    required this.avgProductsPerCompetitor,
    this.blockedCount = 0,
    this.activeCount = 0,
  });

  factory AnalyticsStats.empty() => AnalyticsStats(
        totalCompetitors: 0,
        totalProducts: 0,
        totalInsights: 0,
        avgProductsPerCompetitor: 0.0,
        blockedCount: 0,
        activeCount: 0,
      );

  /// ✅ FIX: Factory من JSON (للتوافق مع API)
  factory AnalyticsStats.fromJson(Map<String, dynamic> json) {
    return AnalyticsStats(
      totalCompetitors: (json['total_competitors'] as num?)?.toInt() ?? 0,
      totalProducts: (json['total_products'] as num?)?.toInt() ?? 0,
      totalInsights: (json['total_insights'] as num?)?.toInt() ?? 0,
      avgProductsPerCompetitor:
          (json['avg_products_per_competitor'] as num?)?.toDouble() ?? 0.0,
      blockedCount: (json['blocked_count'] as num?)?.toInt() ?? 0,
      activeCount: (json['active_count'] as num?)?.toInt() ?? 0,
    );
  }

  /// ✅ FIX: تحويل إلى JSON (للتوافق مع API)
  Map<String, dynamic> toJson() {
    return {
      'total_competitors': totalCompetitors,
      'total_products': totalProducts,
      'total_insights': totalInsights,
      'avg_products_per_competitor': avgProductsPerCompetitor,
      'blocked_count': blockedCount,
      'active_count': activeCount,
    };
  }
}

// ═══════════════════════════════════════════
// Repository (مع إصلاحات سلامة البيانات)
// ═══════════════════════════════════════════

/// Repository لجلب بيانات Analytics (معزولة تماماً للمستخدم الحالي)
class AnalyticsRepository {
  final SupabaseClient _client;

  AnalyticsRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// الحصول على معرف المستخدم الحالي
  String? get _currentUserId => _client.auth.currentUser?.id;

  /// ✅ FIX: جلب الإحصائيات العامة مع حساب المنافسين المحظورين
  Future<AnalyticsStats> getStats() async {
    final userId = _currentUserId;
    if (userId == null) return AnalyticsStats.empty();

    try {
      // 1. جلب منافسي المستخدم الحالي فقط
      final competitorsRes = await _client
          .from('competitors')
          .select('id')
          .eq('user_id', userId);

      final competitorIds =
          competitorsRes.map((c) => c['id'] as String).toList();
      final totalCompetitors = competitorIds.length;

      if (totalCompetitors == 0) {
        return AnalyticsStats.empty();
      }

      // 2. حساب المنتجات لهؤلاء المنافسين فقط
      final productsRes = await _client
          .from('products')
          .select('id')
          .inFilter('competitor_id', competitorIds);

      final totalProducts = productsRes.length;

      // 3. حساب الرؤى لهؤلاء المنافسين فقط
      final insightsRes = await _client
          .from('ai_insights')
          .select('id')
          .inFilter('competitor_id', competitorIds);

      final totalInsights = insightsRes.length;

      // ✅ FIX: حساب عدد المنتجات لكل منافس (لكشف المحظورين)
      final productsByCompetitor = <String, int>{};
      for (final compId in competitorIds) {
        final compProducts = await _client
            .from('products')
            .select('id')
            .eq('competitor_id', compId);
        productsByCompetitor[compId] = compProducts.length;
      }

      // ✅ FIX: حساب المنافسين المحظورين (0 منتجات + تم فحصهم)
      final blockedCount = productsByCompetitor.values.where((count) => count == 0).length;
      final activeCount = totalCompetitors - blockedCount;

      // ✅ FIX: حساب المتوسط بناءً على المنافسين النشطين فقط (بدون المحظورين)
      final avgProducts = activeCount > 0
          ? totalProducts / activeCount
          : 0.0;

      return AnalyticsStats(
        totalCompetitors: totalCompetitors,
        totalProducts: totalProducts,
        totalInsights: totalInsights,
        avgProductsPerCompetitor:
            double.parse(avgProducts.toStringAsFixed(1)),
        blockedCount: blockedCount,
        activeCount: activeCount,
      );
    } catch (e) {
      debugPrint('❌ Error getting analytics stats: $e');
      return AnalyticsStats.empty();
    }
  }

  /// 📊 توزيع الـ Insights حسب Severity (Pie Chart) - معزول للمستخدم
  /// ✅ FIX: يحسب النسب المئوية باستخدام Largest Remainder Method
  Future<List<PieSlice>> getInsightsDistribution() async {
    final userId = _currentUserId;
    if (userId == null) return [];

    try {
      final competitorsRes = await _client
          .from('competitors')
          .select('id')
          .eq('user_id', userId);

      final competitorIds =
          competitorsRes.map((c) => c['id'] as String).toList();
      if (competitorIds.isEmpty) return [];

      final insights = await _client
          .from('ai_insights')
          .select('severity')
          .inFilter('competitor_id', competitorIds);

      final counts = <String, int>{
        'critical': 0,
        'high': 0,
        'medium': 0,
        'low': 0,
      };

      for (final insight in insights) {
        final severity =
            (insight['severity'] as String? ?? 'low').toLowerCase();
        if (counts.containsKey(severity)) {
          counts[severity] = counts[severity]! + 1;
        }
      }

      final colors = {
        'critical': 'EF4444',
        'high': 'F59E0B',
        'medium': '3B82F6',
        'low': '10B981',
      };

      final slices = counts.entries
          .where((e) => e.value > 0)
          .map((e) => PieSlice(
                label: e.key[0].toUpperCase() + e.key.substring(1),
                value: e.value.toDouble(),
                colorHex: colors[e.key]!,
              ))
          .toList();

      // ✅ FIX: تطبيق Largest Remainder Method للنسب المئوية
      final values = slices.map((s) => s.value.toInt()).toList();
      final percentages = _largestRemainderPercentages(values);

      // ✅ FIX: إعادة بناء الـ slices بالنسب المصححة
      return List.generate(slices.length, (i) {
        return slices[i].copyWithPercentage(percentages[i].toDouble());
      });
    } catch (e) {
      debugPrint('❌ Error getting insights distribution: $e');
      return [];
    }
  }

  /// ✅ FIX: Largest Remainder Method (مضمون 100%)
  List<int> _largestRemainderPercentages(List<int> values) {
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total <= 0) return List.filled(values.length, 0);

    final exact = values.map((v) => (v * 100.0) / total).toList();
    final floored = exact.map((p) => p.floor()).toList();
    var remainder = 100 - floored.fold<int>(0, (a, b) => a + b);

    final indices = List.generate(values.length, (i) => i)
      ..sort((a, b) =>
          (exact[b] - floored[b]).compareTo(exact[a] - floored[a]));

    for (var i = 0; i < remainder && i < indices.length; i++) {
      floored[indices[i]] += 1;
    }
    return floored;
  }

  /// 📈 Insights عبر الزمن (Line Chart - آخر 30 يوم) - معزول للمستخدم
  /// ✅ FIX: يملأ الفراغات بـ 0 (يمنع الخطوط المكسورة)
  Future<List<ChartDataPoint>> getInsightsTimeline() async {
    final userId = _currentUserId;
    if (userId == null) return [];

    try {
      final competitorsRes = await _client
          .from('competitors')
          .select('id')
          .eq('user_id', userId);

      final competitorIds =
          competitorsRes.map((c) => c['id'] as String).toList();
      if (competitorIds.isEmpty) return [];

      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      final insights = await _client
          .from('ai_insights')
          .select('created_at')
          .inFilter('competitor_id', competitorIds)
          .gte('created_at', thirtyDaysAgo.toIso8601String());

      final countsByDate = <String, int>{};
      for (final insight in insights) {
        final dateStr = insight['created_at'] as String;
        final date = DateTime.tryParse(dateStr);
        if (date != null) {
          final key =
              '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
          countsByDate[key] = (countsByDate[key] ?? 0) + 1;
        }
      }

      // ✅ FIX: ملء الفراغات بـ 0 (كل يوم في آخر 30 يوم)
      final points = <ChartDataPoint>[];
      for (var i = 29; i >= 0; i--) {
        final date = DateTime.now().subtract(Duration(days: i));
        final key =
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        points.add(ChartDataPoint.safe(
          date: date,
          value: (countsByDate[key] ?? 0).toDouble(),
        ));
      }

      return points;
    } catch (e) {
      debugPrint('❌ Error getting insights timeline: $e');
      return [];
    }
  }

  /// 🏆 أفضل 5 منافسين (Bar Chart) - معزول للمستخدم
  /// ✅ FIX: يستبعد المنافسين المحظورين (0 منتجات)
  Future<List<ChartDataPoint>> getTopCompetitors() async {
    final userId = _currentUserId;
    if (userId == null) return [];

    try {
      final competitorsRes = await _client
          .from('competitors')
          .select('id, name')
          .eq('user_id', userId);

      final results = <ChartDataPoint>[];

      for (final competitor in competitorsRes) {
        final compId = competitor['id'] as String;
        final compName = competitor['name'] as String? ?? 'Unknown';

        // حساب عدد المنتجات لهذا المنافس تحديداً
        final productsRes = await _client
            .from('products')
            .select('id')
            .eq('competitor_id', compId);

        final productsCount = productsRes.length;

        // ✅ FIX: استبعاد المنافسين المحظورين (0 منتجات)
        if (productsCount > 0) {
          results.add(ChartDataPoint.safe(
            date: DateTime.now(),
            value: productsCount.toDouble(),
            label: compName,
          ));
        }
      }

      // ترتيب من الأعلى للأقل وأخذ أفضل 8 فقط
      results.sort((a, b) => b.value.compareTo(a.value));
      return results.take(8).toList();
    } catch (e) {
      debugPrint('❌ Error getting top competitors: $e');
      return [];
    }
  }
}
