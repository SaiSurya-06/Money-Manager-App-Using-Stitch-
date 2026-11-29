import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_radii.dart';
import '../../core/constants/app_spacing.dart';

enum AppButtonVariant { primary, secondary, outline, destructive }

/// Standard Stitch App Button with accessibility touch target (minimum 48dp).
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool isFullWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color backgroundColor;
    Color foregroundColor;
    BorderSide borderSide = BorderSide.none;

    switch (variant) {
      case AppButtonVariant.primary:
        backgroundColor = AppColors.primaryGold;
        foregroundColor = AppColors.onPrimaryDark;
      case AppButtonVariant.secondary:
        backgroundColor = isDark
            ? AppColors.darkSurfaceContainer
            : AppColors.lightSurfaceContainer;
        foregroundColor =
            isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
      case AppButtonVariant.outline:
        backgroundColor = Colors.transparent;
        foregroundColor =
            isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        borderSide = BorderSide(
            color: isDark ? AppColors.darkOutline : AppColors.lightOutline);
      case AppButtonVariant.destructive:
        backgroundColor = isDark
            ? AppColors.expenseRedDark.withValues(alpha: 0.2)
            : AppColors.expenseRed.withValues(alpha: 0.1);
        foregroundColor =
            isDark ? AppColors.expenseRedDark : AppColors.expenseRed;
        borderSide = BorderSide(
            color: isDark ? AppColors.expenseRedDark : AppColors.expenseRed);
    }

    Widget child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.0,
              valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
            ),
          )
        : Row(
            mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: foregroundColor),
                const SizedBox(width: AppSpacing.sm),
              ],
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: foregroundColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          );

    return OutlinedButton(
      onPressed: isLoading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        side: borderSide,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        minimumSize: Size(isFullWidth ? double.infinity : 48.0, 48.0),
        elevation: 0,
      ),
      child: child,
    );
  }
}
