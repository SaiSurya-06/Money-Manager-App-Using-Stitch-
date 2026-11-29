import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/features/authentication/application/auth_notifier.dart';
import 'package:money_manager/features/authentication/presentation/screens/pin_login_screen.dart';
import 'package:money_manager/features/authentication/presentation/screens/pin_setup_screen.dart';
import 'package:money_manager/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:money_manager/features/profile/presentation/screens/create_profile_screen.dart';

/// Authentication Gate that wraps the protected application.
///
/// Directs the user to Onboarding, Profile Creation, PIN Setup, or PIN Unlock
/// based on the authoritative [AuthState].
class AuthGate extends ConsumerWidget {
  final Widget authenticatedChild;

  const AuthGate({super.key, required this.authenticatedChild});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    switch (authState.step) {
      case AuthStep.initializing:
      case AuthStep.onboardingRequired:
        return const OnboardingScreen();
      case AuthStep.profileSetupRequired:
        return const CreateProfileScreen();
      case AuthStep.pinSetupRequired:
        return const PinSetupScreen();
      case AuthStep.unauthenticated:
      case AuthStep.sessionLocked:
      case AuthStep.lockedOut:
        return const PinLoginScreen();
      case AuthStep.authenticated:
      case AuthStep.authenticating:
        return authenticatedChild;
    }
  }
}
