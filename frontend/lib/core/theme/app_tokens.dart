import 'dart:ui';

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  // Primary colors (docs/designPlan.md)
  static const Color brand = Color(0xFF76E630);
  static const Color onBrand = Color(0xFF0A0B0A);
  static const Color background = Color(0xFF0B0C0B);
  static const Color textPrimary = Color(0xFFF4F6F5);
  static const Color surface = Color(0xFF141615);

  // Other colors
  static const Color brandHover = Color(0xFF62C924);
  static const Color card = Color(0xFF1C1F1D);
  static const Color border = Color(0xFF2B302D);
  static const Color textSecondary = Color(0xFF9CA39F);

  // Semantic colors
  static const Color error = Color(0xFFFF4D4F);
  static const Color warning = Color(0xFFFFB020);
  static const Color info = Color(0xFF38BDF8);
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

abstract final class AppTypography {
  static TextStyle get display => GoogleFonts.outfit(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        height: 1.1,
        color: AppColors.textPrimary,
      );

  static TextStyle get headline => GoogleFonts.outfit(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.2,
        color: AppColors.textPrimary,
      );

  static TextStyle get title => GoogleFonts.outfit(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );

  static TextStyle get body => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: AppColors.textSecondary,
      );

  static TextStyle get bodyPrimary => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        height: 1.45,
        color: AppColors.textPrimary,
      );

  static TextStyle get label => GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.15,
        color: AppColors.textPrimary,
      );

  static TextStyle get mono => GoogleFonts.jetBrainsMono(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: AppColors.textPrimary,
      );
}

@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.card,
    required this.border,
    required this.brandHover,
    required this.warning,
    required this.info,
    required this.cardRadius,
    required this.pagePadding,
  });

  final Color card;
  final Color border;
  final Color brandHover;
  final Color warning;
  final Color info;
  final double cardRadius;
  final double pagePadding;

  static const AppThemeTokens dark = AppThemeTokens(
    card: AppColors.card,
    border: AppColors.border,
    brandHover: AppColors.brandHover,
    warning: AppColors.warning,
    info: AppColors.info,
    cardRadius: AppRadius.lg,
    pagePadding: AppSpacing.lg,
  );

  @override
  AppThemeTokens copyWith({
    Color? card,
    Color? border,
    Color? brandHover,
    Color? warning,
    Color? info,
    double? cardRadius,
    double? pagePadding,
  }) {
    return AppThemeTokens(
      card: card ?? this.card,
      border: border ?? this.border,
      brandHover: brandHover ?? this.brandHover,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      cardRadius: cardRadius ?? this.cardRadius,
      pagePadding: pagePadding ?? this.pagePadding,
    );
  }

  @override
  AppThemeTokens lerp(covariant ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;
    return AppThemeTokens(
      card: Color.lerp(card, other.card, t) ?? card,
      border: Color.lerp(border, other.border, t) ?? border,
      brandHover: Color.lerp(brandHover, other.brandHover, t) ?? brandHover,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      info: Color.lerp(info, other.info, t) ?? info,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t) ?? cardRadius,
      pagePadding: lerpDouble(pagePadding, other.pagePadding, t) ?? pagePadding,
    );
  }
}

abstract final class AppTheme {
  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.brand,
      onPrimary: AppColors.onBrand,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.error,
      onError: AppColors.textPrimary,
    );

    final baseBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: const BorderSide(color: AppColors.border),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: TextTheme(
        displaySmall: AppTypography.display,
        headlineMedium: AppTypography.headline,
        titleMedium: AppTypography.title,
        bodyLarge: AppTypography.bodyPrimary,
        bodyMedium: AppTypography.body,
        labelLarge: AppTypography.label,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        labelStyle: AppTypography.body,
        hintStyle: AppTypography.body.copyWith(
          color: AppColors.textSecondary.withValues(alpha: 0.7),
        ),
        errorStyle: AppTypography.label.copyWith(color: AppColors.error),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        border: baseBorder,
        enabledBorder: baseBorder,
        focusedBorder: baseBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.brand, width: 1.5),
        ),
        errorBorder: baseBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: baseBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.brand.withValues(alpha: 0.45);
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed)) {
              return AppColors.brandHover;
            }
            return AppColors.brand;
          }),
          foregroundColor: WidgetStateProperty.all(AppColors.onBrand),
          minimumSize: WidgetStateProperty.all(const Size.fromHeight(48)),
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 14,
            ),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
          textStyle: WidgetStateProperty.all(
            AppTypography.label.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.onBrand,
            ),
          ),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.brand;
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(AppColors.onBrand),
        side: const BorderSide(color: AppColors.border, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.brand,
          textStyle: AppTypography.label,
        ),
      ),
      extensions: const [AppThemeTokens.dark],
    );
  }
}
