import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager/core/currency/money.dart';
import 'package:money_manager/core/data/repositories/sqlite_financial_repository.dart';
import 'package:money_manager/core/database/database_exceptions.dart';
import 'package:money_manager/core/database/sqlite_database_service.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/export/ledger_pdf_exporter.dart';
import 'package:money_manager/core/security/database_key_service.dart';
import 'package:money_manager/core/security/pin_security_service.dart';
import 'package:path/path.dart' as p;

class _FakeSecureStorage implements SecureStorageAdapter {
  final Map<String, String> _map = {};
  @override
  Future<void> delete(String key) async => _map.remove(key);
  @override
  Future<String?> read(String key) async => _map[key];
  @override
  Future<void> write(String key, String value) async => _map[key] = value;
}

void main() {
  group('Phase 6A Security & Key Management', () {
    test('DatabaseKeyService refuses to overwrite existing DB when key is missing', () async {
      final storage = _FakeSecureStorage();
      final keyService = DatabaseKeyService(storage);

      // First install creates key
      final key1 = await keyService.getOrCreateDatabaseKey(databaseFileExists: false);
      expect(key1.length, 64); // 256-bit hex

      // Reuse returns same key
      final key2 = await keyService.getOrCreateDatabaseKey(databaseFileExists: true);
      expect(key2, key1);

      // Simulate key loss with existing DB on disk -> throws DatabaseKeyMissingException
      await storage.delete('mm_v2_sqlcipher_master_key_v1');
      await expectLater(
        keyService.getOrCreateDatabaseKey(databaseFileExists: true),
        throwsA(isA<DatabaseKeyMissingException>()),
      );
    });

    test('PBKDF2-HMAC-SHA256 PIN verification and persistent lockout survive restart', () async {
      final db = SqliteDatabaseService(databasePathOverride: ':memory:', useFfi: true);
      await db.open();
      addTearDown(db.close);

      var fakeNow = DateTime(2026, 11, 29, 12, 0);
      final store = SqliteSecurityMetadataStore(db);

      final pin1 = PinSecurityService(store: store, clock: () => fakeNow, iterations: 100);
      await pin1.setPinAsync('2580');
      expect(pin1.isPinConfigured, isTrue);

      // Fail 5 times
      for (var i = 0; i < 4; i++) {
        expect(await pin1.verifyPinAsync('0000'), PinAuthStatus.incorrect);
      }
      expect(await pin1.verifyPinAsync('0000'), PinAuthStatus.lockedOut);
      expect(pin1.isLockedOut, isTrue);

      // Simulate app restart with new PinSecurityService instance reading SQLite
      final pin2 = PinSecurityService(store: store, clock: () => fakeNow, iterations: 100);
      await pin2.loadPersistedState();
      expect(pin2.isPinConfigured, isTrue);
      expect(pin2.isLockedOut, isTrue);
      expect(await pin2.verifyPinAsync('2580'), PinAuthStatus.lockedOut);

      // Advance clock past 30 minutes -> lockout expires and correct PIN works
      fakeNow = fakeNow.add(const Duration(minutes: 31));
      expect(pin2.isLockedOut, isFalse);
      expect(await pin2.verifyPinAsync('2580'), PinAuthStatus.success);
    });
  });

  group('Phase 6 SQLite Persistence, Financial Engine & Restart', () {
    late Directory tempDir;
    late String dbPath;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('mm_v2_p6_');
      dbPath = p.join(tempDir.path, 'test_ledger.db');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('Master Financial Fixture persists across SQLite close and reopen', () async {
      const profileId = 'prof_1';
      const bankId = 'acc_bank';
      const ccId = 'acc_cc';

      // Session 1: Create schema, accounts, and transactions
      final db1 = SqliteDatabaseService(databasePathOverride: dbPath, useFfi: true);
      await db1.open();
      final repo1 = SqliteFinancialRepository(db1);
      final now = DateTime.now().toUtc();

      await repo1.upsertProfile(
        ProfileEntity(
          id: profileId,
          name: 'Sai Surya',
          type: ProfileType.personal,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo1.seedDefaultCategories(profileId);

      // Opening bank balance: ₹10,000
      await repo1.createAccount(
        AccountEntity(
          id: bankId,
          profileId: profileId,
          name: 'HDFC Bank',
          type: AccountType.bank,
          openingBalance: Money.parse('10000.00'),
          currentBalance: Money.parse('10000.00'),
          colorHex: '#1E88E5',
          iconKey: 'account_balance',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // Opening CC liability: ₹0, Limit: ₹20,000
      await repo1.createAccount(
        AccountEntity(
          id: ccId,
          profileId: profileId,
          name: 'SBI Credit Card',
          type: AccountType.creditCard,
          openingBalance: Money.zero,
          currentBalance: Money.zero,
          creditLimit: Money.parse('20000.00'),
          billingDay: 5,
          paymentDueDay: 25,
          colorHex: '#F5B800',
          iconKey: 'credit_card',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // 1. Income: ₹5,000
      await repo1.recordTransaction(
        TransactionEntity(
          id: 't1',
          profileId: profileId,
          sourceAccountId: bankId,
          type: TransactionType.income,
          amount: Money.parse('5000.00'),
          transactionDate: now,
          title: 'Salary',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // 2. Bank expense: ₹1,500
      await repo1.recordTransaction(
        TransactionEntity(
          id: 't2',
          profileId: profileId,
          sourceAccountId: bankId,
          type: TransactionType.expense,
          amount: Money.parse('1500.00'),
          transactionDate: now,
          title: 'Groceries',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // 3. CC purchase: ₹1,000
      await repo1.recordTransaction(
        TransactionEntity(
          id: 't3',
          profileId: profileId,
          sourceAccountId: ccId,
          type: TransactionType.expense,
          amount: Money.parse('1000.00'),
          transactionDate: now,
          title: 'Electronics',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // 4. CC repayment: ₹600
      await repo1.recordTransaction(
        TransactionEntity(
          id: 't4',
          profileId: profileId,
          sourceAccountId: bankId,
          destinationAccountId: ccId,
          type: TransactionType.transfer,
          amount: Money.parse('600.00'),
          transactionDate: now,
          title: 'Card Bill Payment',
          createdAt: now,
          updatedAt: now,
        ),
      );

      await db1.close();

      // Session 2: Reopen from disk and verify exact reconciliation
      final db2 = SqliteDatabaseService(databasePathOverride: dbPath, useFfi: true);
      await db2.open();
      addTearDown(db2.close);
      final repo2 = SqliteFinancialRepository(db2);

      final bank = await repo2.getAccount(profileId, bankId);
      final cc = await repo2.getAccount(profileId, ccId);
      final summary = await repo2.computeSummary(profileId);

      expect(bank!.currentBalance.format(), '₹12,900.00');
      expect(cc!.currentBalance.format(), '₹400.00');
      expect(cc.availableCredit!.format(), '₹19,600.00');
      expect(cc.creditUtilizationRatio, 0.02);
      expect(summary.totalIncome.format(), '₹5,000.00');
      expect(summary.totalExpenses.format(), '₹2,500.00');
      expect(summary.netCashFlow.format(), '₹2,500.00');
      expect(summary.netWorth.format(), '₹12,500.00');

      // Test edit & delete reversal
      await repo2.deleteTransaction(profileId, 't2'); // Delete ₹1,500 bank expense
      final bankAfterDelete = await repo2.getAccount(profileId, bankId);
      expect(bankAfterDelete!.currentBalance.format(), '₹14,400.00');
    });

    test('Split transactions, Recurring idempotency, Profile isolation, and PDF Export', () async {
      final db = SqliteDatabaseService(databasePathOverride: dbPath, useFfi: true);
      await db.open();
      addTearDown(db.close);
      final repo = SqliteFinancialRepository(db);
      final now = DateTime.now().toUtc();

      await repo.upsertProfile(
        ProfileEntity(id: 'p1', name: 'User 1', type: ProfileType.personal, createdAt: now, updatedAt: now),
      );
      await repo.upsertProfile(
        ProfileEntity(id: 'p2', name: 'User 2', type: ProfileType.personal, createdAt: now, updatedAt: now),
      );
      await repo.seedDefaultCategories('p1');
      final cats = await repo.getCategories('p1', type: TransactionType.expense);

      await repo.createAccount(
        AccountEntity(
          id: 'a1',
          profileId: 'p1',
          name: 'Main Bank',
          type: AccountType.bank,
          openingBalance: Money.parse('5000.00'),
          currentBalance: Money.parse('5000.00'),
          colorHex: '#F5B800',
          iconKey: 'account_balance',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // Profile isolation check
      expect(await repo.getAccount('p2', 'a1'), isNull);

      // Invalid split rejected
      await expectLater(
        repo.recordTransaction(
          TransactionEntity(
            id: 'tx_bad_split',
            profileId: 'p1',
            sourceAccountId: 'a1',
            type: TransactionType.expense,
            amount: Money.parse('1000.00'),
            transactionDate: now,
            isSplit: true,
            createdAt: now,
            updatedAt: now,
          ),
          splitAllocations: [
            SplitAllocationEntity(
              id: 's1',
              transactionId: 'tx_bad_split',
              categoryId: cats[0].id,
              amount: Money.parse('400.00'),
              createdAt: now,
            ),
          ],
        ),
        throwsArgumentError,
      );

      // Valid split succeeds
      await repo.recordTransaction(
        TransactionEntity(
          id: 'tx_good_split',
          profileId: 'p1',
          sourceAccountId: 'a1',
          type: TransactionType.expense,
          amount: Money.parse('1000.00'),
          transactionDate: now,
          title: 'Supermarket',
          isSplit: true,
          createdAt: now,
          updatedAt: now,
        ),
        splitAllocations: [
          SplitAllocationEntity(
            id: 's1',
            transactionId: 'tx_good_split',
            categoryId: cats[0].id,
            amount: Money.parse('600.00'),
            createdAt: now,
          ),
          SplitAllocationEntity(
            id: 's2',
            transactionId: 'tx_good_split',
            categoryId: cats[1].id,
            amount: Money.parse('400.00'),
            createdAt: now,
          ),
        ],
      );

      // Recurring rule idempotency: running twice only creates 1 occurrence
      final today = DateTime(now.year, now.month, now.day);
      await repo.createRecurringRule(
        RecurringRuleEntity(
          id: 'rule_1',
          profileId: 'p1',
          sourceAccountId: 'a1',
          type: TransactionType.expense,
          amount: Money.parse('500.00'),
          frequency: RecurrenceFrequency.monthly,
          startDate: today,
          nextDueDate: today,
          note: 'Internet Bill',
          createdAt: now,
        ),
      );

      final firstRun = await repo.processDueRecurrences('p1', asOfDate: today);
      final secondRun = await repo.processDueRecurrences('p1', asOfDate: today);
      expect(firstRun, 1);
      expect(secondRun, 0);

      // Month-end clamping check (Jan 31 -> Feb 28 in non-leap year 2026)
      final nextFeb = SqliteFinancialRepository.calculateNextOccurrence(
        DateTime(2026, 1, 31),
        RecurrenceFrequency.monthly,
      );
      expect(nextFeb, DateTime(2026, 2, 28));

      // Offline PDF Export
      final txns = await repo.queryTransactions('p1');
      final pdfBytes = await LedgerPdfExporter.generateLedgerPdf(
        profileName: 'User 1',
        transactions: txns,
        accountNames: const {'a1': 'Main Bank'},
        categoryNames: {for (final c in cats) c.id: c.name},
      );
      expect(pdfBytes.isNotEmpty, isTrue);
      // PDF magic header %PDF-
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
    });
  });
}
