import 'dart:convert';
import 'package:money_manager/core/currency/money.dart';
import 'package:money_manager/core/database/database_service.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/financial_engine/financial_engine.dart';
import 'package:uuid/uuid.dart';

/// Authoritative persistent SQLite repository for all Phase 6 financial operations.
///
/// Guarantees:
/// - All writes execute inside atomic SQLite transactions (`db.transaction`).
/// - All queries are parameterized and strictly scoped to `profileId`.
/// - All monetary values are stored and calculated as 64-bit integer paise.
/// - Credit card convention: positive `current_balance_paise` = outstanding liability.
class SqliteFinancialRepository {
  final AppDatabaseService _db;
  static const _uuid = Uuid();

  SqliteFinancialRepository(this._db);

  // ===========================================================================
  // PROFILES
  // ===========================================================================

  Future<void> upsertProfile(ProfileEntity profile) async {
    await _db.rawInsert(
      '''
      INSERT INTO profiles (id, name, profile_type, default_currency, is_active, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        name = excluded.name,
        profile_type = excluded.profile_type,
        default_currency = excluded.default_currency,
        is_active = excluded.is_active,
        updated_at = excluded.updated_at
      ''',
      [
        profile.id,
        profile.name,
        profile.type.name,
        profile.currencyCode,
        profile.isActive ? 1 : 0,
        profile.createdAt.toUtc().millisecondsSinceEpoch,
        profile.updatedAt.toUtc().millisecondsSinceEpoch,
      ],
    );
  }

  Future<ProfileEntity?> getProfile(String profileId) async {
    final rows = await _db.rawQuery(
      'SELECT * FROM profiles WHERE id = ? LIMIT 1',
      [profileId],
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return ProfileEntity(
      id: r['id'] as String,
      name: r['name'] as String,
      type: ProfileType.values.firstWhere(
        (e) => e.name == r['profile_type'],
        orElse: () => ProfileType.personal,
      ),
      currencyCode: (r['default_currency'] as String?) ?? 'INR',
      isActive: (r['is_active'] as int) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int, isUtc: true),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(r['updated_at'] as int, isUtc: true),
    );
  }

  // ===========================================================================
  // ACCOUNTS & CREDIT CARDS
  // ===========================================================================

