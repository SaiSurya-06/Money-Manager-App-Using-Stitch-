import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager/core/ai_governance/ai_execution_policy.dart';
import 'package:money_manager/core/ai_governance/ai_privacy_guard.dart';
import 'package:money_manager/core/config/app_environment.dart';

void main() {
  group('AI Governance: Privacy & PII Sanitization Guard', () {
    const privacyGuard = AiPrivacyGuard();

    test('redacts Indian PAN card numbers correctly', () {
      const input = 'My tax PAN is ABCDE1234F for filing';
      final result = privacyGuard.sanitizeForCloud(input);
      expect(result, 'My tax PAN is [REDACTED_PAN] for filing');
      expect(result.contains('ABCDE1234F'), isFalse);
    });

    test('redacts UPI IDs correctly', () {
      const input = 'Payment sent via surya.finance@okhdfcbank yesterday';
      final result = privacyGuard.sanitizeForCloud(input);
      expect(result, 'Payment sent via [REDACTED_UPI] yesterday');
      expect(result.contains('surya.finance@okhdfcbank'), isFalse);
    });

    test('redacts Indian mobile numbers', () {
      const input = 'Call 9876543210 for verification';
      final result = privacyGuard.sanitizeForCloud(input);
      expect(result, 'Call [REDACTED_PHONE] for verification');
      expect(result.contains('9876543210'), isFalse);
    });

    test('masks bank account numbers preserving only last 4 digits', () {
      const input = 'Credited to account 50100234567890';
      final result = privacyGuard.sanitizeForCloud(input);
      expect(result, 'Credited to account ••••••••7890');
      expect(result.contains('50100234567890'), isFalse);
    });
  });

  group('AI Governance: Execution Policy & Human-in-the-Loop', () {
    const policy = AiExecutionPolicy();

    test('denies cloud AI execution if user consent is not granted', () {
      AppEnvironment.current = AppEnvironment.prod();
      final permitted = policy.isAiExecutionPermitted(
        userConsentGranted: false,
        isCloudOperation: true,
      );
      expect(permitted, isFalse);
    });

    test(
        'denies cloud AI execution in QA environment to ensure deterministic tests',
        () {
      AppEnvironment.current = AppEnvironment.qa();
      final permitted = policy.isAiExecutionPermitted(
        userConsentGranted: true,
        isCloudOperation: true,
      );
      expect(permitted, isFalse);
    });

    test('throws StateError when attempting to commit unapproved AI proposal',
        () {
      final proposal = FinancialProposal(
        proposalId: 'prop_001',
        description: 'Auto categorize groceries',
        sourceModel: 'local_fin_engine',
        timestamp: DateTime.now(),
        proposedChanges: {'categoryId': 'cat_groceries'},
        status: ProposalStatus.pendingUserReview,
      );

      expect(
        () => policy.assertHumanInTheLoop(proposal),
        throwsA(isA<StateError>()),
      );
    });

    test('allows commit when AI proposal is explicitly approved by user', () {
      final proposal = FinancialProposal(
        proposalId: 'prop_002',
        description: 'Auto categorize groceries',
        sourceModel: 'local_fin_engine',
        timestamp: DateTime.now(),
        proposedChanges: {'categoryId': 'cat_groceries'},
        status: ProposalStatus.approvedByUser,
      );

      expect(() => policy.assertHumanInTheLoop(proposal), returnsNormally);
    });
  });
}
