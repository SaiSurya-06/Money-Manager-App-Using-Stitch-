import 'package:money_manager/core/currency/money.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';

/// In-memory DAO storing entities with full profile isolation and referential integrity.
class FinancialDao {
  final Map<String, ProfileEntity> _profiles = {};
  final Map<String, AccountEntity> _accounts = {};
  final Map<String, CategoryEntity> _categories = {};
  final Map<String, TransactionEntity> _transactions = {};
  final Map<String, List<SplitAllocationEntity>> _splitAllocations = {};

  // --- PROFILES ---
  void insertProfile(ProfileEntity profile) {
    _profiles[profile.id] = profile;
  }

  ProfileEntity? getProfile(String id) => _profiles[id];

  // --- ACCOUNTS ---
  void insertAccount(AccountEntity account) {
    if (!_profiles.containsKey(account.profileId)) {
      throw ArgumentError('Foreign key violation: Profile ${account.profileId} does not exist');
    }
    _accounts[account.id] = account;
  }

  AccountEntity? getAccount(String id, {required String profileId}) {
    final acc = _accounts[id];
    if (acc != null && acc.profileId == profileId) return acc;
    return null;
  }

  List<AccountEntity> getAccountsForProfile(String profileId, {bool includeArchived = false}) {
    return _accounts.values.where((a) => a.profileId == profileId && (includeArchived || !a.isArchived)).toList();
  }

  void updateAccountBalance(String id, Money newBalance, {required String profileId}) {
    final existing = getAccount(id, profileId: profileId);
    if (existing == null) {
      throw ArgumentError('Account $id not found for profile $profileId');
    }
    _accounts[id] = AccountEntity(
      id: existing.id,
      profileId: existing.profileId,
      name: existing.name,
      type: existing.type,
      openingBalance: existing.openingBalance,
      currentBalance: newBalance,
      creditLimit: existing.creditLimit,
      billingDay: existing.billingDay,
      paymentDueDay: existing.paymentDueDay,
      colorHex: existing.colorHex,
      iconKey: existing.iconKey,
      isArchived: existing.isArchived,
      displayOrder: existing.displayOrder,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
    );
  }

  // --- CATEGORIES ---
  void insertCategory(CategoryEntity category) {
    if (!_profiles.containsKey(category.profileId)) {
      throw ArgumentError('Foreign key violation: Profile ${category.profileId} does not exist');
    }
    _categories[category.id] = category;
  }

  CategoryEntity? getCategory(String id, {required String profileId}) {
    final cat = _categories[id];
    if (cat != null && cat.profileId == profileId) return cat;
    return null;
  }

  List<CategoryEntity> getCategoriesForProfile(String profileId, {TransactionType? type}) {
    return _categories.values.where((c) => c.profileId == profileId && (type == null || c.type == type)).toList();
  }

  // --- TRANSACTIONS ---
  void insertTransaction(TransactionEntity transaction) {
    if (!_profiles.containsKey(transaction.profileId)) {
      throw ArgumentError('Foreign key violation: Profile ${transaction.profileId} does not exist');
    }
    final source = getAccount(transaction.sourceAccountId, profileId: transaction.profileId);
    if (source == null) {
      throw ArgumentError('Source account not found in profile');
    }
    if (transaction.type == TransactionType.transfer) {
      if (transaction.destinationAccountId == null) {
        throw ArgumentError('Transfer requires destination account');
      }
      if (transaction.sourceAccountId == transaction.destinationAccountId) {
        throw ArgumentError('Cannot transfer to the same account');
      }
      final dest = getAccount(transaction.destinationAccountId!, profileId: transaction.profileId);
      if (dest == null) {
        throw ArgumentError('Destination account not found in profile');
      }
    }
    _transactions[transaction.id] = transaction;
  }

  TransactionEntity? getTransaction(String id, {required String profileId}) {
    final txn = _transactions[id];
    if (txn != null && txn.profileId == profileId) return txn;
    return null;
  }

  List<TransactionEntity> getTransactionsForProfile(String profileId) {
    return _transactions.values.where((t) => t.profileId == profileId).toList()
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
  }

  void deleteTransaction(String id, {required String profileId}) {
    final txn = getTransaction(id, profileId: profileId);
    if (txn != null) {
      _transactions.remove(id);
      _splitAllocations.remove(id);
    }
  }

  // --- SPLIT ALLOCATIONS ---
  void insertSplitAllocations(String transactionId, List<SplitAllocationEntity> allocations) {
    _splitAllocations[transactionId] = allocations;
  }

  List<SplitAllocationEntity> getSplitAllocations(String transactionId) {
    return _splitAllocations[transactionId] ?? [];
  }
}