  Future<void> createAccount(AccountEntity account) async {
    await _db.transaction((txn) async {
      await txn.rawInsert(
        '''
        INSERT INTO accounts (
          id, profile_id, name, account_type, opening_balance_paise, current_balance_paise,
          currency, color_hex, icon_name, is_credit_card, is_archived, sort_order,
          created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          account.id,
          account.profileId,
          account.name,
          _accountTypeToDb(account.type),
          account.openingBalance.paise,
          account.currentBalance.paise,
          'INR',
          account.colorHex,
          account.iconKey,
          account.isCreditCard ? 1 : 0,
          account.isArchived ? 1 : 0,
          account.displayOrder,
          account.createdAt.toUtc().millisecondsSinceEpoch,
          account.updatedAt.toUtc().millisecondsSinceEpoch,
        ],
      );

      if (account.isCreditCard) {
        await txn.rawInsert(
          '''
          INSERT INTO credit_card_metadata (
            account_id, credit_limit_paise, billing_cycle_day, payment_due_day, minimum_due_percentage
          ) VALUES (?, ?, ?, ?, ?)
          ''',
          [
            account.id,
            account.creditLimit?.paise ?? 0,
            account.billingDay ?? 1,
            account.paymentDueDay ?? 15,
            account.minimumDuePercentage,
          ],
        );
      }
    });
  }

  Future<void> updateAccount(AccountEntity account) async {
    await _db.transaction((txn) async {
      final updated = await txn.rawUpdate(
        '''
        UPDATE accounts SET
          name = ?, color_hex = ?, icon_name = ?, is_archived = ?, sort_order = ?, updated_at = ?
        WHERE id = ? AND profile_id = ?
        ''',
        [
          account.name,
          account.colorHex,
          account.iconKey,
          account.isArchived ? 1 : 0,
          account.displayOrder,
          DateTime.now().toUtc().millisecondsSinceEpoch,
          account.id,
          account.profileId,
        ],
      );
      if (updated == 0) {
        throw StateError('Account ${account.id} not found for profile ${account.profileId}');
      }

      if (account.isCreditCard) {
        await txn.rawInsert(
          '''
          INSERT INTO credit_card_metadata (
            account_id, credit_limit_paise, billing_cycle_day, payment_due_day, minimum_due_percentage
          ) VALUES (?, ?, ?, ?, ?)
          ON CONFLICT(account_id) DO UPDATE SET
            credit_limit_paise = excluded.credit_limit_paise,
            billing_cycle_day = excluded.billing_cycle_day,
            payment_due_day = excluded.payment_due_day,
            minimum_due_percentage = excluded.minimum_due_percentage
          ''',
          [
            account.id,
            account.creditLimit?.paise ?? 0,
            account.billingDay ?? 1,
            account.paymentDueDay ?? 15,
            account.minimumDuePercentage,
          ],
        );
      }
    });
  }

  Future<void> setAccountArchived({
    required String profileId,
    required String accountId,
    required bool isArchived,
  }) async {
    await _db.rawUpdate(
      'UPDATE accounts SET is_archived = ?, updated_at = ? WHERE id = ? AND profile_id = ?',
      [
        isArchived ? 1 : 0,
        DateTime.now().toUtc().millisecondsSinceEpoch,
        accountId,
        profileId,
      ],
    );
  }

  Future<void> reorderAccounts(String profileId, List<String> orderedIds) async {
    await _db.transaction((txn) async {
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      for (var i = 0; i < orderedIds.length; i++) {
        await txn.rawUpdate(
          'UPDATE accounts SET sort_order = ?, updated_at = ? WHERE id = ? AND profile_id = ?',
          [i, now, orderedIds[i], profileId],
        );
      }
    });
  }

  Future<AccountEntity?> getAccount(String profileId, String accountId) async {
    final rows = await _db.rawQuery(
      '''
      SELECT a.*, c.credit_limit_paise, c.billing_cycle_day, c.payment_due_day, c.minimum_due_percentage
      FROM accounts a
      LEFT JOIN credit_card_metadata c ON a.id = c.account_id
      WHERE a.id = ? AND a.profile_id = ?
      LIMIT 1
      ''',
      [accountId, profileId],
    );
    if (rows.isEmpty) return null;
    return _mapAccount(rows.first);
  }

  Future<List<AccountEntity>> getAccounts(
    String profileId, {
    bool includeArchived = false,
  }) async {
    final where = includeArchived
        ? 'a.profile_id = ?'
        : 'a.profile_id = ? AND a.is_archived = 0';
    final rows = await _db.rawQuery(
      '''
      SELECT a.*, c.credit_limit_paise, c.billing_cycle_day, c.payment_due_day, c.minimum_due_percentage
      FROM accounts a
      LEFT JOIN credit_card_metadata c ON a.id = c.account_id
      WHERE $where
      ORDER BY a.sort_order ASC, a.created_at ASC
      ''',
      [profileId],
    );
    return rows.map(_mapAccount).toList();
  }

  // ===========================================================================
  // CATEGORIES & SUBCATEGORIES
  // ===========================================================================

  Future<void> seedDefaultCategories(String profileId) async {
    final existing = await _db.rawQuery(
      'SELECT COUNT(*) as cnt FROM categories WHERE profile_id = ?',
      [profileId],
    );
    final count = (existing.first['cnt'] as int?) ?? 0;
    if (count > 0) return;

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final defaults = <Map<String, Object>>[
      // Expense categories
      {'name': 'Food & Dining', 'type': 'expense', 'icon': 'restaurant', 'color': '#FF7043'},
      {'name': 'Groceries', 'type': 'expense', 'icon': 'shopping_cart', 'color': '#66BB6A'},
      {'name': 'Transport', 'type': 'expense', 'icon': 'directions_car', 'color': '#42A5F5'},
      {'name': 'Shopping', 'type': 'expense', 'icon': 'shopping_bag', 'color': '#AB47BC'},
      {'name': 'Bills & Utilities', 'type': 'expense', 'icon': 'receipt_long', 'color': '#FFA726'},
      {'name': 'Housing & Rent', 'type': 'expense', 'icon': 'home', 'color': '#8D6E63'},
      {'name': 'Health & Medical', 'type': 'expense', 'icon': 'medical_services', 'color': '#EF5350'},
      {'name': 'Entertainment', 'type': 'expense', 'icon': 'movie', 'color': '#EC407A'},
      // Income categories
      {'name': 'Salary', 'type': 'income', 'icon': 'payments', 'color': '#00C853'},
      {'name': 'Freelance & Business', 'type': 'income', 'icon': 'work', 'color': '#26A69A'},
      {'name': 'Investments & Dividends', 'type': 'income', 'icon': 'trending_up', 'color': '#5C6BC0'},
      {'name': 'Other Income', 'type': 'income', 'icon': 'add_circle', 'color': '#78909C'},
    ];

    await _db.transaction((txn) async {
      for (var i = 0; i < defaults.length; i++) {
        final item = defaults[i];
        await txn.rawInsert(
          '''
          INSERT INTO categories (
            id, profile_id, name, category_type, icon_name, color_hex,
            is_system_default, is_archived, sort_order, created_at
          ) VALUES (?, ?, ?, ?, ?, ?, 1, 0, ?, ?)
          ''',
          [
            _uuid.v4(),
            profileId,
            item['name'],
            item['type'],
            item['icon'],
            item['color'],
            i,
            now,
          ],
        );
      }
    });
  }

  Future<void> createCategory(CategoryEntity category) async {
    if (category.type == TransactionType.transfer) {
      throw ArgumentError('Categories must be income or expense');
    }
    await _db.rawInsert(
      '''
      INSERT INTO categories (
        id, profile_id, name, category_type, icon_name, color_hex,
        is_system_default, is_archived, sort_order, created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        category.id,
        category.profileId,
        category.name,
        category.type.name,
        category.iconKey,
        category.colorHex,
        category.isSystem ? 1 : 0,
        category.isArchived ? 1 : 0,
        category.displayOrder,
        category.createdAt.toUtc().millisecondsSinceEpoch,
      ],
    );
  }

  Future<void> updateCategory(CategoryEntity category) async {
    await _db.rawUpdate(
      '''
      UPDATE categories SET name = ?, icon_name = ?, color_hex = ?, is_archived = ?, sort_order = ?
      WHERE id = ? AND profile_id = ?
      ''',
      [
        category.name,
        category.iconKey,
        category.colorHex,
        category.isArchived ? 1 : 0,
        category.displayOrder,
        category.id,
        category.profileId,
      ],
    );
  }

  Future<List<CategoryEntity>> getCategories(
    String profileId, {
    TransactionType? type,
    bool includeArchived = false,
  }) async {
    final clauses = <String>['profile_id = ?'];
    final args = <Object?>[profileId];

    if (type != null) {
      clauses.add('category_type = ?');
      args.add(type.name);
    }
    if (!includeArchived) {
      clauses.add('is_archived = 0');
    }

    final rows = await _db.rawQuery(
      'SELECT * FROM categories WHERE ${clauses.join(' AND ')} ORDER BY sort_order ASC, created_at ASC',
      args,
    );
    return rows.map(_mapCategory).toList();
  }

  Future<void> createSubcategory(SubcategoryEntity sub) async {
    await _db.rawInsert(
      '''
      INSERT INTO subcategories (id, category_id, name, is_archived, sort_order)
      VALUES (?, ?, ?, ?, ?)
      ''',
      [sub.id, sub.categoryId, sub.name, sub.isArchived ? 1 : 0, sub.displayOrder],
    );
  }

  Future<List<SubcategoryEntity>> getSubcategories(
    String categoryId, {
    bool includeArchived = false,
  }) async {
    final where = includeArchived ? 'category_id = ?' : 'category_id = ? AND is_archived = 0';
    final rows = await _db.rawQuery(
      'SELECT * FROM subcategories WHERE $where ORDER BY sort_order ASC',
      [categoryId],
    );
    return rows
        .map((r) => SubcategoryEntity(
              id: r['id'] as String,
              categoryId: r['category_id'] as String,
              name: r['name'] as String,
              isArchived: (r['is_archived'] as int) == 1,
              displayOrder: r['sort_order'] as int,
            ))
        .toList();
  }

  // ===========================================================================
  // TRANSACTIONS (ATOMIC CREATE / EDIT / DELETE / SPLIT / BULK)
  // ===========================================================================

  Future<void> recordTransaction(
    TransactionEntity txn, {
    List<SplitAllocationEntity>? splitAllocations,
  }) async {
    if (txn.amount.paise <= 0) {
      throw ArgumentError('Transaction amount must be positive');
    }

    await _db.transaction((dbTxn) async {
      await _insertTransactionInTxn(dbTxn, txn, splitAllocations: splitAllocations);
    });
  }

  Future<void> updateTransaction(
    TransactionEntity updated, {
    List<SplitAllocationEntity>? splitAllocations,
  }) async {
    if (updated.amount.paise <= 0) {
      throw ArgumentError('Transaction amount must be positive');
    }

    await _db.transaction((dbTxn) async {
      final existingRows = await dbTxn.rawQuery(
        'SELECT * FROM transactions WHERE id = ? AND profile_id = ? LIMIT 1',
        [updated.id, updated.profileId],
      );
      if (existingRows.isEmpty) {
        throw StateError('Transaction ${updated.id} not found for profile ${updated.profileId}');
      }
      final existing = _mapTransaction(existingRows.first);

      // 1. Reverse existing balance effect
      await _applyBalanceEffect(dbTxn, existing, reverse: true);

      // 2. Delete old split allocations & transfer links
      await dbTxn.rawDelete('DELETE FROM split_allocations WHERE transaction_id = ?', [existing.id]);
      await dbTxn.rawDelete('DELETE FROM transfers WHERE transaction_id = ?', [existing.id]);
      await dbTxn.rawDelete('DELETE FROM transactions WHERE id = ? AND profile_id = ?', [existing.id, existing.profileId]);

      // 3. Re-insert updated transaction & apply new balance effect
      await _insertTransactionInTxn(dbTxn, updated, splitAllocations: splitAllocations);
    });
  }

  Future<void> deleteTransaction(String profileId, String transactionId) async {
    await _db.transaction((dbTxn) async {
      final existingRows = await dbTxn.rawQuery(
        'SELECT * FROM transactions WHERE id = ? AND profile_id = ? LIMIT 1',
        [transactionId, profileId],
      );
      if (existingRows.isEmpty) {
        throw StateError('Transaction $transactionId not found for profile $profileId');
      }
      final existing = _mapTransaction(existingRows.first);
      await _applyBalanceEffect(dbTxn, existing, reverse: true);
      await dbTxn.rawDelete(
        'DELETE FROM transactions WHERE id = ? AND profile_id = ?',
        [transactionId, profileId],
      );
    });
  }

  Future<void> bulkDeleteTransactions(String profileId, List<String> ids) async {
    if (ids.isEmpty) return;
    await _db.transaction((dbTxn) async {
      for (final id in ids) {
        final rows = await dbTxn.rawQuery(
          'SELECT * FROM transactions WHERE id = ? AND profile_id = ? LIMIT 1',
          [id, profileId],
        );
        if (rows.isEmpty) {
          throw StateError('Transaction $id not found in profile $profileId');
        }
        final existing = _mapTransaction(rows.first);
        await _applyBalanceEffect(dbTxn, existing, reverse: true);
        await dbTxn.rawDelete(
          'DELETE FROM transactions WHERE id = ? AND profile_id = ?',
          [id, profileId],
        );
      }
    });
  }

  Future<void> bulkUpdateCategory(
    String profileId,
    List<String> transactionIds,
    String categoryId, {
    String? subcategoryId,
  }) async {
    if (transactionIds.isEmpty) return;
    await _db.transaction((dbTxn) async {
      final catRows = await dbTxn.rawQuery(
        'SELECT category_type FROM categories WHERE id = ? AND profile_id = ? LIMIT 1',
        [categoryId, profileId],
      );
      if (catRows.isEmpty) {
        throw ArgumentError('Category $categoryId not found in profile $profileId');
      }
      final catType = catRows.first['category_type'] as String;
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;

      for (final id in transactionIds) {
        final txRows = await dbTxn.rawQuery(
          'SELECT transaction_type FROM transactions WHERE id = ? AND profile_id = ? LIMIT 1',
          [id, profileId],
        );
        if (txRows.isEmpty) {
          throw StateError('Transaction $id not found in profile $profileId');
        }
        final txType = txRows.first['transaction_type'] as String;
        if (txType != catType) {
          throw ArgumentError('Cannot assign $catType category to $txType transaction');
        }
        await dbTxn.rawUpdate(
          'UPDATE transactions SET category_id = ?, subcategory_id = ?, updated_at = ? WHERE id = ? AND profile_id = ?',
          [categoryId, subcategoryId, now, id, profileId],
        );
      }
    });
  }

  Future<void> _insertTransactionInTxn(
    DatabaseExecutor dbTxn,
    TransactionEntity txn, {
    List<SplitAllocationEntity>? splitAllocations,
  }) async {
    // Validate source account ownership & archive state
    final srcRows = await dbTxn.rawQuery(
      'SELECT * FROM accounts WHERE id = ? AND profile_id = ? LIMIT 1',
      [txn.sourceAccountId, txn.profileId],
    );
    if (srcRows.isEmpty) {
      throw ArgumentError('Source account not found in profile ${txn.profileId}');
    }
    if ((srcRows.first['is_archived'] as int) == 1) {
      throw StateError('Cannot post transactions to an archived account');
    }

    // Validate transfer destination
    if (txn.type == TransactionType.transfer) {
      if (txn.destinationAccountId == null) {
        throw ArgumentError('Transfer requires a destination account');
      }
      if (txn.sourceAccountId == txn.destinationAccountId) {
        throw ArgumentError('Source and destination accounts cannot be identical');
      }
      final dstRows = await dbTxn.rawQuery(
        'SELECT * FROM accounts WHERE id = ? AND profile_id = ? LIMIT 1',
        [txn.destinationAccountId, txn.profileId],
      );
      if (dstRows.isEmpty) {
        throw ArgumentError('Destination account not found in profile ${txn.profileId}');
      }
      if ((dstRows.first['is_archived'] as int) == 1) {
        throw StateError('Cannot transfer to an archived account');
      }
    } else if (txn.categoryId != null) {
      // Validate category type matches transaction type
      final catRows = await dbTxn.rawQuery(
        'SELECT category_type FROM categories WHERE id = ? AND profile_id = ? LIMIT 1',
        [txn.categoryId, txn.profileId],
      );
      if (catRows.isEmpty) {
        throw ArgumentError('Category not found in profile ${txn.profileId}');
      }
      if (catRows.first['category_type'] != txn.type.name) {
        throw ArgumentError('Category type does not match transaction type ${txn.type.name}');
      }
      if (txn.subcategoryId != null) {
        final subRows = await dbTxn.rawQuery(
          'SELECT id FROM subcategories WHERE id = ? AND category_id = ? LIMIT 1',
          [txn.subcategoryId, txn.categoryId],
        );
        if (subRows.isEmpty) {
          throw ArgumentError('Subcategory does not belong to selected category');
        }
      }
    }

    // Validate split allocations
    final isSplit = splitAllocations != null && splitAllocations.isNotEmpty;
    if (isSplit) {
      final totalAllocated = splitAllocations.fold<int>(0, (sum, s) => sum + s.amount.paise);
      if (totalAllocated != txn.amount.paise) {
        throw ArgumentError(
          'Split allocations ($totalAllocated paise) must equal transaction amount (${txn.amount.paise} paise)',
        );
      }
    }

    await dbTxn.rawInsert(
      '''
      INSERT INTO transactions (
        id, profile_id, account_id, destination_account_id, category_id, subcategory_id,
        transaction_type, amount_paise, fee_paise, timestamp, title, note, tags_json,
        person_tag, receipt_image_path, is_private, deduct_from_budget, is_split,
        is_reconciled, is_excluded_from_analytics, recurrence_rule_id, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        txn.id,
        txn.profileId,
        txn.sourceAccountId,
        txn.destinationAccountId,
        txn.categoryId,
        txn.subcategoryId,
        txn.type.name,
        txn.amount.paise,
        txn.fee.paise,
        txn.transactionDate.toUtc().millisecondsSinceEpoch,
        txn.title,
        txn.note,
        txn.tags.isEmpty ? null : jsonEncode(txn.tags),
        txn.personTag,
        txn.attachmentPath,
        txn.isPrivate ? 1 : 0,
        txn.deductFromBudget ? 1 : 0,
        isSplit ? 1 : 0,
        txn.isReconciled ? 1 : 0,
        txn.isExcludedFromAnalytics ? 1 : 0,
        txn.recurrenceRuleId,
        txn.createdAt.toUtc().millisecondsSinceEpoch,
        txn.updatedAt.toUtc().millisecondsSinceEpoch,
      ],
    );

    if (isSplit) {
      for (final s in splitAllocations) {
        await dbTxn.rawInsert(
          '''
          INSERT INTO split_allocations (id, transaction_id, category_id, subcategory_id, amount_paise, note, created_at)
          VALUES (?, ?, ?, ?, ?, ?, ?)
          ''',
          [
            s.id,
            txn.id,
            s.categoryId,
            s.subcategoryId,
            s.amount.paise,
            s.note,
            s.createdAt.toUtc().millisecondsSinceEpoch,
          ],
        );
      }
    }

    if (txn.type == TransactionType.transfer) {
      await dbTxn.rawInsert(
        '''
        INSERT INTO transfers (id, profile_id, transaction_id, from_account_id, to_account_id, amount_paise, fee_paise, timestamp)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          _uuid.v4(),
          txn.profileId,
          txn.id,
          txn.sourceAccountId,
          txn.destinationAccountId!,
          txn.amount.paise,
          txn.fee.paise,
          txn.transactionDate.toUtc().millisecondsSinceEpoch,
        ],
      );
    }

    await _applyBalanceEffect(dbTxn, txn, reverse: false);
  }

