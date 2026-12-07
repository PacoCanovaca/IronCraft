import 'dart:ui';

import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const Color background = Color(0xFF0F1115);
  static const Color surface = Color(0xFF181C23);
  static const Color surfaceBorder = Color(0xFF282E3A);
  static const Color primary = Color(0xFFFF6B35);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFFF3F5F8);
  static const Color textSecondary = Color(0xFF9BA4B5);
  static const Color success = Color(0xFF22C55E);
  static const Color error = Color(0xFFEF4444);
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double pill = 999;
}

abstract final class AppTypography {
  static const TextStyle headline = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    color: AppColors.textPrimary,
  );

  static const TextStyle title = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  static const TextStyle label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    color: AppColors.textPrimary,
  );
}

@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.surfaceBorder,
    required this.success,
    required this.cardRadius,
    required this.pagePadding,
  });

  final Color surfaceBorder;
  final Color success;
  final double cardRadius;
  final double pagePadding;

  static const AppThemeTokens dark = AppThemeTokens(
    surfaceBorder: AppColors.surfaceBorder,
    success: AppColors.success,
    cardRadius: AppRadius.lg,
    pagePadding: AppSpacing.lg,
  );

  @override
  AppThemeTokens copyWith({
    Color? surfaceBorder,
    Color? success,
    double? cardRadius,
    double? pagePadding,
  }) {
    return AppThemeTokens(
      surfaceBorder: surfaceBorder ?? this.surfaceBorder,
      success: success ?? this.success,
      cardRadius: cardRadius ?? this.cardRadius,
      pagePadding: pagePadding ?? this.pagePadding,
    );
  }

  @override
  AppThemeTokens lerp(covariant ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;
    return AppThemeTokens(
      surfaceBorder: Color.lerp(surfaceBorder, other.surfaceBorder, t) ?? surfaceBorder,
      success: Color.lerp(success, other.success, t) ?? success,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t) ?? cardRadius,
      pagePadding: lerpDouble(pagePadding, other.pagePadding, t) ?? pagePadding,
    );
  }
}

abstract final class AppTheme {
  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.error,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: const TextTheme(
        headlineMedium: AppTypography.headline,
        titleMedium: AppTypography.title,
        bodyMedium: AppTypography.body,
        labelLarge: AppTypography.label,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      extensions: const [AppThemeTokens.dark],
    );
  }
}
