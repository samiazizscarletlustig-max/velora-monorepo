import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_colors.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// 🎨 VELORA MATERIAL 3 THEME — LINEAR-INSPIRED
/// ═══════════════════════════════════════════════════════════════════════════
/// 
/// مبادئ التصميم:
/// 1. Compact Density: مسافات أصغر، عناصر أكثر كثافة (مثل Linear)
/// 2. Subtle Borders: حدود شبه شفافة بدلاً من الظلال
/// 3. Surface Hierarchy: مستويات متعددة للخلفيات (0, 1, 2, 3)
/// 4. Inter Typography: نفس خط Linear
/// 5. Semantic Colors: ألوان دلالية موحدة
/// 
/// ═══════════════════════════════════════════════════════════════════════════

class AppTheme {
  AppTheme._();

  // ═══════════════════════════════════════════════════════════════════════════
  // 🌑 DARK THEME — Linear-like deep blue-gray
  // ═══════════════════════════════════════════════════════════════════════════
  static ThemeData get darkTheme => _build(
        brightness: Brightness.dark,
        // Surface Hierarchy (مستويات الأسطح)
        background: AppColors.darkSurface0,      // أعمق مستوى (خلفية التطبيق)
        surface: AppColors.darkSurface1,         // البطاقات واللوحات
        surfaceVariant: AppColors.darkSurface2,  // العناصر المرتفعة
        surfaceContainerHighest: AppColors.darkSurface3, // العناصر النشطة
        // Borders (حدود شبه شفافة)
        border: AppColors.darkBorder,            // 10% opacity
        borderStrong: AppColors.darkBorderStrong, // 20% opacity
        divider: AppColors.darkDivider,          // 8% opacity
        // Text
        onSurface: AppColors.darkPrimary,
        onSurfaceVariant: AppColors.darkSecondary,
        // Accents
        accent: AppColors.darkAccent,
        accentSecondary: AppColors.darkAccentSecondary,
        // Semantic Colors
        success: AppColors.success,
        warning: AppColors.warning,
        danger: AppColors.danger,
        info: AppColors.info,
      );

  // ═══════════════════════════════════════════════════════════════════════════
  // ☀️ LIGHT THEME — Clean, minimal
  // ═══════════════════════════════════════════════════════════════════════════
  static ThemeData get lightTheme => _build(
        brightness: Brightness.light,
        background: AppColors.lightSurface0,
        surface: AppColors.lightSurface1,
        surfaceVariant: AppColors.lightSurface2,
        surfaceContainerHighest: AppColors.lightSurface3,
        border: AppColors.lightBorder,
        borderStrong: AppColors.lightBorderStrong,
        divider: AppColors.lightDivider,
        onSurface: AppColors.lightPrimary,
        onSurfaceVariant: AppColors.lightSecondary,
        accent: AppColors.lightAccent,
        accentSecondary: AppColors.lightAccentSecondary,
        success: AppColors.success,
        warning: AppColors.warning,
        danger: AppColors.danger,
        info: AppColors.info,
      );

