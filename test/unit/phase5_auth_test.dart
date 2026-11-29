import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/security/pin_security_service.dart';
import 'package:money_manager/features/authentication/application/auth_notifier.dart';

void main() {
  group('Phase 5 Authentication State Machine', () {
    late PinSecurityService pinService;
    late AuthNotifier notifier;

    setUp(() {
      pinService = PinSecurityService();
      notifier = AuthNotifier(pinService);
    });

    test('initial state is onboardingRequired for fresh installation', () {
      expect(notifier.state.step, AuthStep.onboardingRequired);
      expect(notifier.state.isAuthenticated, isFalse);
    });

    test('progresses through onboarding and profile creation to PIN setup', () {
      notifier.completeOnboarding();
      expect(notifier.state.step, AuthStep.profileSetupRequired);

      notifier.createProfile(name: 'Sai Surya', type: ProfileType.personal);
      expect(notifier.state.step, AuthStep.pinSetupRequired);
      expect(notifier.state.activeProfile?.name, 'Sai Surya');

      notifier.setupPin('1234');
      expect(notifier.state.step, AuthStep.authenticated);
      expect(notifier.state.isAuthenticated, isTrue);
    });

    test('PIN login verifies credentials and handles failed attempts and lockout', () {
      notifier.createProfile(name: 'Sai Surya');
      notifier.setupPin('1234');

      // Lock session
      notifier.lockSession();
      expect(notifier.state.step, AuthStep.sessionLocked);

      notifier.unlockSession();
      expect(notifier.state.step, AuthStep.unauthenticated);

      // Incorrect PIN attempts
      expect(notifier.unlockWithPin('9999'), isFalse);
      expect(notifier.state.step, AuthStep.unauthenticated);

      for (var i = 1; i <= 3; i++) {
        notifier.unlockWithPin('9999');
      }

      // 5th failed attempt triggers lockout
      expect(notifier.unlockWithPin('9999'), isFalse);
      expect(notifier.state.step, AuthStep.lockedOut);
      expect(notifier.state.isLockedOut, isTrue);
    });

    test('Biometric unlock unlocks application when not locked out', () {
      notifier.createProfile(name: 'Sai Surya');
      notifier.setupPin('1234');
      notifier.lockSession();
      notifier.unlockSession();

      notifier.unlockWithBiometrics();
      expect(notifier.state.step, AuthStep.authenticated);
      expect(notifier.state.isAuthenticated, isTrue);
    });
  });
}
