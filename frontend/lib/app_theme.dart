import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ============================================================
// ACADEMIC VITALITY — Design Token System
// Source: DESIGN.md
// ============================================================

/// Toàn bộ màu sắc của hệ thống "Academic Vitality"
abstract class AppColors {
  // ── Primary (Orange brand) ──────────────────────────────────
  static const Color primary = Color(0xFF9F4200);
  static const Color primaryContainer = Color(0xFFFF6D00);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFF582100);
  static const Color inversePrimary = Color(0xFFFFB692);
  static const Color primaryFixedDim = Color(0xFFFFB692);
  static const Color primaryFixed = Color(0xFFFFDBCB);
  static const Color onPrimaryFixed = Color(0xFF341100);
  static const Color onPrimaryFixedVariant = Color(0xFF7A3000);

  // ── Secondary ───────────────────────────────────────────────
  static const Color secondary = Color(0xFF5F5E5E);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFE2DFDE);
  static const Color onSecondaryContainer = Color(0xFF636262);

  // ── Tertiary ────────────────────────────────────────────────
  static const Color tertiary = Color(0xFF5D5E60);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color tertiaryContainer = Color(0xFF999A9C);
  static const Color onTertiaryContainer = Color(0xFF303234);

  // ── Surface (Light) ──────────────────────────────────────────
  static const Color surface = Color(0xFFFAF8FE);
  static const Color surfaceDim = Color(0xFFDBD9DF);
  static const Color surfaceBright = Color(0xFFFAF8FE);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF4F3F8);
  static const Color surfaceContainer = Color(0xFFEFEDF3);
  static const Color surfaceContainerHigh = Color(0xFFE9E7ED);
  static const Color surfaceContainerHighest = Color(0xFFE3E2E7);
  static const Color onSurface = Color(0xFF1A1B1F);
  static const Color onSurfaceVariant = Color(0xFF594136);
  static const Color inverseSurface = Color(0xFF2F3034);
  static const Color inverseOnSurface = Color(0xFFF1F0F6);

  // ── Outline ─────────────────────────────────────────────────
  static const Color outline = Color(0xFF8D7164);
  static const Color outlineVariant = Color(0xFFE2BFB0);

  // ── Error ───────────────────────────────────────────────────
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);

  // ── Semantic ─────────────────────────────────────────────────
  /// Màu thành công (xanh lá)
  static const Color success = Color(0xFF2E7D32);
  static const Color successContainer = Color(0xFFEAF6ED);
  static const Color onSuccess = Color(0xFFFFFFFF);

  /// Màu cảnh báo (vàng)
  static const Color warning = Color(0xFFF57C00);
  static const Color warningContainer = Color(0xFFFFF8E1);

  // ── Dark Surface (Dark mode) ─────────────────────────────────
  static const Color surfaceDark = Color(0xFF111111);
  static const Color surfaceContainerDark = Color(0xFF1E1E1E);
  static const Color surfaceContainerHighDark = Color(0xFF2A2A2A);
  static const Color onSurfaceDark = Color(0xFFE3E2E7);
  static const Color outlineDark = Color(0xFF48484A);
  static const Color outlineVariantDark = Color(0xFF3A3A3C);
}

/// Spacing constants (4px base grid từ DESIGN.md)
abstract class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double containerMargin = 24;
  static const double gutter = 16;
}

/// Border radius constants từ DESIGN.md
abstract class AppRadius {
  static const double sm = 4;    // 0.25rem
  static const double md = 8;    // 0.5rem → buttons, inputs
  static const double lg = 12;   // 0.75rem
  static const double xl = 16;   // 1rem → cards, modals
  static const double xxl = 24;  // 1.5rem
  static const double full = 999; // pill
}

/// Text styles từ DESIGN.md typography
abstract class AppTextStyles {
  static TextStyle headlineXL(BuildContext context) =>
      GoogleFonts.beVietnamPro(
        fontSize: 40,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.02 * 40,
        height: 48 / 40,
        color: Theme.of(context).colorScheme.onSurface,
      );

  static TextStyle headlineLG(BuildContext context) =>
      GoogleFonts.beVietnamPro(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.01 * 32,
        height: 40 / 32,
        color: Theme.of(context).colorScheme.onSurface,
      );

  static TextStyle headlineLGMobile(BuildContext context) =>
      GoogleFonts.beVietnamPro(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 32 / 24,
        color: Theme.of(context).colorScheme.onSurface,
      );

  static TextStyle headlineMD(BuildContext context) =>
      GoogleFonts.beVietnamPro(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 32 / 24,
        color: Theme.of(context).colorScheme.onSurface,
      );

  static TextStyle bodyLG(BuildContext context) =>
      GoogleFonts.beVietnamPro(
        fontSize: 18,
        fontWeight: FontWeight.w400,
        height: 28 / 18,
        color: Theme.of(context).colorScheme.onSurface,
      );

  static TextStyle bodyMD(BuildContext context) =>
      GoogleFonts.beVietnamPro(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 24 / 16,
        color: Theme.of(context).colorScheme.onSurface,
      );

  static TextStyle labelMD(BuildContext context) =>
      GoogleFonts.beVietnamPro(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.01 * 14,
        height: 20 / 14,
        color: Theme.of(context).colorScheme.onSurface,
      );

  static TextStyle labelSM(BuildContext context) =>
      GoogleFonts.beVietnamPro(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 16 / 12,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );
}

