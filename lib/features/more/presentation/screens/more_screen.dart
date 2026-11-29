import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/theme_provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_segmented_control.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentThemeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('More'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            // Theme Mode Switcher Card
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.brightness_6_outlined,
                          color: AppColors.primaryGold),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Appearance',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppSegmentedControl<ThemeMode>(
                    items: const [
                      ThemeMode.dark,
                      ThemeMode.light,
                      ThemeMode.system
                    ],
                    selectedItem: currentThemeMode,
                    onChanged: (mode) =>
                        ref.read(themeModeProvider.notifier).setMode(mode),
                    labelBuilder: (mode) {
                      switch (mode) {
                        case ThemeMode.dark:
                          return 'Dark';
                        case ThemeMode.light:
                          return 'Light';
                        case ThemeMode.system:
                          return 'System';
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Design System Component Gallery Entry
            AppCard(
              onTap: () => context.push('/gallery'),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.style_outlined,
                        color: AppColors.primaryGold),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Google Stitch Component Gallery',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Inspect all design tokens, typography, and atomic widgets',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Feature Navigation Hub
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Feature Modules',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _buildFeatureTile(context, Icons.pie_chart_outline,
                      'Categories & Limits', 'F07'),
                  _buildFeatureTile(
                      context, Icons.flag_outlined, 'Savings Goals', 'F09'),
                  _buildFeatureTile(context, Icons.money_off_outlined,
                      'Debt & Loan Tracker', 'F09'),
                  _buildFeatureTile(
                      context, Icons.trending_up, 'Advanced Analytics', 'F10'),
                  _buildFeatureTile(context, Icons.picture_as_pdf_outlined,
                      'Monthly A4 PDF Reports', 'F12'),
                  _buildFeatureTile(context, Icons.qr_code_scanner,
                      'Partner Sharing (QR)', 'F13'),
                  _buildFeatureTile(context, Icons.backup_outlined,
                      'Backup & Restore', 'F14'),
                  _buildFeatureTile(context, Icons.lock_outline,
                      'PIN & Biometric Security', 'F01'),
                  _buildFeatureTile(context, Icons.psychology_outlined,
                      'AI Financial Assistant', 'F11'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureTile(
      BuildContext context, IconData icon, String title, String featureTag) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon,
              size: 20,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(title, style: theme.textTheme.bodyLarge),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceContainerHigh
                  : AppColors.lightSurfaceContainerHigh,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              featureTag,
              style: theme.textTheme.labelSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
