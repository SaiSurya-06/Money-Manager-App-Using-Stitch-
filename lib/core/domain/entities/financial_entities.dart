import 'package:money_manager/core/currency/money.dart';

/// Reconciled account types matching BUILD_SPECIFICATION.md and DATABASE_SCHEMA.md.
enum AccountType { bank, cash, creditCard, savings, investment }

enum TransactionType { income, expense, transfer }

enum ProfileType { personal, business }

enum RecurrenceFrequency { daily, weekly, biweekly, monthly, quarterly, yearly }

enum RecurrenceOccurrenceStatus { generated, skipped, pending }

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
///
/// Credit Card Accounting Convention (Authoritative):
/// - Positive [currentBalance] on a [AccountType.creditCard] represents **outstanding liability** owed.
/// - A negative [currentBalance] on a credit card represents an overpayment / positive credit balance.
/// - [availableCredit] = `creditLimit - currentBalance`.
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
  final double minimumDuePercentage;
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
    this.minimumDuePercentage = 5.0,
    required this.colorHex,
    required this.iconKey,
    this.isArchived = false,
    this.displayOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isCreditCard => type == AccountType.creditCard;

  /// Available credit for credit cards.
  Money? get availableCredit {
    if (!isCreditCard || creditLimit == null) return null;
    return creditLimit! - currentBalance;
  }

  /// Utilization ratio for credit cards (0.0 to 1.0+; 0.0 when overpaid).
  double? get creditUtilizationRatio {
    if (!isCreditCard || creditLimit == null || creditLimit!.isZero) return null;
    if (currentBalance.isNegative || currentBalance.isZero) return 0.0;
    return currentBalance.paise / creditLimit!.paise;
  }

  /// Minimum due amount in paise based on [minimumDuePercentage].
  Money? get minimumDueAmount {
    if (!isCreditCard) return null;
    if (currentBalance.isNegative || currentBalance.isZero) return Money.zero;
    final paise = (currentBalance.paise * (minimumDuePercentage / 100.0)).round();
    return Money.fromPaise(paise);
  }

  AccountEntity copyWith({
    String? name,
    AccountType? type,
    Money? openingBalance,
    Money? currentBalance,
    Money? creditLimit,
    int? billingDay,
    int? paymentDueDay,
    double? minimumDuePercentage,
    String? colorHex,
    String? iconKey,
    bool? isArchived,
    int? displayOrder,
    DateTime? updatedAt,
  }) {
    return AccountEntity(
      id: id,
      profileId: profileId,
      name: name ?? this.name,
      type: type ?? this.type,
      openingBalance: openingBalance ?? this.openingBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      creditLimit: creditLimit ?? this.creditLimit,
      billingDay: billingDay ?? this.billingDay,
      paymentDueDay: paymentDueDay ?? this.paymentDueDay,
      minimumDuePercentage: minimumDuePercentage ?? this.minimumDuePercentage,
      colorHex: colorHex ?? this.colorHex,
      iconKey: iconKey ?? this.iconKey,
      isArchived: isArchived ?? this.isArchived,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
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
  final bool isArchived;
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
    this.isArchived = false,
    this.displayOrder = 0,
    required this.createdAt,
  });

  CategoryEntity copyWith({
    String? name,
    String? iconKey,
    String? colorHex,
    bool? isArchived,
    int? displayOrder,
  }) {
    return CategoryEntity(
      id: id,
      profileId: profileId,
      name: name ?? this.name,
      type: type,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      isSystem: isSystem,
      isArchived: isArchived ?? this.isArchived,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt,
    );
  }
}

/// Immutable subcategory entity linked to a parent [CategoryEntity].
class SubcategoryEntity {
  final String id;
  final String categoryId;
  final String name;
  final bool isArchived;
  final int displayOrder;

  const SubcategoryEntity({
    required this.id,
    required this.categoryId,
    required this.name,
    this.isArchived = false,
    this.displayOrder = 0,
  });

