import 'package:money_manager/core/currency/money.dart';
import 'package:money_manager/core/data/daos/financial_dao.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';

/// Comprehensive financial summary across a profile.
class FinancialSummary {
  final Money totalAssets;
  final Money totalLiabilities;
  final Money netWorth;
  final Money totalIncome;
  final Money totalExpenses;
  final Money netCashFlow;

  const FinancialSummary({
    required this.totalAssets,
    required this.totalLiabilities,
    required this.netWorth,
    required this.totalIncome,
    required this.totalExpenses,
    required this.netCashFlow,
  });
}

/// Core Authoritative Financial Calculation Engine for Money Manager V2.
///
/// Enforces:
/// 1. Exact integer paise arithmetic (no floats).
/// 2. Double-entry conservation of value on transfers.
/// 3. Credit card liability separation (purchases increase liability; repayments reduce bank & liability without creating expenses).
/// 4. Split allocation exact sum matching.
/// 5. Atomic ledger balance updates.
class FinancialEngine {
  final FinancialDao dao;

  FinancialEngine({required this.dao});

  /// Records an income transaction and increases account balance.
  void recordIncome(TransactionEntity txn) {
    if (txn.type != TransactionType.income) {
      throw ArgumentError('Expected income transaction type');
    }

    final account = dao.getAccount(txn.sourceAccountId, profileId: txn.profileId);
    if (account == null) throw ArgumentError('Source account not found');

    dao.insertTransaction(txn);
    final newBalance = account.currentBalance + txn.amount;
    dao.updateAccountBalance(account.id, newBalance, profileId: txn.profileId);
  }

  /// Records an expense transaction.
  ///
  /// For normal accounts: reduces balance.
  /// For credit cards: increases outstanding liability.
  void recordExpense(TransactionEntity txn, {List<SplitAllocationEntity>? splitAllocations}) {
    if (txn.type != TransactionType.expense) {
      throw ArgumentError('Expected expense transaction type');
    }

    final account = dao.getAccount(txn.sourceAccountId, profileId: txn.profileId);
    if (account == null) throw ArgumentError('Source account not found');

    // Split allocation validation
    if (splitAllocations != null && splitAllocations.isNotEmpty) {
      final totalAllocated = splitAllocations.fold<Money>(
        Money.zero,
        (sum, a) => sum + a.amount,
      );
      if (totalAllocated != txn.amount) {
        throw ArgumentError(
          'Split allocation sum (${totalAllocated.format()}) must equal total transaction amount (${txn.amount.format()})',
        );
      }
      dao.insertSplitAllocations(txn.id, splitAllocations);
    }

    dao.insertTransaction(txn);

    if (account.type == AccountType.creditCard) {
      // Credit card purchase increases liability
      final newBalance = account.currentBalance + txn.amount;
      dao.updateAccountBalance(account.id, newBalance, profileId: txn.profileId);
    } else {
      // Normal expense reduces bank/cash balance
      final newBalance = account.currentBalance - txn.amount;
      dao.updateAccountBalance(account.id, newBalance, profileId: txn.profileId);
    }
  }

  /// Records an internal transfer between accounts.
  ///
  /// Conserves total net worth. Ordinary internal transfers do NOT count towards income or expenses.
  /// If destination is a credit card, this represents a credit card repayment:
  /// - Bank balance decreases by amount.
  /// - Credit card liability decreases by amount.
  void recordTransfer(TransactionEntity txn) {
    if (txn.type != TransactionType.transfer) {
      throw ArgumentError('Expected transfer transaction type');
    }
    if (txn.destinationAccountId == null) {
      throw ArgumentError('Destination account must be specified for transfers');
    }
    if (txn.sourceAccountId == txn.destinationAccountId) {
      throw ArgumentError('Source and destination accounts cannot be identical');
    }

    final source = dao.getAccount(txn.sourceAccountId, profileId: txn.profileId);
    final dest = dao.getAccount(txn.destinationAccountId!, profileId: txn.profileId);

    if (source == null || dest == null) {
      throw ArgumentError('Both source and destination accounts must exist within profile');
    }

    dao.insertTransaction(txn);

    // Update source
    final newSourceBalance = source.currentBalance - txn.amount;
    dao.updateAccountBalance(source.id, newSourceBalance, profileId: txn.profileId);

    // Update destination
    if (dest.type == AccountType.creditCard) {
      // Repaying credit card liability reduces outstanding liability
      final newDestBalance = dest.currentBalance - txn.amount;
      dao.updateAccountBalance(dest.id, newDestBalance, profileId: txn.profileId);
    } else {
      // Normal transfer increases destination balance
      final newDestBalance = dest.currentBalance + txn.amount;
      dao.updateAccountBalance(dest.id, newDestBalance, profileId: txn.profileId);
    }
  }

  /// Computes authoritative financial summary for a profile.
  FinancialSummary computeSummary(String profileId) {
    final accounts = dao.getAccountsForProfile(profileId);
    final transactions = dao.getTransactionsForProfile(profileId);

    var assets = Money.zero;
    var liabilities = Money.zero;

    for (final acc in accounts) {
      if (acc.type == AccountType.creditCard || acc.type == AccountType.loan) {
        liabilities += acc.currentBalance;
      } else {
        assets += acc.currentBalance;
      }
    }

    var totalIncome = Money.zero;
    var totalExpenses = Money.zero;

    for (final txn in transactions) {
      if (txn.isExcludedFromAnalytics) continue;

      if (txn.type == TransactionType.income) {
        totalIncome += txn.amount;
      } else if (txn.type == TransactionType.expense) {
        totalExpenses += txn.amount;
      }
      // Internal transfers are excluded from income and expenses!
    }

    final netWorth = assets - liabilities;
    final netCashFlow = totalIncome - totalExpenses;

    return FinancialSummary(
      totalAssets: assets,
      totalLiabilities: liabilities,
      netWorth: netWorth,
      totalIncome: totalIncome,
      totalExpenses: totalExpenses,
      netCashFlow: netCashFlow,
    );
  }
}
