import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/features/authentication/application/auth_notifier.dart';
import 'package:money_manager/shared/widgets/app_button.dart';
import 'package:money_manager/shared/widgets/app_text_field.dart';

/// Screen for creating the user's primary profile.
class CreateProfileScreen extends ConsumerStatefulWidget {
  const CreateProfileScreen({super.key});

  @override
  ConsumerState<CreateProfileScreen> createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends ConsumerState<CreateProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  ProfileType _selectedType = ProfileType.personal;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter your name');
      return;
    }

    ref.read(authStateProvider.notifier).createProfile(
          name: name,
          type: _selectedType,
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Create Profile'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Let\'s get to know you',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Your name will be used to personalize your dashboard and reports.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              AppTextField(
                label: 'Full Name',
                hint: 'e.g. Sai Surya',
                controller: _nameController,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(color: AppColors.expenseRed),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),

              Text(
                'Profile Type',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Personal'),
                    selected: _selectedType == ProfileType.personal,
                    onSelected: (val) {
                      if (val) setState(() => _selectedType = ProfileType.personal);
                    },
                    selectedColor: AppColors.primaryGold,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  ChoiceChip(
                    label: const Text('Business'),
                    selected: _selectedType == ProfileType.business,
                    onSelected: (val) {
                      if (val) setState(() => _selectedType = ProfileType.business);
                    },
                    selectedColor: AppColors.primaryGold,
                  ),
                ],
              ),

              const Spacer(),

              AppButton(
                label: 'Continue to Security PIN',
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
