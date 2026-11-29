import '../config/app_environment.dart';

/// Defines the outcome of an AI financial proposal.
enum ProposalStatus {
  pendingUserReview,
  approvedByUser,
  rejectedByUser,
  expired,
}

/// Represents an advisory action suggested by the AI assistant.
///
/// Under the Money Manager AI Governance model, AI CANNOT directly mutate
/// the SQLite ledger. It can only emit a [FinancialProposal] which must be
/// explicitly reviewed and confirmed by the human user.
class FinancialProposal {
  const FinancialProposal({
    required this.proposalId,
    required this.description,
    required this.sourceModel,
    required this.timestamp,
    required this.proposedChanges,
    this.status = ProposalStatus.pendingUserReview,
  });

  final String proposalId;
  final String description;
  final String sourceModel;
  final DateTime timestamp;
  final Map<String, dynamic> proposedChanges;
  final ProposalStatus status;
}

/// Core AI Governance Policy Enforcement Engine.
class AiExecutionPolicy {
  const AiExecutionPolicy();

  /// Validates whether an AI operation is permitted under current governance rules.
  bool isAiExecutionPermitted({
    required bool userConsentGranted,
    required bool isCloudOperation,
  }) {
    // 1. In QA environment, cloud AI is strictly disabled for determinism
    if (AppEnvironment.current.isQa && isCloudOperation) {
      return false;
    }

    // 2. In any environment, cloud AI requires explicit, informed user consent
    if (isCloudOperation && !userConsentGranted) {
      return false;
    }

    return true;
  }

  /// Safety assertion: Never allow automatic commit of AI suggestions.
  void assertHumanInTheLoop(FinancialProposal proposal) {
    if (proposal.status != ProposalStatus.approvedByUser) {
      throw StateError(
        'AI Governance Violation: Attempted to commit unapproved AI proposal ${proposal.proposalId}. '
        'All AI-generated financial transactions require explicit human confirmation.',
      );
    }
  }
}
