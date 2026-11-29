import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/security/pin_security_service.dart';

/// All possible states of the Money Manager V2 Authentication state machine.
enum AuthStep {
  initializing,
  onboardingRequired,
  profileSetupRequired,
  pinSetupRequired,
  unauthenticated, // Needs PIN or Biometric unlock
  authenticating,
  authenticated,
  sessionLocked, // Inactivity or manual lock
  lockedOut, // Max failed attempts exceeded
}

/// Immutable Authentication state holding the current authorized profile and session lifecycle.
class AuthState {
  final AuthStep step;
  final ProfileEntity? activeProfile;
  final String? errorMessage;
  final Duration? remainingLockout;

  const AuthState({
    required this.step,
    this.activeProfile,
    this.errorMessage,
    this.remainingLockout,
  });

  bool get isAuthenticated => step == AuthStep.authenticated;
  bool get isLockedOut => step == AuthStep.lockedOut;
  bool get needsSetup =>
      step == AuthStep.onboardingRequired ||
      step == AuthStep.profileSetupRequired ||
      step == AuthStep.pinSetupRequired;

  AuthState copyWith({
    AuthStep? step,
    ProfileEntity? activeProfile,
    String? errorMessage,
    Duration? remainingLockout,
  }) {
    return AuthState(
      step: step ?? this.step,
      activeProfile: activeProfile ?? this.activeProfile,
      errorMessage: errorMessage,
      remainingLockout: remainingLockout ?? this.remainingLockout,
    );
  }
}

/// Centralized Session & Authentication Controller.
class AuthNotifier extends StateNotifier<AuthState> {
  final PinSecurityService _pinService;

  AuthNotifier(this._pinService)
      : super(const AuthState(step: AuthStep.initializing)) {
    _bootstrap();
  }

  void _bootstrap() {
    // Check if initial user profile exists.
    // In our offline-first architecture, if no profile exists, start onboarding.
    if (state.activeProfile == null) {
      state = state.copyWith(step: AuthStep.onboardingRequired);
    } else if (!_pinService.isPinConfigured) {
      state = state.copyWith(step: AuthStep.pinSetupRequired);
    } else {
      state = state.copyWith(step: AuthStep.unauthenticated);
    }
  }

  /// Completes Onboarding step.
  void completeOnboarding() {
    state = state.copyWith(step: AuthStep.profileSetupRequired);
  }

  /// Sets up user profile.
  void createProfile({required String name, ProfileType type = ProfileType.personal}) {
    final profile = ProfileEntity(
      id: 'profile_primary',
      name: name,
      type: type,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    state = state.copyWith(
      activeProfile: profile,
      step: AuthStep.pinSetupRequired,
    );
  }

  /// Sets up initial PIN.
  void setupPin(String pin) {
    _pinService.setPin(pin);
    state = state.copyWith(step: AuthStep.authenticated);
  }

  /// Unlocks app with PIN.
  bool unlockWithPin(String pin) {
    final result = _pinService.verifyPin(pin);
    if (result == PinAuthStatus.success) {
      state = state.copyWith(step: AuthStep.authenticated, errorMessage: null);
      return true;
    } else if (result == PinAuthStatus.lockedOut) {
      state = state.copyWith(
        step: AuthStep.lockedOut,
        remainingLockout: _pinService.remainingLockoutTime,
        errorMessage: 'Too many failed attempts. Try again in 30 minutes.',
      );
      return false;
    } else {
      state = state.copyWith(
        errorMessage: 'Incorrect PIN (${5 - _pinService.failedAttempts} attempts remaining)',
      );
      return false;
    }
  }

  /// Simulates biometric unlock.
  void unlockWithBiometrics() {
    if (_pinService.isLockedOut) {
      state = state.copyWith(
        step: AuthStep.lockedOut,
        remainingLockout: _pinService.remainingLockoutTime,
      );
      return;
    }
    state = state.copyWith(step: AuthStep.authenticated, errorMessage: null);
  }

  /// Locks application session (e.g. backgrounding or manual lock).
  void lockSession() {
    if (state.isAuthenticated) {
      state = state.copyWith(step: AuthStep.sessionLocked);
    }
  }

  /// Resumes from session lock.
  void unlockSession() {
    state = state.copyWith(step: AuthStep.unauthenticated);
  }

  /// Updates profile details.
  void updateProfileName(String newName) {
    if (state.activeProfile != null) {
      final updated = ProfileEntity(
        id: state.activeProfile!.id,
        name: newName,
        type: state.activeProfile!.type,
        currencyCode: state.activeProfile!.currencyCode,
        currencySymbol: state.activeProfile!.currencySymbol,
        isActive: state.activeProfile!.isActive,
        createdAt: state.activeProfile!.createdAt,
        updatedAt: DateTime.now(),
      );
      state = state.copyWith(activeProfile: updated);
    }
  }
}

/// Global provider for PIN security service.
final pinSecurityServiceProvider = Provider<PinSecurityService>((ref) {
  return PinSecurityService();
});

/// Global provider for AuthNotifier state.
final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final pinService = ref.watch(pinSecurityServiceProvider);
  return AuthNotifier(pinService);
});
