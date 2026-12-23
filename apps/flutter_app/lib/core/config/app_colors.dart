import 'package:flutter/material.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// 🎨 VELORA DESIGN SYSTEM — LINEAR-INSPIRED TOKENS
/// ═══════════════════════════════════════════════════════════════════════════
/// 
/// هذا الملف هو "الشفرة الوراثية" (DNA) لتصميم Velora.
/// كل شاشة تقرأ ألوانها من هنا.
/// 
/// المبادئ:
/// 1. Surface Hierarchy: مستويات متعددة للخلفيات (0, 1, 2, 3)
/// 2. Subtle Borders: حدود شبه شفافة بدلاً من ألوان صلبة
/// 3. Semantic Colors: ألوان دلالية موحدة (success, warning, danger, info)
/// 4. Pro Distinction: ألوان مميزة للخطة المدفوعة
/// 
/// ═══════════════════════════════════════════════════════════════════════════

class AppColors {
  AppColors._();

  // ═══════════════════════════════════════════════════════════════════════════
  // 🌑 DARK MODE — Linear-like deep blue-gray (NOT pure black)
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// الخلفية الرئيسية (أعمق مستوى)
  static const Color darkBackground = Color(0xFF0A0E1A); // أزرق-رمادي عميق (Linear style)
  
  /// مستويات الأسطح (Surface Hierarchy)
  static const Color darkSurface0 = Color(0xFF0A0E1A); // خلفية التطبيق
  static const Color darkSurface1 = Color(0xFF131A2B); // البطاقات واللوحات
  static const Color darkSurface2 = Color(0xFF1C2333); // العناصر المرتفعة
  static const Color darkSurface3 = Color(0xFF252D3D); // العناصر النشطة/المحددة
  
  /// الحدود شبه الشفافة (Subtle Borders) — جوهر تصميم Linear
  static const Color darkBorder = Color(0x1AFFFFFF); // 10% opacity
  static const Color darkBorderStrong = Color(0x33FFFFFF); // 20% opacity
  static const Color darkDivider = Color(0x14FFFFFF); // 8% opacity
  
  /// النصوص
  static const Color darkPrimary = Color(0xFFF8FAFC); // أبيض مائل للرمادي
  static const Color darkSecondary = Color(0xFF94A3B8); // رمادي فاتح
  static const Color darkTertiary = Color(0xFF64748B); // رمادي متوسط
  static const Color darkMuted = Color(0xFF475569); // رمادي داكن
  
  /// ألوان التمييز (Accent)
  static const Color darkAccent = Color(0xFF6366F1); // Indigo (Linear primary)
  static const Color darkAccentSecondary = Color(0xFF8B5CF6); // Purple
  static const Color darkAccentTertiary = Color(0xFF3B82F6); // Blue

  // ═══════════════════════════════════════════════════════════════════════════
  // ☀️ LIGHT MODE — Clean, minimal
  // ═══════════════════════════════════════════════════════════════════════════
  
  static const Color lightBackground = Color(0xFFFAFAFA);
  static const Color lightSurface0 = Color(0xFFFAFAFA);
  static const Color lightSurface1 = Color(0xFFFFFFFF);
  static const Color lightSurface2 = Color(0xFFF8FAFC);
  static const Color lightSurface3 = Color(0xFFF1F5F9);
  
  static const Color lightBorder = Color(0x1A000000); // 10% black
  static const Color lightBorderStrong = Color(0x33000000); // 20% black
  static const Color lightDivider = Color(0x14000000); // 8% black
  
  static const Color lightPrimary = Color(0xFF0F172A);
  static const Color lightSecondary = Color(0xFF64748B);
  static const Color lightTertiary = Color(0xFF94A3B8);
  static const Color lightMuted = Color(0xFFCBD5E1);
  
  static const Color lightAccent = Color(0xFF6366F1);
  static const Color lightAccentSecondary = Color(0xFF8B5CF6);
  static const Color lightAccentTertiary = Color(0xFF3B82F6);

  // ═══════════════════════════════════════════════════════════════════════════
  // 🎯 SEMANTIC COLORS — موحدة للوضعين
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Success (أخضر)
  static const Color success = Color(0xFF10B981);
  static const Color successBg = Color(0x1A10B981); // 10% opacity background
  static const Color successBorder = Color(0x3310B981); // 20% opacity border
  
  /// Warning (برتقالي/أصفر)
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningBg = Color(0x1AF59E0B);
  static const Color warningBorder = Color(0x33F59E0B);
  
  /// Danger (أحمر)
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerBg = Color(0x1AEF4444);
  static const Color dangerBorder = Color(0x33EF4444);
  
  /// Info (أزرق)
  static const Color info = Color(0xFF3B82F6);
  static const Color infoBg = Color(0x1A3B82F6);
  static const Color infoBorder = Color(0x333B82F6);

  // ═══════════════════════════════════════════════════════════════════════════
  // 👑 PRO PLAN COLORS — تمييز الخطة المدفوعة
  // ═══════════════════════════════════════════════════════════════════════════
  
  static const Color proGold = Color(0xFFF59E0B);
  static const Color proGoldBg = Color(0x1AF59E0B);
  static const Color proGoldBorder = Color(0x33F59E0B);
  
