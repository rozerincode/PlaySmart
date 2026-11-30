import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Uygulamanın açık ve koyu [ThemeData] tanımları.
///
/// Figma'daki renk ve yazı stilleri burada Material 3 temasına eşlenir.
/// Widget'lar renk ve yazı tipini doğrudan değil, `Theme.of(context)` üzerinden
/// okumalıdır; böylece açık/koyu tema geçişi her yerde kendiliğinden çalışır.
abstract final class AppTheme {
  /// Küçük köşe yarıçapı (Figma: Radius/S).
  static const double radiusS = 10;

  /// Orta köşe yarıçapı (Figma: Radius/M).
  static const double radiusM = 16;

  /// Büyük köşe yarıçapı (Figma: Radius/L).
  static const double radiusL = 24;

  /// Çok büyük köşe yarıçapı (Figma: Radius/XL).
  static const double radiusXL = 32;

  /// Açık tema.
  static ThemeData get light => _build(Brightness.light);

  /// Koyu tema.
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.brand,
          brightness: brightness,
        ).copyWith(
          primary: AppColors.brand,
          secondary: AppColors.accent,
          error: AppColors.error,
          surface: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          surfaceContainerHighest: isDark
              ? AppColors.darkSurfaceAlt
              : AppColors.lightSurfaceAlt,
          onSurface: isDark
              ? AppColors.darkTextPrimary
              : AppColors.lightTextPrimary,
          onSurfaceVariant: isDark
              ? AppColors.darkTextSecondary
              : AppColors.lightTextSecondary,
        );

    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    // ThemeData.textTheme yazı boyutu içermez (boyutlar Theme.of sırasında
    // eklenir). Bileşen temalarına (AppBar, butonlar) verilen stiller boyutsuz
    // kalıp 14 px'e düşmesin diye M3 ölçüleri burada açıkça birleştirilir.
    // Ölçülerdeki kalınlıklar (w500) alınmaz: Nunito-Medium gömülü değildir.
    final sized = _withoutWeights(Typography.englishLike2021)
        .merge(base.textTheme);
    final textTheme = GoogleFonts.nunitoTextTheme(sized)
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    TextStyle? weight(TextStyle? style, FontWeight w) =>
        style?.copyWith(fontWeight: w);

    return base.copyWith(
      scaffoldBackgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      textTheme: textTheme.copyWith(
        displaySmall: weight(textTheme.displaySmall, FontWeight.w900),
        headlineMedium: weight(textTheme.headlineMedium, FontWeight.w900),
        headlineSmall: weight(textTheme.headlineSmall, FontWeight.w800),
        titleLarge: weight(textTheme.titleLarge, FontWeight.w800),
        titleMedium: weight(textTheme.titleMedium, FontWeight.w700),
        labelLarge: weight(textTheme.labelLarge, FontWeight.w800),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: scheme.onSurface,
        titleTextStyle: weight(textTheme.titleLarge, FontWeight.w800),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusL),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXL),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXL)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          textStyle: weight(textTheme.titleMedium, FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusM),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          textStyle: weight(textTheme.titleMedium, FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusM),
          ),
        ),
      ),
    );
  }

  /// [theme] içindeki tüm stillerin kalınlığını kaldırır.
  static TextTheme _withoutWeights(TextTheme theme) {
    TextStyle? strip(TextStyle? style) => style == null
        ? null
        : TextStyle(
            inherit: style.inherit,
            fontSize: style.fontSize,
            height: style.height,
            letterSpacing: style.letterSpacing,
            textBaseline: style.textBaseline,
            leadingDistribution: style.leadingDistribution,
          );
    return TextTheme(
      displayLarge: strip(theme.displayLarge),
      displayMedium: strip(theme.displayMedium),
      displaySmall: strip(theme.displaySmall),
      headlineLarge: strip(theme.headlineLarge),
      headlineMedium: strip(theme.headlineMedium),
      headlineSmall: strip(theme.headlineSmall),
      titleLarge: strip(theme.titleLarge),
      titleMedium: strip(theme.titleMedium),
      titleSmall: strip(theme.titleSmall),
      bodyLarge: strip(theme.bodyLarge),
      bodyMedium: strip(theme.bodyMedium),
      bodySmall: strip(theme.bodySmall),
      labelLarge: strip(theme.labelLarge),
      labelMedium: strip(theme.labelMedium),
      labelSmall: strip(theme.labelSmall),
    );
  }
}
