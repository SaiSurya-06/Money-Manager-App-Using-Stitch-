import 'package:flutter/material.dart';

/// Centralized Google Stitch Color Tokens for Money Manager V2.
abstract final class AppColors {
  // Brand & Accent
  static const Color primaryGold = Color(0xFFF5B800);
  static const Color onPrimaryDark = Color(0xFF1A1A1A);
  static const Color primaryContainerLight = Color(0xFFFFF4D4);
  static const Color primaryContainerDark = Color(0xFF3A2E00);

  // Dark Mode Surface Palette (Charcoal Slate Hierarchy)
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkSurfaceContainer = Color(0xFF252525);
  static const Color darkSurfaceContainerHigh = Color(0xFF2D2D2D);
  static const Color darkOutline = Color(0xFF383838);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFA0A0A0);
  static const Color darkTextTertiary = Color(0xFF6E6E6E);

  // Light Mode Surface Palette (Crisp Off-White Hierarchy)
  static const Color lightBackground = Color(0xFFF8F9FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainer = Color(0xFFF1F3F5);
  static const Color lightSurfaceContainerHigh = Color(0xFFE9ECEF);
  static const Color lightOutline = Color(0xFFDEE2E6);
  static const Color lightTextPrimary = Color(0xFF1A1A1A);
  static const Color lightTextSecondary = Color(0xFF6C757D);
  static const Color lightTextTertiary = Color(0xFFADB5BD);

  // Semantic Financial Colors
  static const Color incomeGreen = Color(0xFF00C853);
  static const Color incomeGreenDark = Color(0xFF00E676);
  static const Color expenseRed = Color(0xFFD32F2F);
  static const Color expenseRedDark = Color(0xFFFF5252);
  static const Color transferBlue = Color(0xFF1E88E5);
  static const Color transferBlueDark = Color(0xFF42A5F5);
  static const Color warningOrange = Color(0xFFFFA000);
  static const Color warningOrangeDark = Color(0xFFFFB300);
}
