import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/theme_provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/widgets/app_bottom_sheet.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_category_chip.dart';
import '../../../../shared/widgets/app_confirmation_dialog.dart';
import '../../../../shared/widgets/app_currency_text.dart';
import '../../../../shared/widgets/app_text_field.dart';

class ComponentGalleryScreen extends ConsumerStatefulWidget {
  const ComponentGalleryScreen({super.key});

  @override
  ConsumerState<ComponentGalleryScreen> createState() =>
      _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState
    extends ConsumerState<ComponentGalleryScreen> {
  int _selectedChip = 0;
  final _textController = TextEditingController(text: 'Sample Input');

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stitch Component Gallery'),
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            tooltip: 'Toggle Theme',
            onPressed: () => ref.read(themeModeProvider.notifier).toggleTheme(),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            // 1. Color Palette Tokens
            Text('1. Brand & Surface Tokens',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _buildColorSwatch(
                    'Gold', AppColors.primaryGold, AppColors.onPrimaryDark),
                _buildColorSwatch(
                    'Income', AppColors.incomeGreen, Colors.white),
                _buildColorSwatch(
                    'Expense', AppColors.expenseRed, Colors.white),
                _buildColorSwatch(
                    'Transfer', AppColors.transferBlue, Colors.white),
                _buildColorSwatch(
                    'Surface',
                    isDark ? AppColors.darkSurface : AppColors.lightSurface,
                    isDark ? Colors.white : Colors.black),
                _buildColorSwatch(
                    'Outline',
                    isDark ? AppColors.darkOutline : AppColors.lightOutline,
                    isDark ? Colors.white : Colors.black),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // 2. Buttons
            Text('2. App Buttons', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppButton(label: 'Primary Action', onPressed: () {}),
                AppButton(
                    label: 'Secondary',
                    variant: AppButtonVariant.secondary,
                    onPressed: () {}),
                AppButton(
                    label: 'Outline',
                    variant: AppButtonVariant.outline,
                    onPressed: () {}),
                AppButton(
                    label: 'Destructive',
                    variant: AppButtonVariant.destructive,
                    onPressed: () {}),
                AppButton(label: 'Loading', isLoading: true, onPressed: () {}),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // 3. Currency Text (INR Formatting)
            Text('3. Currency Text (INR Paise Precision)',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Positive (Income):',
                          style: theme.textTheme.bodyMedium),
                      const AppCurrencyText(paise: 12500000, showSign: true),
                    ],
                  ),
                  const Divider(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Negative (Expense):',
                          style: theme.textTheme.bodyMedium),
                      const AppCurrencyText(paise: -345050, showSign: true),
                    ],
                  ),
                  const Divider(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Neutral / Zero:',
                          style: theme.textTheme.bodyMedium),
                      const AppCurrencyText(
                          paise: 0, colorMode: CurrencyColorMode.neutral),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 4. Interactive Chips
            Text('4. Category Chips', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppCategoryChip(
                  label: 'Groceries',
                  icon: Icons.shopping_basket_outlined,
                  isSelected: _selectedChip == 0,
                  onTap: () => setState(() => _selectedChip = 0),
                ),
                AppCategoryChip(
                  label: 'Salary',
                  icon: Icons.payments_outlined,
                  isSelected: _selectedChip == 1,
                  onTap: () => setState(() => _selectedChip = 1),
                ),
                AppCategoryChip(
                  label: 'Fuel',
                  icon: Icons.local_gas_station_outlined,
                  isSelected: _selectedChip == 2,
                  onTap: () => setState(() => _selectedChip = 2),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // 5. Text Inputs
            Text('5. Text Fields', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              label: 'Transaction Note',
              hint: 'e.g. Monthly internet bill',
              controller: _textController,
              prefixIcon: const Icon(Icons.edit_note),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 6. Modal Dialogs & Sheets
            Text('6. Modal Dialogs & Bottom Sheets',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Open Bottom Sheet',
                    variant: AppButtonVariant.secondary,
                    onPressed: () {
                      AppBottomSheet.show(
                        context: context,
                        title: 'Filter Transactions',
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Select account and category filters.',
                              style: theme.textTheme.bodyMedium,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppButton(
                              label: 'Apply Filters',
                              isFullWidth: true,
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppButton(
                    label: 'Open Dialog',
                    variant: AppButtonVariant.outline,
                    onPressed: () {
                      AppConfirmationDialog.show(
                        context: context,
                        title: 'Confirm Reset',
                        message:
                            'Are you sure you want to delete this item? This action cannot be undone.',
                        confirmLabel: 'Delete',
                        isDestructive: true,
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorSwatch(String label, Color color, Color textColor) {
    return Container(
      width: 90,
      height: 48,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
            color: textColor, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }
}
