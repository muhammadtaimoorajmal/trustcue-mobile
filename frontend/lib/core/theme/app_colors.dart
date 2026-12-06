import 'package:flutter/material.dart';

abstract class AppColors {
  // Brand Anchors
  static const Color deepNavy = Color(0xFF0A2540);
  static const Color lightSurface = Color(0xFFF3F6FA);
  static const Color darkSurface = Color(0xFF0B1220);

  // Brand gradient (hero surfaces)
  static const Color heroStart = Color(0xFF0A2540);
  static const Color heroEnd = Color(0xFF00695C);

  // Accent tints for input categories
  static const Color accentText = Color(0xFF00897B);
  static const Color accentImage = Color(0xFF5E5CE6);
  static const Color accentLink = Color(0xFFE07A00);

  // Light Theme Specifics
  static const Color primaryActionLight = Color(0xFF00695C);
  static const Color primaryActionForegroundLight = Color(0xFFFFFFFF);
  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF4A5568);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color cardSurfaceLight = Color(0xFFFFFFFF);

  // Dark Theme Specifics
  static const Color primaryActionDark = Color(0xFF4DB6AC);
  static const Color primaryActionForegroundDark = Color(0xFF0A2540);
  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFFA9B4C4);
  static const Color borderDark = Color(0xFF243146);
  static const Color cardSurfaceDark = Color(0xFF131D2E);

  // Semantic (Shared/Similar)
  static const Color cautionLight = Color(0xFFFFB300);
  static const Color cautionDark = Color(0xFFFFCA28);
  static const Color cautionForeground = Color(0xFF332200);

  static const Color errorLight = Color(0xFFD32F2F);
  static const Color errorDark = Color(0xFFEF5350);
  static const Color errorForegroundLight = Color(0xFFFFFFFF);
  static const Color errorForegroundDark = Color(0xFF000000);

  static const Color successLight = Color(0xFF388E3C);
  static const Color successDark = Color(0xFF66BB6A);

  // High-Contrast Light Palette (WCAG AAA >= 7:1 targets)
  static const Color highContrastLightSurface = Color(0xFFFFFFFF);
  static const Color highContrastCardSurfaceLight = Color(0xFFFFFFFF);
  static const Color highContrastPrimaryLight = Color(0xFF003D35);
  static const Color highContrastPrimaryForegroundLight = Color(0xFFFFFFFF);
  static const Color highContrastTextPrimaryLight = Color(0xFF000000);
  static const Color highContrastTextSecondaryLight = Color(0xFF1F1F1F);
  static const Color highContrastBorderLight = Color(0xFF212121);
  static const Color highContrastErrorLight = Color(0xFF93000A);
  static const Color highContrastSuccessLight = Color(0xFF1B5E20);

  // High-Contrast Dark Palette (WCAG AAA >= 7:1 targets)
  static const Color highContrastDarkSurface = Color(0xFF000000);
  static const Color highContrastCardSurfaceDark = Color(0xFF121212);
  static const Color highContrastPrimaryDark = Color(0xFF80CBC4);
  static const Color highContrastPrimaryForegroundDark = Color(0xFF000000);
  static const Color highContrastTextPrimaryDark = Color(0xFFFFFFFF);
  static const Color highContrastTextSecondaryDark = Color(0xFFE0E0E0);
  static const Color highContrastBorderDark = Color(0xFFBDBDBD);
  static const Color highContrastErrorDark = Color(0xFFFFB4AB);
  static const Color highContrastSuccessDark = Color(0xFFA5D6A7);
}
