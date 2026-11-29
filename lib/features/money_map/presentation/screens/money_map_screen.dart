import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_segmented_control.dart';

enum MoneyMapTab { plan, track, adjust, review }

class MoneyMapScreen extends StatefulWidget {
  const MoneyMapScreen({super.key});

  @override
  State<MoneyMapScreen> createState() => _MoneyMapScreenState();
}

class _MoneyMapScreenState extends State<MoneyMapScreen> {
  MoneyMapTab _currentTab = MoneyMapTab.plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Money Map'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            AppSegmentedControl<MoneyMapTab>(
              items: MoneyMapTab.values,
              selectedItem: _currentTab,
              onChanged: (tab) => setState(() => _currentTab = tab),
              labelBuilder: (tab) {
                switch (tab) {
                  case MoneyMapTab.plan:
                    return 'Plan';
                  case MoneyMapTab.track:
                    return 'Track';
                  case MoneyMapTab.adjust:
                    return 'Adjust';
                  case MoneyMapTab.review:
                    return 'Review';
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.map_outlined,
                          color: AppColors.primaryGold),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Budget Lifecycle: ${_currentTab.name.toUpperCase()}',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'The 4-stage Money Map budgeting workflow (Plan, Track, Adjust, Review) '
                    'with daily rollover calculations will be implemented in Phase 7.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
