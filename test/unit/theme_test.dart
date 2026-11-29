import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager/app/theme/app_theme.dart';
import 'package:money_manager/core/constants/app_colors.dart';

void main() {
  group('AppTheme (Google Stitch Tokens)', () {
    test('darkTheme has correct background, surface and gold accent', () {
      final darkTheme = AppTheme.darkTheme;
      expect(darkTheme.brightness, Brightness.dark);
      expect(darkTheme.scaffoldBackgroundColor, AppColors.darkBackground);
      expect(darkTheme.colorScheme.primary, AppColors.primaryGold);
      expect(darkTheme.colorScheme.surface, AppColors.darkSurface);
    });

    test('lightTheme has correct background, surface and gold accent', () {
      final lightTheme = AppTheme.lightTheme;
      expect(lightTheme.brightness, Brightness.light);
      expect(lightTheme.scaffoldBackgroundColor, AppColors.lightBackground);
      expect(lightTheme.colorScheme.primary, AppColors.primaryGold);
      expect(lightTheme.colorScheme.surface, AppColors.lightSurface);
    });
  });
}
