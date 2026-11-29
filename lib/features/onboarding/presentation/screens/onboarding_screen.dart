import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_radii.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/constants/app_typography.dart';
import 'package:money_manager/features/authentication/application/auth_notifier.dart';
import 'package:money_manager/shared/widgets/app_button.dart';

/// Stitch-styled Onboarding Screen.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, String>> _pages = [
    {
      'title': 'Take Control of Your Money',
      'subtitle':
          'Track every rupee with zero floating-point errors, instant double-entry calculations, and private local storage.',
      'icon': 'account_balance_wallet',
    },
    {
      'title': 'Google Stitch Precision',
      'subtitle':
          'Purpose-built golden yellow and charcoal theme designed for high contrast and financial clarity.',
      'icon': 'insights',
    },
    {
      'title': '100% Offline & Private',
      'subtitle':
          'Your financial records never leave your device. Protected with PBKDF2 PIN hashing and hardware biometrics.',
      'icon': 'security',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              // Header indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: List.generate(
                      _pages.length,
                      (index) => Container(
                        margin: const EdgeInsets.only(right: 6),
                        width: _currentPage == index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? AppColors.primaryGold
                              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                          borderRadius: BorderRadius.circular(AppRadii.full),
                        ),
                      ),
                    ),
                  ),
                  if (_currentPage < _pages.length - 1)
                    TextButton(
                      onPressed: () {
                        ref.read(authStateProvider.notifier).completeOnboarding();
                      },
                      child: Text(
                        'Skip',
                        style: AppTypography.labelLarge.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),

              // Page carousel
              SizedBox(
                height: 340,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemBuilder: (context, index) {
                    final p = _pages[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: AppColors.primaryGold.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.wallet_rounded,
                              size: 48,
                              color: AppColors.primaryGold,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        Text(
                          p['title']!,
                          textAlign: TextAlign.center,
                          style: AppTypography.headlineMedium.copyWith(
                            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          p['subtitle']!,
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              const Spacer(),

              // Action button
              AppButton(
                label: _currentPage == _pages.length - 1 ? 'Get Started' : 'Continue',
                onPressed: () {
                  if (_currentPage < _pages.length - 1) {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  } else {
                    ref.read(authStateProvider.notifier).completeOnboarding();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