  // ═══════════════════════════════════════════════════════════════════════════
  // 🛠️ THEME BUILDER
  // ═══════════════════════════════════════════════════════════════════════════
  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color surfaceVariant,
    required Color surfaceContainerHighest,
    required Color border,
    required Color borderStrong,
    required Color divider,
    required Color onSurface,
    required Color onSurfaceVariant,
    required Color accent,
    required Color accentSecondary,
    required Color success,
    required Color warning,
    required Color danger,
    required Color info,
  }) {
    final isDark = brightness == Brightness.dark;
    
    // ── Typography: Inter (Linear's font) ──────────────────────────────────
    final baseText = GoogleFonts.interTextTheme(
      isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    );

    final textTheme = baseText.copyWith(
      // Display: للعناوين الكبيرة جداً (مثل الأرقام في Dashboard)
      displayLarge: baseText.displayLarge?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.5, // Linear uses tight letter spacing
        height: 1.1,
      ),
      displayMedium: baseText.displayMedium?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.2,
        height: 1.15,
      ),
      // Headline: للعناوين الرئيسية
      headlineLarge: baseText.headlineLarge?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        height: 1.2,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        height: 1.25,
      ),
      headlineSmall: baseText.headlineSmall?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      // Title: للعناوين الفرعية
      titleLarge: baseText.titleLarge?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        height: 1.3,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      titleSmall: baseText.titleSmall?.copyWith(
        color: onSurfaceVariant,
        fontWeight: FontWeight.w500,
      ),
      // Body: للنصوص العادية
      bodyLarge: baseText.bodyLarge?.copyWith(
        color: onSurface,
        height: 1.5,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        color: onSurfaceVariant,
        height: 1.5,
      ),
      bodySmall: baseText.bodySmall?.copyWith(
        color: onSurfaceVariant,
        fontSize: 12,
        height: 1.4,
      ),
      // Label: للأزرار والـ Chips
      labelLarge: baseText.labelLarge?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        color: onSurfaceVariant,
        fontWeight: FontWeight.w500,
      ),
      labelSmall: baseText.labelSmall?.copyWith(
        color: onSurfaceVariant,
        fontWeight: FontWeight.w500,
        fontSize: 10,
      ),
    );

    // ── Color Scheme ───────────────────────────────────────────────────────
    final scheme = ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: Colors.white,
      secondary: accentSecondary,
      onSecondary: Colors.white,
      tertiary: info,
      onTertiary: Colors.white,
      error: danger,
      onError: Colors.white,
      surface: surface,
      onSurface: onSurface,
      surfaceContainerHighest: surfaceContainerHighest,
      outline: border,
      outlineVariant: divider,
    );

    // ── Theme Data ─────────────────────────────────────────────────────────
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: divider,
      textTheme: textTheme,
      fontFamily: GoogleFonts.inter().fontFamily,
      
      // ── AppBar ─────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: background,
        foregroundColor: onSurface,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: onSurfaceVariant, size: 20),
      ),

      // ── Card — Linear-like: subtle borders, no shadows ─────────────────
      cardTheme: CardTheme(
        color: surface,
        elevation: 0, // Linear doesn't use shadows
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12), // Linear uses 12, not 16
          side: BorderSide(color: border, width: 1),
        ),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),

      // ── Divider ────────────────────────────────────────────────────────
      dividerTheme: DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),

      // ── Icons ──────────────────────────────────────────────────────────
      iconTheme: IconThemeData(
        color: onSurfaceVariant,
        size: 20, // Linear uses smaller icons (20px, not 24px)
      ),

      // ── Elevated Button — Compact, Linear-like ─────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent, // No shadows in Linear
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), // More compact
          minimumSize: const Size(32, 32),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8), // Linear uses 8, not 12
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // ── Outlined Button ────────────────────────────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurface,
          side: BorderSide(color: border, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          minimumSize: const Size(32, 32),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),

      // ── Text Button ────────────────────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          textStyle: textTheme.labelLarge?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // ── Input Fields — Linear-like: subtle, compact ────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceVariant,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: onSurfaceVariant.withOpacity(0.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), // More compact
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: danger, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: danger, width: 1.5),
        ),
      ),

      // ── Chips — Compact, subtle ────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        selectedColor: accent.withOpacity(0.15),
        labelStyle: textTheme.labelMedium?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        side: BorderSide(color: border, width: 1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6), // Linear uses 6, not 10
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),

      // ── Snackbar — Floating, rounded ───────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? AppColors.darkSurface2 : AppColors.lightPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        elevation: 0,
      ),

      // ── Tooltip — Minimal ──────────────────────────────────────────────
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface2 : AppColors.lightPrimary,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: border),
        ),
        textStyle: textTheme.labelSmall?.copyWith(
          color: Colors.white,
          fontSize: 11,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      ),

      // ── Progress Indicators ────────────────────────────────────────────
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        circularTrackColor: border.withOpacity(0.3),
        linearTrackColor: border.withOpacity(0.3),
      ),

      // ── Dialogs — Linear-like: subtle borders ──────────────────────────
      dialogTheme: DialogTheme(
        backgroundColor: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: border, width: 1),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
      ),

      // ── Bottom Sheet ───────────────────────────────────────────────────
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          side: BorderSide(color: border, width: 1),
        ),
      ),

      // ── List Tile — Compact ────────────────────────────────────────────
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        titleTextStyle: textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w500,
        ),
        subtitleTextStyle: textTheme.bodySmall,
        iconColor: onSurfaceVariant,
      ),

      // ── Splash Effect — InkSparkle (premium feel) ──────────────────────
      splashFactory: InkSparkle.splashFactory,
      
      // ── Scrollbar — Minimal ────────────────────────────────────────────
      scrollbarTheme: ScrollbarThemeData(
        thickness: WidgetStateProperty.all(6),
        radius: const Radius.circular(3),
        thumbColor: WidgetStateProperty.all(
          onSurfaceVariant.withOpacity(0.3),
        ),
      ),
    );
  }
}