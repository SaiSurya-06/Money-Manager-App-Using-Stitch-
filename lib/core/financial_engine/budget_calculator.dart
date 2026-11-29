import 'package:money_manager/core/currency/money.dart';

/// Calculation engine for Monthly Budgets and Money Map daily allowances.
class BudgetCalculator {
  /// Calculates daily allowance for a monthly budget based on days in month and spent amount.
  ///
  /// Daily Allowance = max(0, (Total Budget - Total Spent) ~/ Remaining Days)
  static Money calculateDailyAllowance({
    required Money totalBudget,
    required Money totalSpent,
    required int daysRemainingInMonth,
  }) {
    if (daysRemainingInMonth <= 0) return Money.zero;
    final remainingBudget = totalBudget - totalSpent;
    if (remainingBudget.isNegative || remainingBudget.isZero) {
      return Money.zero;
    }
    return remainingBudget ~/ daysRemainingInMonth;
  }

  /// Calculates budget utilization percentage (0.0 to 100.0+).
  static double calculateUtilizationPercentage({
    required Money totalBudget,
    required Money totalSpent,
  }) {
    if (totalBudget.isZero || totalBudget.isNegative) return 0.0;
    return (totalSpent.paise / totalBudget.paise) * 100.0;
  }

  /// Calculates safe-to-spend surplus.
  static Money calculateSafeToSpend({
    required Money plannedIncome,
    required Money fixedExpenses,
    required Money savingsTarget,
  }) {
    final net = plannedIncome - fixedExpenses - savingsTarget;
    return net.isNegative ? Money.zero : net;
  }
}
