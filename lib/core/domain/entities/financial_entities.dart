import 'package:money_manager/core/currency/money.dart';

enum AccountType { bank, creditCard, cash, eWallet, savings, loan }

enum TransactionType { income, expense, transfer }

enum ProfileType { personal, business }

enum RecurrenceFrequency { daily, weekly, biweekly, monthly, quarterly, yearly }

enum LoanType { lent, borrowed }

/// Immutable profile entity.
class ProfileEntity {
  final String id;
  final String name;
  final ProfileType type;
  final String currencyCode;
  final String currencySymbol;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProfileEntity({
    required this.id,
    required this.name,
    required this.type,
    this.currencyCode = 'INR',
    this.currencySymbol = '₹',
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });
}

/// Immutable account entity with integer paise Money balances.
class AccountEntity {
  final String id;
  final String profileId;
  final String name;
  final AccountType type;
  final Money openingBalance;
  final Money currentBalance;
  final Money? creditLimit;
  final int? billingDay;
  final int? paymentDueDay;
  final String colorHex;
  final String iconKey;
  final bool isArchived;
  final int displayOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AccountEntity({
    required this.id,
    required this.profileId,
    required this.name,
    required this.type,
    required this.openingBalance,
    required this.currentBalance,
    this.creditLimit,
    this.billingDay,
    this.paymentDueDay,
    required this.colorHex,
    required this.iconKey,
    this.isArchived = false,
    this.displayOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Available credit for credit cards.
  Money? get availableCredit {
    if (type != AccountType.creditCard || creditLimit == null) return null;
    return creditLimit! - currentBalance;
  }

  /// Utilization ratio for credit cards (0.0 to 1.0+).
  double? get creditUtilizationRatio {
    if (type != AccountType.creditCard || creditLimit == null || creditLimit!.isZero) return null;
    return currentBalance.paise / creditLimit!.paise;
  }
}

/// Immutable category entity.
class CategoryEntity {
  final String id;
  final String profileId;
  final String name;
  final TransactionType type; // income or expense
  final String iconKey;
  final String colorHex;
  final bool isSystem;
  final bool isActive;
  final int displayOrder;
  final DateTime createdAt;

  const CategoryEntity({
    required this.id,
    required this.profileId,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorHex,
    this.isSystem = false,
    this.isActive = true,
    this.displayOrder = 0,
    required this.createdAt,
  });
}

/// Immutable transaction entity.
class TransactionEntity {
  final String id;
  final String profileId;
  final String sourceAccountId;
  final String? destinationAccountId;
  final String? categoryId;
  final String? subcategoryId;
  final TransactionType type;
  final Money amount;
  final Money fee;
  final DateTime transactionDate;
  final String? note;
  final bool isRecurring;
  final String? recurrenceRuleId;
  final bool isSplit;
  final bool deductFromBudget;
  final bool isReconciled;
  final bool isExcludedFromAnalytics;
  final String? personTag;
  final String? attachmentPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  const TransactionEntity({
    required this.id,
    required this.profileId,
    required this.sourceAccountId,
    this.destinationAccountId,
    this.categoryId,
    this.subcategoryId,
    required this.type,
    required this.amount,
    this.fee = Money.zero,
    required this.transactionDate,
    this.note,
    this.isRecurring = false,
    this.recurrenceRuleId,
    this.isSplit = false,
    this.deductFromBudget = true,
    this.isReconciled = false,
    this.isExcludedFromAnalytics = false,
    this.personTag,
    this.attachmentPath,
    required this.createdAt,
    required this.updatedAt,
  });
}

/// Split allocation entity.
class SplitAllocationEntity {
  final String id;
  final String transactionId;
  final String categoryId;
  final String? subcategoryId;
  final Money amount;
  final String? note;
  final DateTime createdAt;

  const SplitAllocationEntity({
    required this.id,
    required this.transactionId,
    required this.categoryId,
    this.subcategoryId,
    required this.amount,
    this.note,
    required this.createdAt,
  });
}
