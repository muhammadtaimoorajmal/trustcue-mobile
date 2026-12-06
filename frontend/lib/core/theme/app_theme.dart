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
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        height: 1.2,
      ),
      headlineMedium: TextStyle(
        color: primary,
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
        height: 1.2,
      ),
      headlineSmall: TextStyle(
        color: primary,
        fontSize: 24,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        height: 1.2,
      ),
      titleLarge: TextStyle(
        color: primary,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        height: 1.2,
      ),
      titleMedium: TextStyle(
        color: primary,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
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
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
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

    final radius12 = BorderRadius.circular(12);
    final radius16 = BorderRadius.circular(16);
    final cardSide = isHighContrast
        ? BorderSide(color: border, width: 1.5)
        : BorderSide(color: border);
    final fieldBorder = OutlineInputBorder(
      borderRadius: radius12,
      borderSide: BorderSide(color: border, width: isHighContrast ? 1.5 : 1),
    );
    final textTheme = _buildTextTheme(textPrimary, textSecondary);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surface,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBackground,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(20)),
          side: cardSide,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: border,
        thickness: isHighContrast ? 1.5 : 1.0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(borderRadius: radius12),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          foregroundColor: primary,
          shape: RoundedRectangleBorder(borderRadius: radius12),
          side: BorderSide(
            color: isHighContrast ? border : primary.withValues(alpha: 0.45),
            width: isHighContrast ? 1.5 : 1.2,
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(borderRadius: radius12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: radius12),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: primary, width: 2.0),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: error, width: 1.5),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: error, width: 2.0),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: radius12),
        side: BorderSide(color: border),
        labelStyle: textTheme.labelMedium,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: isHighContrast ? cardSide : BorderSide.none,
        ),
        titleTextStyle: textTheme.titleLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardSurface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: cardSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: radius16,
          side: isHighContrast ? cardSide : BorderSide(color: border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: radius12),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: radius12),
        iconColor: primary,
      ),
      switchTheme: SwitchThemeData(
        thumbIcon: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const Icon(Icons.check, size: 14)
              : null,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.deepNavy.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(color: Colors.white, fontSize: 13),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        shape: RoundedRectangleBorder(borderRadius: radius16),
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