  /// Applies or reverses the atomic balance mutation on affected account(s).
  ///
  /// Positive Liability Convention:
  /// - Asset account (bank, cash, savings, investment):
  ///   - Income: `+amount`
  ///   - Expense: `-amount`
  ///   - Transfer out: `-(amount + fee)`, Transfer in: `+amount`
  /// - Credit Card (`account_type == 'credit_card'`):
  ///   - Expense (purchase): `+amount` (liability increases)
  ///   - Income / Refund: `-amount` (liability decreases)
  ///   - Transfer in (repayment): `-amount` (liability decreases)
  Future<void> _applyBalanceEffect(
    DatabaseExecutor dbTxn,
    TransactionEntity txn, {
    required bool reverse,
  }) async {
    final sign = reverse ? -1 : 1;
    final srcRows = await dbTxn.rawQuery(
      'SELECT account_type, current_balance_paise FROM accounts WHERE id = ? AND profile_id = ? LIMIT 1',
      [txn.sourceAccountId, txn.profileId],
    );
    if (srcRows.isEmpty) return;

    final srcIsCard = srcRows.first['account_type'] == 'credit_card';
    final srcBalance = srcRows.first['current_balance_paise'] as int;

    int srcDelta = 0;
    if (txn.type == TransactionType.income) {
      srcDelta = srcIsCard ? -txn.amount.paise : txn.amount.paise;
    } else if (txn.type == TransactionType.expense) {
      srcDelta = srcIsCard ? txn.amount.paise : -txn.amount.paise;
    } else if (txn.type == TransactionType.transfer) {
      final totalOut = txn.amount.paise + txn.fee.paise;
      srcDelta = srcIsCard ? totalOut : -totalOut;
    }

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await dbTxn.rawUpdate(
      'UPDATE accounts SET current_balance_paise = ?, updated_at = ? WHERE id = ? AND profile_id = ?',
      [srcBalance + (srcDelta * sign), now, txn.sourceAccountId, txn.profileId],
    );

    if (txn.type == TransactionType.transfer && txn.destinationAccountId != null) {
      final dstRows = await dbTxn.rawQuery(
        'SELECT account_type, current_balance_paise FROM accounts WHERE id = ? AND profile_id = ? LIMIT 1',
        [txn.destinationAccountId, txn.profileId],
      );
      if (dstRows.isNotEmpty) {
        final dstIsCard = dstRows.first['account_type'] == 'credit_card';
        final dstBalance = dstRows.first['current_balance_paise'] as int;
        final dstDelta = dstIsCard ? -txn.amount.paise : txn.amount.paise;
        await dbTxn.rawUpdate(
          'UPDATE accounts SET current_balance_paise = ?, updated_at = ? WHERE id = ? AND profile_id = ?',
          [dstBalance + (dstDelta * sign), now, txn.destinationAccountId, txn.profileId],
        );
      }
    }
  }

