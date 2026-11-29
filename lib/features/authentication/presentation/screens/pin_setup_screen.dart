import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/core/constants/app_colors.dart';
import 'package:money_manager/core/constants/app_radii.dart';
import 'package:money_manager/core/constants/app_spacing.dart';
import 'package:money_manager/core/constants/app_typography.dart';
import 'package:money_manager/features/authentication/application/auth_notifier.dart';

/// Screen for creating and confirming a 4-digit PIN with custom Stitch keypad.
class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key});

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  String _enteredPin = '';
  String? _firstPin;
  String? _error;

  bool get _isConfirming => _firstPin != null;

  void _onKeyTap(String digit) {
    if (_enteredPin.length < 4) {
      setState(() {
        _enteredPin += digit;
        _error = null;
      });

      if (_enteredPin.length == 4) {
        _handleCompletePin();
      }
    }
  }

  void _onBackspace() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
        _error = null;
      });
    }
  }

  void _handleCompletePin() {
    if (!_isConfirming) {
      // Transition to confirmation
      setState(() {
        _firstPin = _enteredPin;
        _enteredPin = '';
      });
    } else {
      // Verify match
      if (_enteredPin == _firstPin) {
        ref.read(authStateProvider.notifier).setupPin(_enteredPin);
      } else {
        setState(() {
          _error = 'PINs do not match. Please try again.';
          _enteredPin = '';
          _firstPin = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: Text(_isConfirming ? 'Confirm PIN' : 'Create PIN'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.lg),
              Text(
                _isConfirming ? 'Re-enter your 4-digit PIN' : 'Set a 4-digit security PIN',
                style: AppTypography.headlineSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _isConfirming
                    ? 'Confirm your PIN to secure your local financial data.'
                    : 'This PIN will be required whenever you open Money Manager.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // PIN Indicator dots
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

              if (_error != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  _error!,
                  style: AppTypography.bodySmall.copyWith(color: AppColors.semanticError),
                ),
              ],

              const Spacer(),

              // Custom Numeric Keypad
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
            const SizedBox(width: 80, height: 70),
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
