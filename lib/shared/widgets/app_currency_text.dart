import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/currency/currency_formatter.dart';

enum CurrencyColorMode { auto, positive, negative, neutral }

/// Stitch Formatted Currency Display with semantic color coding and Indian digit grouping.
class AppCurrencyText extends StatelessWidget {
  const AppCurrencyText({
    super.key,
    required this.paise,
    this.style,
    this.colorMode = CurrencyColorMode.auto,
    this.showSign = false,
  });

  final int paise;
  final TextStyle? style;
  final CurrencyColorMode colorMode;
  final bool showSign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseStyle = style ?? theme.textTheme.titleMedium;

    Color? textColor;
    switch (colorMode) {
      case CurrencyColorMode.auto:
        if (paise > 0) {
          textColor =
              isDark ? AppColors.incomeGreenDark : AppColors.incomeGreen;
        } else if (paise < 0) {
          textColor = isDark ? AppColors.expenseRedDark : AppColors.expenseRed;
        } else {
          textColor = isDark
              ? AppColors.darkTextSecondary
              : AppColors.lightTextSecondary;
        }
      case CurrencyColorMode.positive:
        textColor = isDark ? AppColors.incomeGreenDark : AppColors.incomeGreen;
      case CurrencyColorMode.negative:
        textColor = isDark ? AppColors.expenseRedDark : AppColors.expenseRed;
      case CurrencyColorMode.neutral:
        textColor =
            isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    }

    final formattedText =
        CurrencyFormatter.formatPaise(paise, showSign: showSign);

    return Text(
      formattedText,
      style: baseStyle?.copyWith(
        color: textColor,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
