import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand / semantic — same in both modes
  static const Color primary = Color(0xFF1565C0);
  static const Color secondary = Color(0xFF00897B);
  static const Color error = Color(0xFFD32F2F);
  static const Color incomeGreen = Color(0xFF388E3C);
  static const Color expenseRed = Color(0xFFD32F2F);
  static const Color pendingOrange = Color(0xFFF57C00);
  static const Color navRailBg = Color(0xFF1A237E);
  static const Color navRailSelected = Color(0xFF42A5F5);

  // Light-mode surface/text
  static const Color surface = Color(0xFFF5F5F5);
  static const Color cardColor = Colors.white;
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color divider = Color(0xFFE0E0E0);
  static const Color headerBg = Color(0xFFE3F2FD);

  // Dark-mode surface/text
  static const Color darkSurface = Color(0xFF0F1923);
  static const Color darkCard = Color(0xFF1A2535);
  static const Color darkTextPrimary = Color(0xFFECEFF1);
  static const Color darkTextSecondary = Color(0xFF90A4AE);
  static const Color darkDivider = Color(0xFF2D3E50);
  static const Color darkHeaderBg = Color(0xFF1A3248);
  static const Color darkInputFill = Color(0xFF1E2D3E);
}

// ── Adaptive color accessor ───────────────────────────────────────────────────

extension AppColorsX on BuildContext {
  AdaptiveColors get colors =>
      AdaptiveColors(Theme.of(this).brightness == Brightness.dark);
}

class AdaptiveColors {
  final bool dark;

  AdaptiveColors(this.dark);

  // Surface / background
  Color get surface => dark ? AppColors.darkSurface : AppColors.surface;
  Color get card => dark ? AppColors.darkCard : AppColors.cardColor;
  Color get headerBg => dark ? AppColors.darkHeaderBg : AppColors.headerBg;
  Color get inputFill => dark ? AppColors.darkInputFill : Colors.white;
  Color get divider => dark ? AppColors.darkDivider : AppColors.divider;

  // Text
  Color get textPrimary =>
      dark ? AppColors.darkTextPrimary : AppColors.textPrimary;
  Color get textSecondary =>
      dark ? AppColors.darkTextSecondary : AppColors.textSecondary;

  // Brand / semantic (same in both modes)
  Color get primary => AppColors.primary;
  Color get incomeGreen => AppColors.incomeGreen;
  Color get expenseRed => AppColors.expenseRed;
  Color get pendingOrange => AppColors.pendingOrange;
  Color get error => AppColors.error;
  Color get navRailBg => AppColors.navRailBg;
  Color get navRailSelected => AppColors.navRailSelected;
}