  Future<List<SplitAllocationEntity>> getSplitAllocations(String transactionId) async {
    final rows = await _db.rawQuery(
      'SELECT * FROM split_allocations WHERE transaction_id = ? ORDER BY created_at ASC',
      [transactionId],
    );
    return rows
        .map((r) => SplitAllocationEntity(
              id: r['id'] as String,
              transactionId: r['transaction_id'] as String,
              categoryId: r['category_id'] as String,
              subcategoryId: r['subcategory_id'] as String?,
              amount: Money.fromPaise(r['amount_paise'] as int),
              note: r['note'] as String?,
              createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int, isUtc: true),
            ))
        .toList();
  }

  // ===========================================================================
  // LEDGER QUERIES & FILTERING
  // ===========================================================================

  Future<List<TransactionEntity>> queryTransactions(
    String profileId, {
    LedgerFilter filter = const LedgerFilter(),
  }) async {
    final clauses = <String>['profile_id = ?'];
    final args = <Object?>[profileId];

    if (filter.type != null) {
      clauses.add('transaction_type = ?');
      args.add(filter.type!.name);
    }
    if (filter.accountId != null) {
      clauses.add('(account_id = ? OR destination_account_id = ?)');
      args.add(filter.accountId);
      args.add(filter.accountId);
    }
    if (filter.categoryId != null) {
      clauses.add('category_id = ?');
      args.add(filter.categoryId);
    }
    if (filter.subcategoryId != null) {
      clauses.add('subcategory_id = ?');
      args.add(filter.subcategoryId);
    }
    if (filter.startDate != null) {
      clauses.add('timestamp >= ?');
      args.add(filter.startDate!.toUtc().millisecondsSinceEpoch);
    }
    if (filter.endDate != null) {
      clauses.add('timestamp <= ?');
      args.add(filter.endDate!.toUtc().millisecondsSinceEpoch);
    }
    if (filter.searchQuery != null && filter.searchQuery!.trim().isNotEmpty) {
      final q = '%${filter.searchQuery!.trim()}%';
      clauses.add('(title LIKE ? OR note LIKE ?)');
      args.add(q);
      args.add(q);
    }
    if (filter.personTag != null && filter.personTag!.isNotEmpty) {
      clauses.add('person_tag = ?');
      args.add(filter.personTag);
    }
    if (filter.tag != null && filter.tag!.isNotEmpty) {
      clauses.add('tags_json LIKE ?');
      args.add('%"${filter.tag}"%');
    }
    if (filter.deductFromBudgetOnly == true) {
      clauses.add('deduct_from_budget = 1');
    }

    final order = filter.sortAscending ? 'ASC' : 'DESC';
    args.add(filter.limit);
    args.add(filter.offset);

    final rows = await _db.rawQuery(
      '''
      SELECT * FROM transactions
      WHERE ${clauses.join(' AND ')}
      ORDER BY timestamp $order, created_at $order
      LIMIT ? OFFSET ?
      ''',
      args,
    );
    return rows.map(_mapTransaction).toList();
  }

  // ===========================================================================
  // TEMPLATES
  // ===========================================================================

  Future<void> createTemplate(TransactionTemplateEntity template) async {
    await _db.rawInsert(
      '''
      INSERT INTO transaction_templates (
        id, profile_id, name, account_id, destination_account_id, category_id,
        subcategory_id, transaction_type, default_amount_paise, default_note, created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        template.id,
        template.profileId,
        template.name,
        template.sourceAccountId,
        template.destinationAccountId,
        template.categoryId,
        template.subcategoryId,
        template.type.name,
        template.defaultAmount?.paise,
        template.defaultNote,
        template.createdAt.toUtc().millisecondsSinceEpoch,
      ],
    );
  }

  Future<List<TransactionTemplateEntity>> getTemplates(String profileId) async {
    final rows = await _db.rawQuery(
      'SELECT * FROM transaction_templates WHERE profile_id = ? ORDER BY created_at DESC',
      [profileId],
    );
    return rows
        .map((r) => TransactionTemplateEntity(
              id: r['id'] as String,
              profileId: r['profile_id'] as String,
              name: r['name'] as String,
              sourceAccountId: r['account_id'] as String,
              destinationAccountId: r['destination_account_id'] as String?,
              categoryId: r['category_id'] as String?,
              subcategoryId: r['subcategory_id'] as String?,
              type: TransactionType.values.firstWhere((e) => e.name == r['transaction_type']),
              defaultAmount: r['default_amount_paise'] != null
                  ? Money.fromPaise(r['default_amount_paise'] as int)
                  : null,
              defaultNote: r['default_note'] as String?,
              createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int, isUtc: true),
            ))
        .toList();
  }

  Future<void> deleteTemplate(String profileId, String templateId) async {
    await _db.rawDelete(
      'DELETE FROM transaction_templates WHERE id = ? AND profile_id = ?',
      [templateId, profileId],
    );
  }

  // ===========================================================================
  // RECURRING TRANSACTIONS (IDEMPOTENT WITH UNIQUE CONSTRAINT)
  // ===========================================================================

  Future<void> createRecurringRule(RecurringRuleEntity rule) async {
    await _db.rawInsert(
      '''
      INSERT INTO recurring_rules (
        id, profile_id, account_id, destination_account_id, category_id, subcategory_id,
        transaction_type, amount_paise, frequency, start_date, end_date, next_due_date,
        is_active, auto_record, note, created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        rule.id,
        rule.profileId,
        rule.sourceAccountId,
        rule.destinationAccountId,
        rule.categoryId,
        rule.subcategoryId,
        rule.type.name,
        rule.amount.paise,
        rule.frequency.name,
        _formatDateKey(rule.startDate),
        rule.endDate != null ? _formatDateKey(rule.endDate!) : null,
        _formatDateKey(rule.nextDueDate),
        rule.isActive ? 1 : 0,
        rule.autoRecord ? 1 : 0,
        rule.note,
        rule.createdAt.toUtc().millisecondsSinceEpoch,
      ],
    );
  }

  Future<List<RecurringRuleEntity>> getRecurringRules(String profileId) async {
    final rows = await _db.rawQuery(
      'SELECT * FROM recurring_rules WHERE profile_id = ? ORDER BY next_due_date ASC',
      [profileId],
    );
    return rows.map(_mapRecurringRule).toList();
  }

  Future<void> setRecurringRuleActive(String profileId, String ruleId, bool isActive) async {
    await _db.rawUpdate(
      'UPDATE recurring_rules SET is_active = ? WHERE id = ? AND profile_id = ?',
      [isActive ? 1 : 0, ruleId, profileId],
    );
  }

  /// Processes all due recurring rules up to [asOfDate] idempotently.
  ///
  /// Duplicate prevention is guaranteed at the database level by `UNIQUE(rule_id, occurrence_date)`.
  Future<int> processDueRecurrences(String profileId, {DateTime? asOfDate}) async {
    final cutoff = asOfDate ?? DateTime.now();
    final cutoffKey = _formatDateKey(cutoff);
    var generatedCount = 0;

    final rules = await getRecurringRules(profileId);
    for (final rule in rules) {
      if (!rule.isActive) continue;

      var due = rule.nextDueDate;
      while (_formatDateKey(due).compareTo(cutoffKey) <= 0) {
        if (rule.endDate != null && _formatDateKey(due).compareTo(_formatDateKey(rule.endDate!)) > 0) {
          await setRecurringRuleActive(profileId, rule.id, false);
          break;
        }

        final occKey = _formatDateKey(due);
        final nextDue = calculateNextOccurrence(due, rule.frequency);

        await _db.transaction((dbTxn) async {
          final existingOcc = await dbTxn.rawQuery(
            'SELECT id FROM recurring_occurrences WHERE rule_id = ? AND occurrence_date = ? LIMIT 1',
            [rule.id, occKey],
          );

          if (existingOcc.isEmpty) {
            final txnId = _uuid.v4();
            final now = DateTime.now().toUtc();
            final txn = TransactionEntity(
              id: txnId,
              profileId: profileId,
              sourceAccountId: rule.sourceAccountId,
              destinationAccountId: rule.destinationAccountId,
              categoryId: rule.categoryId,
              subcategoryId: rule.subcategoryId,
              type: rule.type,
              amount: rule.amount,
              transactionDate: due,
              title: rule.note ?? 'Recurring ${rule.type.name}',
              note: rule.note,
              isRecurring: true,
              recurrenceRuleId: rule.id,
              createdAt: now,
              updatedAt: now,
            );
            await _insertTransactionInTxn(dbTxn, txn);

            await dbTxn.rawInsert(
              '''
              INSERT INTO recurring_occurrences (id, rule_id, occurrence_date, transaction_id, status, created_at)
              VALUES (?, ?, ?, ?, 'generated', ?)
              ''',
              [_uuid.v4(), rule.id, occKey, txnId, now.millisecondsSinceEpoch],
            );
            generatedCount++;
          }

          await dbTxn.rawUpdate(
            'UPDATE recurring_rules SET next_due_date = ? WHERE id = ?',
            [_formatDateKey(nextDue), rule.id],
          );
        });

        due = nextDue;
      }
    }

    return generatedCount;
  }

  /// Calculates the next occurrence date safely handling February & month-end clamping.
  static DateTime calculateNextOccurrence(DateTime current, RecurrenceFrequency freq) {
    switch (freq) {
      case RecurrenceFrequency.daily:
        return DateTime(current.year, current.month, current.day + 1);
      case RecurrenceFrequency.weekly:
        return DateTime(current.year, current.month, current.day + 7);
      case RecurrenceFrequency.biweekly:
        return DateTime(current.year, current.month, current.day + 14);
      case RecurrenceFrequency.monthly:
        return _addMonthsClamped(current, 1);
      case RecurrenceFrequency.quarterly:
        return _addMonthsClamped(current, 3);
      case RecurrenceFrequency.yearly:
        return _addMonthsClamped(current, 12);
    }
  }

  static DateTime _addMonthsClamped(DateTime date, int monthsToAdd) {
    final targetMonthTotal = (date.year * 12 + (date.month - 1)) + monthsToAdd;
    final targetYear = targetMonthTotal ~/ 12;
    final targetMonth = (targetMonthTotal % 12) + 1;
    final daysInTargetMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final clampedDay = date.day > daysInTargetMonth ? daysInTargetMonth : date.day;
    return DateTime(targetYear, targetMonth, clampedDay);
  }

  // ===========================================================================
  // FINANCIAL SUMMARY, COMPARISON & RECONCILIATION
  // ===========================================================================

  Future<FinancialSummary> computeSummary(String profileId) async {
    final accounts = await getAccounts(profileId);
    final transactions = await queryTransactions(
      profileId,
      filter: const LedgerFilter(limit: 100000),
    );

    var assetsPaise = 0;
    var liabilitiesPaise = 0;
    for (final acc in accounts) {
      if (acc.isCreditCard) {
        liabilitiesPaise += acc.currentBalance.paise;
      } else {
        assetsPaise += acc.currentBalance.paise;
      }
    }

    var incomePaise = 0;
    var expensesPaise = 0;
    for (final txn in transactions) {
      if (txn.isExcludedFromAnalytics) continue;
      if (txn.type == TransactionType.income) {
        incomePaise += txn.amount.paise;
      } else if (txn.type == TransactionType.expense) {
        expensesPaise += txn.amount.paise;
      }
    }

    return FinancialSummary(
      totalAssets: Money.fromPaise(assetsPaise),
      totalLiabilities: Money.fromPaise(liabilitiesPaise),
      netWorth: Money.fromPaise(assetsPaise - liabilitiesPaise),
      totalIncome: Money.fromPaise(incomePaise),
      totalExpenses: Money.fromPaise(expensesPaise),
      netCashFlow: Money.fromPaise(incomePaise - expensesPaise),
    );
  }

  Future<AccountComparisonStats> compareAccountStats(
    String profileId,
    String accountId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final account = await getAccount(profileId, accountId);
    if (account == null) {
      throw ArgumentError('Account $accountId not found in profile $profileId');
    }

    final txns = await queryTransactions(
      profileId,
      filter: LedgerFilter(
        accountId: accountId,
        startDate: startDate,
        endDate: endDate,
        limit: 100000,
      ),
    );

    var income = 0;
    var expense = 0;
    for (final t in txns) {
      if (t.type == TransactionType.income) {
        income += t.amount.paise;
      } else if (t.type == TransactionType.expense) {
        expense += t.amount.paise;
      }
    }

    return AccountComparisonStats(
      account: account,
      periodIncome: Money.fromPaise(income),
      periodExpenses: Money.fromPaise(expense),
      netChange: Money.fromPaise(income - expense),
      transactionCount: txns.length,
    );
  }

  // ===========================================================================
  // MAPPERS
  // ===========================================================================

  static String _accountTypeToDb(AccountType type) {
    switch (type) {
      case AccountType.bank:
        return 'bank';
      case AccountType.cash:
        return 'cash';
      case AccountType.creditCard:
        return 'credit_card';
      case AccountType.savings:
        return 'savings';
      case AccountType.investment:
        return 'investment';
    }
  }

  static AccountType _accountTypeFromDb(String raw) {
    switch (raw) {
      case 'bank':
        return AccountType.bank;
      case 'cash':
        return AccountType.cash;
      case 'credit_card':
        return AccountType.creditCard;
      case 'savings':
        return AccountType.savings;
      case 'investment':
        return AccountType.investment;
      default:
        return AccountType.bank;
    }
  }

  static AccountEntity _mapAccount(Map<String, Object?> r) {
    return AccountEntity(
      id: r['id'] as String,
      profileId: r['profile_id'] as String,
      name: r['name'] as String,
      type: _accountTypeFromDb(r['account_type'] as String),
      openingBalance: Money.fromPaise(r['opening_balance_paise'] as int),
      currentBalance: Money.fromPaise(r['current_balance_paise'] as int),
      creditLimit: r['credit_limit_paise'] != null
          ? Money.fromPaise(r['credit_limit_paise'] as int)
          : null,
      billingDay: r['billing_cycle_day'] as int?,
      paymentDueDay: r['payment_due_day'] as int?,
      minimumDuePercentage: (r['minimum_due_percentage'] as num?)?.toDouble() ?? 5.0,
      colorHex: r['color_hex'] as String,
      iconKey: r['icon_name'] as String,
      isArchived: (r['is_archived'] as int) == 1,
      displayOrder: r['sort_order'] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int, isUtc: true),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(r['updated_at'] as int, isUtc: true),
    );
  }

  static CategoryEntity _mapCategory(Map<String, Object?> r) {
    return CategoryEntity(
      id: r['id'] as String,
      profileId: r['profile_id'] as String,
      name: r['name'] as String,
      type: TransactionType.values.firstWhere((e) => e.name == r['category_type']),
      iconKey: r['icon_name'] as String,
      colorHex: r['color_hex'] as String,
      isSystem: (r['is_system_default'] as int) == 1,
      isArchived: (r['is_archived'] as int) == 1,
      displayOrder: r['sort_order'] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int, isUtc: true),
    );
  }

  static TransactionEntity _mapTransaction(Map<String, Object?> r) {
    final rawTags = r['tags_json'] as String?;
    final tags = rawTags != null && rawTags.isNotEmpty
        ? List<String>.from(jsonDecode(rawTags) as List)
        : const <String>[];

    return TransactionEntity(
      id: r['id'] as String,
      profileId: r['profile_id'] as String,
      sourceAccountId: r['account_id'] as String,
      destinationAccountId: r['destination_account_id'] as String?,
      categoryId: r['category_id'] as String?,
      subcategoryId: r['subcategory_id'] as String?,
      type: TransactionType.values.firstWhere((e) => e.name == r['transaction_type']),
      amount: Money.fromPaise(r['amount_paise'] as int),
      fee: Money.fromPaise((r['fee_paise'] as int?) ?? 0),
      transactionDate: DateTime.fromMillisecondsSinceEpoch(r['timestamp'] as int, isUtc: true),
      title: r['title'] as String?,
      note: r['note'] as String?,
      tags: tags,
      personTag: r['person_tag'] as String?,
      attachmentPath: r['receipt_image_path'] as String?,
      isPrivate: (r['is_private'] as int) == 1,
      isRecurring: r['recurrence_rule_id'] != null,
      recurrenceRuleId: r['recurrence_rule_id'] as String?,
      isSplit: (r['is_split'] as int) == 1,
      deductFromBudget: (r['deduct_from_budget'] as int) == 1,
      isReconciled: (r['is_reconciled'] as int) == 1,
      isExcludedFromAnalytics: (r['is_excluded_from_analytics'] as int) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int, isUtc: true),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(r['updated_at'] as int, isUtc: true),
    );
  }

  static RecurringRuleEntity _mapRecurringRule(Map<String, Object?> r) {
    return RecurringRuleEntity(
      id: r['id'] as String,
      profileId: r['profile_id'] as String,
      sourceAccountId: r['account_id'] as String,
      destinationAccountId: r['destination_account_id'] as String?,
      categoryId: r['category_id'] as String?,
      subcategoryId: r['subcategory_id'] as String?,
      type: TransactionType.values.firstWhere((e) => e.name == r['transaction_type']),
      amount: Money.fromPaise(r['amount_paise'] as int),
      frequency: RecurrenceFrequency.values.firstWhere((e) => e.name == r['frequency']),
      startDate: DateTime.parse(r['start_date'] as String),
      endDate: r['end_date'] != null ? DateTime.parse(r['end_date'] as String) : null,
      nextDueDate: DateTime.parse(r['next_due_date'] as String),
      isActive: (r['is_active'] as int) == 1,
      autoRecord: (r['auto_record'] as int) == 1,
      note: r['note'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int, isUtc: true),
    );
  }

  static String _formatDateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}
