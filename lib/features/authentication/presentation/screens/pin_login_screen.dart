import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_radii.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/constants/app_typography.dart';
import 'package:money_manager/features/authentication/application/auth_notifier.dart';

/// Screen for unlocking the application using 4-digit PIN or Biometrics.
class PinLoginScreen extends ConsumerStatefulWidget {
  const PinLoginScreen({super.key});

  @override
  ConsumerState<PinLoginScreen> createState() => _PinLoginScreenState();
}

class _PinLoginScreenState extends ConsumerState<PinLoginScreen> {
  String _enteredPin = '';

  void _onKeyTap(String digit) {
    if (_enteredPin.length < 4) {
      setState(() => _enteredPin += digit);
      if (_enteredPin.length == 4) {
        final success = ref.read(authStateProvider.notifier).unlockWithPin(_enteredPin);
        if (!success) {
          setState(() => _enteredPin = '');
        }
      }
    }
  }

  void _onBackspace() {
    if (_enteredPin.isNotEmpty) {
      setState(() => _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authState = ref.watch(authStateProvider);
    final profileName = authState.activeProfile?.name ?? 'User';

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.xxl),
              // Avatar
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryGold.withOpacity(0.2),
                ),
                child: const Center(
                  child: Icon(
                    Icons.person_rounded,
                    size: 36,
                    color: AppColors.primaryGold,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Welcome back, $profileName',
                style: AppTypography.headlineMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                authState.isLockedOut
                    ? 'Account temporarily locked out'
                    : 'Enter your 4-digit PIN to unlock',
                style: AppTypography.bodyMedium.copyWith(
                  color: authState.isLockedOut
                      ? AppColors.semanticError
                      : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // PIN Indicators
              if (!authState.isLockedOut)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (index) {
                    final isFilled = index < _enteredPin.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isFilled
                            ? AppColors.primaryGold
                            : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                      ),
                    );
                  }),
                ),

              if (authState.errorMessage != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  authState.errorMessage!,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(color: AppColors.semanticError),
                ),
              ],

              const Spacer(),

              // Numeric Keypad or Lockout indicator
              if (authState.isLockedOut)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      const Icon(Icons.lock_clock, size: 64, color: AppColors.semanticError),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Security lockout active for 30 minutes due to 5 consecutive failed attempts.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                _buildKeypad(isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad(bool isDark) {
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    return Column(
      children: [
        for (var row = 0; row < 3; row++)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var col = 1; col <= 3; col++)
                _buildKeyButton('${row * 3 + col}', textColor),
            ],
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            SizedBox(
              width: 80,
              height: 70,
              child: IconButton(
                icon: const Icon(Icons.fingerprint, color: AppColors.primaryGold, size: 32),
                onPressed: () {
                  ref.read(authStateProvider.notifier).unlockWithBiometrics();
                },
              ),
            ),
            _buildKeyButton('0', textColor),
            SizedBox(
              width: 80,
              height: 70,
              child: IconButton(
                icon: Icon(Icons.backspace_outlined, color: textColor),
                onPressed: _onBackspace,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKeyButton(String text, Color textColor) {
    return Container(
      margin: const EdgeInsets.all(AppSpacing.xs),
      width: 80,
      height: 70,
      child: TextButton(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.md)),
        ),
        onPressed: () => _onKeyTap(text),
        child: Text(
          text,
          style: AppTypography.headlineMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
    );
  }
}