// ============================================================
// THEME DATA
// ============================================================

abstract class AppTheme {
  // ── Light Theme ──────────────────────────────────────────────
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.primaryContainer,
        onPrimaryContainer: AppColors.onPrimaryContainer,
        inversePrimary: AppColors.inversePrimary,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onSecondary,
        secondaryContainer: AppColors.secondaryContainer,
        onSecondaryContainer: AppColors.onSecondaryContainer,
        tertiary: AppColors.tertiary,
        onTertiary: AppColors.onTertiary,
        tertiaryContainer: AppColors.tertiaryContainer,
        onTertiaryContainer: AppColors.onTertiaryContainer,
        error: AppColors.error,
        onError: AppColors.onError,
        errorContainer: AppColors.errorContainer,
        onErrorContainer: AppColors.onErrorContainer,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        inverseSurface: AppColors.inverseSurface,
        onInverseSurface: AppColors.inverseOnSurface,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
        surfaceContainerLowest: AppColors.surfaceContainerLowest,
        surfaceContainerLow: AppColors.surfaceContainerLow,
        surfaceContainer: AppColors.surfaceContainer,
        surfaceContainerHigh: AppColors.surfaceContainerHigh,
        surfaceContainerHighest: AppColors.surfaceContainerHighest,
        shadow: Colors.black,
        scrim: Colors.black,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.surface,
      cardColor: AppColors.surfaceContainerLowest,
      dividerColor: AppColors.outlineVariant,
      textTheme: GoogleFonts.beVietnamProTextTheme(base.textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        titleTextStyle: GoogleFonts.beVietnamPro(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: AppColors.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: GoogleFonts.beVietnamPro(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.primaryContainer),
          foregroundColor: AppColors.primaryContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: GoogleFonts.beVietnamPro(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceContainerLowest,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: const BorderSide(color: AppColors.outlineVariant, width: 0.5),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(
              color: AppColors.primaryContainer, width: 2),
        ),
        labelStyle: GoogleFonts.beVietnamPro(
          fontSize: 14,
          color: AppColors.onSurfaceVariant,
        ),
        hintStyle: GoogleFonts.beVietnamPro(
          fontSize: 14,
          color: AppColors.outline,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor:
            AppColors.primaryContainer.withValues(alpha: 0.10),
        labelStyle: GoogleFonts.beVietnamPro(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.primaryContainer,
        ),
        shape: const StadiumBorder(),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        backgroundColor: AppColors.inverseSurface,
        contentTextStyle: GoogleFonts.beVietnamPro(
          color: AppColors.inverseOnSurface,
        ),
      ),
    );
  }

  // ── Dark Theme ───────────────────────────────────────────────
  static ThemeData get dark {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: AppColors.inversePrimary,
        onPrimary: AppColors.onPrimaryFixed,
        primaryContainer: AppColors.primary,
        onPrimaryContainer: AppColors.primaryFixed,
        inversePrimary: AppColors.primary,
        secondary: AppColors.secondaryContainer,
        onSecondary: AppColors.onSecondaryContainer,
        secondaryContainer: AppColors.secondary,
        onSecondaryContainer: AppColors.secondaryContainer,
        tertiary: AppColors.tertiaryContainer,
        onTertiary: AppColors.onTertiaryContainer,
        tertiaryContainer: AppColors.tertiary,
        onTertiaryContainer: AppColors.tertiaryContainer,
        error: Color(0xFFFFB4AB),
        onError: Color(0xFF690005),
        errorContainer: Color(0xFF93000A),
        onErrorContainer: Color(0xFFFFDAD6),
        surface: AppColors.surfaceDark,
        onSurface: AppColors.onSurfaceDark,
        onSurfaceVariant: Color(0xFFD0BCFF),
        inverseSurface: AppColors.onSurfaceDark,
        onInverseSurface: AppColors.surfaceDark,
        outline: AppColors.outlineDark,
        outlineVariant: AppColors.outlineVariantDark,
        surfaceContainerLowest: Color(0xFF0B0B0B),
        surfaceContainerLow: Color(0xFF1A1A1A),
        surfaceContainer: AppColors.surfaceContainerDark,
        surfaceContainerHigh: Color(0xFF252525),
        surfaceContainerHighest: AppColors.surfaceContainerHighDark,
        shadow: Colors.black,
        scrim: Colors.black,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.surfaceDark,
      cardColor: AppColors.surfaceContainerDark,
      dividerColor: AppColors.outlineVariantDark,
      textTheme:
          GoogleFonts.beVietnamProTextTheme(base.textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surfaceDark,
        foregroundColor: AppColors.onSurfaceDark,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.beVietnamPro(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.inversePrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: AppColors.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: GoogleFonts.beVietnamPro(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          elevation: 0,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceContainerDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(
            color: AppColors.outlineVariantDark.withValues(alpha: 0.5),
            width: 0.5,
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceContainerDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: AppColors.outlineVariantDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: AppColors.outlineVariantDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(
              color: AppColors.inversePrimary, width: 2),
        ),
        hintStyle: GoogleFonts.beVietnamPro(
          fontSize: 14,
          color: AppColors.outlineDark,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        backgroundColor: AppColors.onSurfaceDark,
        contentTextStyle: GoogleFonts.beVietnamPro(
          color: AppColors.surfaceDark,
        ),
      ),
    );
  }
}