  static const LinearGradient proGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFEF4444)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ═══════════════════════════════════════════════════════════════════════════
  // 🎨 EXTENDED PALETTE — ألوان إضافية للرسوم البيانية والتلوين
  // ═══════════════════════════════════════════════════════════════════════════
  
  static const Color purple = Color(0xFF8B5CF6);
  static const Color pink = Color(0xFFEC4899);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color teal = Color(0xFF14B8A6);
  static const Color orange = Color(0xFFF97316);

  // ═══════════════════════════════════════════════════════════════════════════
  // 🌈 GRADIENTS — تدرجات أساسية فقط (Linear style: minimal)
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// التدرج الأساسي (يُستخدم للشعار والأزرار الرئيسية)
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// تدرج النجاح
  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF34D399)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// تدرج الخطر
  static const LinearGradient dangerGradient = LinearGradient(
    colors: [Color(0xFFEF4444), Color(0xFFF87171)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// تدرج التحذير
  static const LinearGradient warningGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFFBBF24)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// تدرج المعلومات
  static const LinearGradient infoGradient = LinearGradient(
    colors: [Color(0xFF3B82F6), Color(0xFF60A5FA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// تدرج وردي-بنفسجي (للميزات الخاصة)
  static const LinearGradient pinkGradient = LinearGradient(
    colors: [Color(0xFFEC4899), Color(0xFF8B5CF6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// تدرج الرسوم البيانية (متعدد الألوان)
  static const LinearGradient chartGradient = LinearGradient(
    colors: [
      Color(0xFF6366F1),
      Color(0xFF8B5CF6),
      Color(0xFFEC4899),
      Color(0xFFF97316),
    ],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // ═══════════════════════════════════════════════════════════════════════════
  // 📊 CHART COLORS — ألوان الرسوم البيانية
  // ═══════════════════════════════════════════════════════════════════════════
  
  static const List<Color> chartColors = [
    Color(0xFF6366F1), // Indigo
    Color(0xFF8B5CF6), // Purple
    Color(0xFFEC4899), // Pink
    Color(0xFFF97316), // Orange
    Color(0xFF14B8A6), // Teal
    Color(0xFF06B6D4), // Cyan
  ];

  static Color chartColorAt(int index) =>
      chartColors[index % chartColors.length];

  // ═══════════════════════════════════════════════════════════════════════════
  // 🛠️ HELPER FUNCTIONS — دوال مساعدة
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// الحصول على لون الخلفية حسب الوضع
  static Color getBackground(bool isDark) => 
      isDark ? darkSurface0 : lightSurface0;
  
  /// الحصول على لون السطح حسب الوضع
  static Color getSurface(bool isDark) => 
      isDark ? darkSurface1 : lightSurface1;
  
  /// الحصول على لون الحدود حسب الوضع
  static Color getBorder(bool isDark) => 
      isDark ? darkBorder : lightBorder;
  
  /// الحصول على لون النص الأساسي حسب الوضع
  static Color getPrimaryText(bool isDark) => 
      isDark ? darkPrimary : lightPrimary;
  
  /// الحصول على لون النص الثانوي حسب الوضع
  static Color getSecondaryText(bool isDark) => 
      isDark ? darkSecondary : lightSecondary;

  // ═══════════════════════════════════════════════════════════════════════════
  // 🎯 LEGACY COMPATIBILITY — للحفاظ على التوافق مع الكود القديم
  // ═══════════════════════════════════════════════════════════════════════════
  // 
  // هذه المتغيرات موجودة لضمان عدم كسر أي كود حالي.
  // يمكن إزالتها لاحقاً بعد تحديث جميع الشاشات.
  //
  
  @Deprecated('Use darkSurface1 instead')
  static const Color darkSurface = darkSurface1;
  
  @Deprecated('Use darkSurface2 instead')
  static const Color darkSurfaceVariant = darkSurface2;
  
  @Deprecated('Use lightSurface1 instead')
  static const Color lightSurface = lightSurface1;
  
  @Deprecated('Use lightSurface2 instead')
  static const Color lightSurfaceVariant = lightSurface2;
  
  @Deprecated('Use success instead')
  static const Color successLight = Color(0xFF34D399);
  
  @Deprecated('Use success instead')
  static const Color successDark = Color(0xFF059669);
  
  @Deprecated('Use warning instead')
  static const Color warningLight = Color(0xFFFBBF24);
  
  @Deprecated('Use warning instead')
  static const Color warningDark = Color(0xFFD97706);
  
  @Deprecated('Use danger instead')
  static const Color dangerLight = Color(0xFFF87171);
  
  @Deprecated('Use danger instead')
  static const Color dangerDark = Color(0xFFDC2626);
  
  @Deprecated('Use info instead')
  static const Color infoLight = Color(0xFF60A5FA);
  
  @Deprecated('Use info instead')
  static const Color infoDark = Color(0xFF2563EB);

  // ═══════════════════════════════════════════════════════════════════════════
  // 🎨 OVERLAY HELPERS — دوال الشفافية
  // ═══════════════════════════════════════════════════════════════════════════
  
  static Color accentWithOpacity(double opacity, {bool isDark = true}) =>
      (isDark ? darkAccent : lightAccent).withOpacity(opacity);

  static Color surfaceWithOpacity(double opacity, {bool isDark = true}) =>
      (isDark ? darkSurface1 : lightSurface1).withOpacity(opacity);

  static Color successWithOpacity(double opacity) => success.withOpacity(opacity);
  static Color warningWithOpacity(double opacity) => warning.withOpacity(opacity);
  static Color dangerWithOpacity(double opacity) => danger.withOpacity(opacity);
  static Color infoWithOpacity(double opacity) => info.withOpacity(opacity);
}