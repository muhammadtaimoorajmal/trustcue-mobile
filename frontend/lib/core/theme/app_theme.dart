import 'package:flutter/material.dart';
import 'package:trustcue_mobile/core/theme/app_colors.dart';
import 'package:trustcue_mobile/core/theme/app_semantic_colors.dart';

abstract class AppTheme {
  static const _bodySize = 16.0;
  static const _supportingSize = 14.0;

  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    return TextTheme(
      headlineLarge: TextStyle(
        color: primary,
        fontSize: 32,
        fontWeight: FontWeight.bold,
      ),
      headlineMedium: TextStyle(
        color: primary,
        fontSize: 28,
        fontWeight: FontWeight.bold,
      ),
      headlineSmall: TextStyle(
        color: primary,
        fontSize: 24,
        fontWeight: FontWeight.bold,
      ),
      titleLarge: TextStyle(
        color: primary,
        fontSize: 22,
        fontWeight: FontWeight.bold,
      ),
      titleMedium: TextStyle(
        color: primary,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: TextStyle(
        color: primary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(color: primary, fontSize: _bodySize, height: 1.5),
      bodyMedium: TextStyle(
        color: secondary,
        fontSize: _supportingSize,
        height: 1.4,
      ),
      bodySmall: TextStyle(color: secondary, fontSize: 12, height: 1.4),
      labelLarge: TextStyle(
        color: primary,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      labelMedium: TextStyle(
        color: primary,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      labelSmall: TextStyle(
        color: secondary,
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color primary,
    required Color onPrimary,
    required Color surface,
    required Color onSurface,
    required Color error,
    required Color onError,
    required Color textPrimary,
    required Color textSecondary,
    required Color cardSurface,
    required Color appBarBackground,
    required Color caution,
    required Color cautionForeground,
    required Color success,
    required Color successForeground,
    required Color border,
    bool isHighContrast = false,
  }) {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      surface: surface,
      onSurface: onSurface,
      error: error,
      onError: onError,
    );
    final colorScheme = isHighContrast
        ? baseScheme.copyWith(
            onSurfaceVariant: textSecondary,
            outline: border,
            outlineVariant: border,
          )
        : baseScheme;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surface,
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBackground,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      textTheme: _buildTextTheme(textPrimary, textSecondary),
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: isHighContrast ? 0 : 1,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          side: isHighContrast
              ? BorderSide(color: border, width: 1.5)
              : BorderSide.none,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: border,
        thickness: isHighContrast ? 1.5 : 1.0,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: isHighContrast
          ? InputDecorationTheme(
              border: OutlineInputBorder(
                borderSide: BorderSide(color: border, width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: border, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: primary, width: 2.0),
              ),
            )
          : null,
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
      ),
      extensions: [
        AppSemanticColors(
          caution: caution,
          cautionForeground: cautionForeground,
          success: success,
          successForeground: successForeground,
          border: border,
        ),
      ],
    );
  }

  static ThemeData get lightTheme => _buildTheme(
    brightness: Brightness.light,
    primary: AppColors.primaryActionLight,
    onPrimary: AppColors.primaryActionForegroundLight,
    surface: AppColors.lightSurface,
    onSurface: AppColors.textPrimaryLight,
    error: AppColors.errorLight,
    onError: AppColors.errorForegroundLight,
    textPrimary: AppColors.textPrimaryLight,
    textSecondary: AppColors.textSecondaryLight,
    cardSurface: AppColors.cardSurfaceLight,
    appBarBackground: AppColors.deepNavy,
    caution: AppColors.cautionLight,
    cautionForeground: AppColors.cautionForeground,
    success: AppColors.successLight,
    successForeground: Colors.white,
    border: AppColors.borderLight,
  );

  static ThemeData get darkTheme => _buildTheme(
    brightness: Brightness.dark,
    primary: AppColors.primaryActionDark,
    onPrimary: AppColors.primaryActionForegroundDark,
    surface: AppColors.darkSurface,
    onSurface: AppColors.textPrimaryDark,
    error: AppColors.errorDark,
    onError: AppColors.errorForegroundDark,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    cardSurface: AppColors.cardSurfaceDark,
    appBarBackground: const Color(0xFF05121F),
    caution: AppColors.cautionDark,
    cautionForeground: AppColors.cautionForeground,
    success: AppColors.successDark,
    successForeground: Colors.black,
    border: AppColors.borderDark,
  );

  /// High-contrast light theme tuned for WCAG AAA (>= 7.0:1) legibility.
  static ThemeData get highContrastLightTheme => _buildTheme(
    brightness: Brightness.light,
    primary: AppColors.highContrastPrimaryLight,
    onPrimary: AppColors.highContrastPrimaryForegroundLight,
    surface: AppColors.highContrastLightSurface,
    onSurface: AppColors.highContrastTextPrimaryLight,
    error: AppColors.highContrastErrorLight,
    onError: AppColors.errorForegroundLight,
    textPrimary: AppColors.highContrastTextPrimaryLight,
    textSecondary: AppColors.highContrastTextSecondaryLight,
    cardSurface: AppColors.highContrastCardSurfaceLight,
    appBarBackground: const Color(0xFF000000),
    caution: AppColors.cautionDark,
    cautionForeground: AppColors.highContrastTextPrimaryLight,
    success: AppColors.highContrastSuccessLight,
    successForeground: Colors.white,
    border: AppColors.highContrastBorderLight,
    isHighContrast: true,
  );

  /// High-contrast dark theme tuned for WCAG AAA (>= 7.0:1) legibility.
  static ThemeData get highContrastDarkTheme => _buildTheme(
    brightness: Brightness.dark,
    primary: AppColors.highContrastPrimaryDark,
    onPrimary: AppColors.highContrastPrimaryForegroundDark,
    surface: AppColors.highContrastDarkSurface,
    onSurface: AppColors.highContrastTextPrimaryDark,
    error: AppColors.highContrastErrorDark,
    onError: AppColors.errorForegroundDark,
    textPrimary: AppColors.highContrastTextPrimaryDark,
    textSecondary: AppColors.highContrastTextSecondaryDark,
    cardSurface: AppColors.highContrastCardSurfaceDark,
    appBarBackground: const Color(0xFF000000),
    caution: AppColors.cautionDark,
    cautionForeground: AppColors.highContrastPrimaryForegroundDark,
    success: AppColors.highContrastSuccessDark,
    successForeground: Colors.black,
    border: AppColors.highContrastBorderDark,
    isHighContrast: true,
  );
}