  SubcategoryEntity copyWith({
    String? name,
    bool? isArchived,
    int? displayOrder,
  }) {
    return SubcategoryEntity(
      id: id,
      categoryId: categoryId,
      name: name ?? this.name,
      isArchived: isArchived ?? this.isArchived,
      displayOrder: displayOrder ?? this.displayOrder,
    );
  }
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
  final String? title;
  final String? note;
  final List<String> tags;
  final String? personTag;
  final String? attachmentPath;
  final bool isPrivate;
  final bool isRecurring;
  final String? recurrenceRuleId;
  final bool isSplit;
  final bool deductFromBudget;
  final bool isReconciled;
  final bool isExcludedFromAnalytics;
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
    this.title,
    this.note,
    this.tags = const [],
    this.personTag,
    this.attachmentPath,
    this.isPrivate = false,
    this.isRecurring = false,
    this.recurrenceRuleId,
    this.isSplit = false,
    this.deductFromBudget = true,
    this.isReconciled = true,
    this.isExcludedFromAnalytics = false,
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

/// Reusable transaction template entity.
class TransactionTemplateEntity {
  final String id;
  final String profileId;
  final String name;
  final String sourceAccountId;
  final String? destinationAccountId;
  final String? categoryId;
  final String? subcategoryId;
  final TransactionType type;
  final Money? defaultAmount;
  final String? defaultNote;
  final DateTime createdAt;

  const TransactionTemplateEntity({
    required this.id,
    required this.profileId,
    required this.name,
    required this.sourceAccountId,
    this.destinationAccountId,
    this.categoryId,
    this.subcategoryId,
    required this.type,
    this.defaultAmount,
    this.defaultNote,
    required this.createdAt,
  });
}

/// Recurring transaction rule entity.
class RecurringRuleEntity {
  final String id;
  final String profileId;
  final String sourceAccountId;
  final String? destinationAccountId;
  final String? categoryId;
  final String? subcategoryId;
  final TransactionType type;
  final Money amount;
  final RecurrenceFrequency frequency;
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime nextDueDate;
  final bool isActive;
  final bool autoRecord;
  final String? note;
  final DateTime createdAt;

  const RecurringRuleEntity({
    required this.id,
    required this.profileId,
    required this.sourceAccountId,
    this.destinationAccountId,
    this.categoryId,
    this.subcategoryId,
    required this.type,
    required this.amount,
    required this.frequency,
    required this.startDate,
    this.endDate,
    required this.nextDueDate,
    this.isActive = true,
    this.autoRecord = true,
    this.note,
    required this.createdAt,
  });
}

/// Ledger query & filter criteria.
class LedgerFilter {
  final String? searchQuery;
  final TransactionType? type;
  final String? accountId;
  final String? categoryId;
  final String? subcategoryId;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? tag;
  final String? personTag;
  final bool? deductFromBudgetOnly;
  final bool sortAscending;
  final int limit;
  final int offset;

  const LedgerFilter({
    this.searchQuery,
    this.type,
    this.accountId,
    this.categoryId,
    this.subcategoryId,
    this.startDate,
    this.endDate,
    this.tag,
    this.personTag,
    this.deductFromBudgetOnly,
    this.sortAscending = false,
    this.limit = 50,
    this.offset = 0,
  });

  bool get hasActiveFilters =>
      (searchQuery != null && searchQuery!.isNotEmpty) ||
      type != null ||
      accountId != null ||
      categoryId != null ||
      subcategoryId != null ||
      startDate != null ||
      endDate != null ||
      (tag != null && tag!.isNotEmpty) ||
      (personTag != null && personTag!.isNotEmpty) ||
      deductFromBudgetOnly == true;

  LedgerFilter copyWith({
    String? searchQuery,
    TransactionType? type,
    String? accountId,
    String? categoryId,
    String? subcategoryId,
    DateTime? startDate,
    DateTime? endDate,
    String? tag,
    String? personTag,
    bool? deductFromBudgetOnly,
    bool? sortAscending,
    int? limit,
    int? offset,
    bool clearType = false,
    bool clearAccount = false,
    bool clearCategory = false,
    bool clearDateRange = false,
  }) {
    return LedgerFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      type: clearType ? null : (type ?? this.type),
      accountId: clearAccount ? null : (accountId ?? this.accountId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      subcategoryId: clearCategory ? null : (subcategoryId ?? this.subcategoryId),
      startDate: clearDateRange ? null : (startDate ?? this.startDate),
      endDate: clearDateRange ? null : (endDate ?? this.endDate),
      tag: tag ?? this.tag,
      personTag: personTag ?? this.personTag,
      deductFromBudgetOnly: deductFromBudgetOnly ?? this.deductFromBudgetOnly,
      sortAscending: sortAscending ?? this.sortAscending,
      limit: limit ?? this.limit,
      offset: offset ?? this.offset,
    );
  }
}

/// Account comparison metrics over a period.
class AccountComparisonStats {
  final AccountEntity account;
  final Money periodIncome;
  final Money periodExpenses;
  final Money netChange;
  final int transactionCount;

  const AccountComparisonStats({
    required this.account,
    required this.periodIncome,
    required this.periodExpenses,
    required this.netChange,
    required this.transactionCount,
  });
}
