import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager/core/currency/money.dart';
import 'package:money_manager/core/data/daos/financial_dao.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/financial_engine/budget_calculator.dart';
import 'package:money_manager/core/financial_engine/financial_engine.dart';
import 'package:money_manager/core/security/pin_security_service.dart';

void main() {
  group('Money Value Object', () {
    test('exact string parsing without floats', () {
      expect(Money.parse('0.01').paise, 1);
      expect(Money.parse('1.00').paise, 100);
      expect(Money.parse('90.50').paise, 9050);
      expect(Money.parse('1000.00').paise, 100000);
      expect(Money.parse('123456.78').paise, 12345678);
      expect(Money.parse('₹1,23,456.78').paise, 12345678);
    });

    test('rejection of malformed amounts', () {
      expect(() => Money.parse('12.345'), throwsFormatException);
      expect(() => Money.parse('abc'), throwsFormatException);
    });

    test('arithmetic operators', () {
      final m1 = Money.fromPaise(5000); // ₹50.00
      final m2 = Money.fromPaise(2500); // ₹25.00
      expect((m1 + m2).paise, 7500);
      expect((m1 - m2).paise, 2500);
      expect((m1 * 2).paise, 10000);
      expect((m1 ~/ 2).paise, 2500);
    });
  });

  group('Phase 4 Master Financial Engine Scenario', () {
    late FinancialDao dao;
    late FinancialEngine engine;
    const profileId = 'prof_01';
    const bankAccountId = 'acc_bank';
    const ccAccountId = 'acc_cc';

    setUp(() {
      dao = FinancialDao();
      engine = FinancialEngine(dao: dao);

      // Create Profile
      dao.insertProfile(
        ProfileEntity(
          id: profileId,
          name: 'Sai Surya',
          type: ProfileType.personal,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      // Setup Accounts per Task 4M specification:
      // Opening bank balance: ₹10,000
      dao.insertAccount(
        AccountEntity(
          id: bankAccountId,
          profileId: profileId,
          name: 'HDFC Bank',
          type: AccountType.bank,
          openingBalance: Money.parse('10000.00'),
          currentBalance: Money.parse('10000.00'),
          colorHex: '#0055FF',
          iconKey: 'account_balance',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      // Opening CC liability: ₹0, Limit: ₹20,000
      dao.insertAccount(
        AccountEntity(
          id: ccAccountId,
          profileId: profileId,
          name: 'SBI Credit Card',
          type: AccountType.creditCard,
          openingBalance: Money.zero,
          currentBalance: Money.zero,
          creditLimit: Money.parse('20000.00'),
          colorHex: '#FF5500',
          iconKey: 'credit_card',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
    });

    test('executes complete Task 4M financial acceptance scenario', () {
      // 1. Record income: ₹5,000
      engine.recordIncome(
        TransactionEntity(
          id: 'txn_inc_1',
          profileId: profileId,
          sourceAccountId: bankAccountId,
          type: TransactionType.income,
          amount: Money.parse('5000.00'),
          transactionDate: DateTime.now(),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      // Bank balance should now be ₹15,000
      expect(dao.getAccount(bankAccountId, profileId: profileId)!.currentBalance.format(), '₹15,000.00');

      // 2. Record bank expense: ₹1,500
      engine.recordExpense(
        TransactionEntity(
          id: 'txn_exp_1',
          profileId: profileId,
          sourceAccountId: bankAccountId,
          type: TransactionType.expense,
          amount: Money.parse('1500.00'),
          transactionDate: DateTime.now(),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      // Bank balance should now be ₹13,500
      expect(dao.getAccount(bankAccountId, profileId: profileId)!.currentBalance.format(), '₹13,500.00');

      // 3. Record credit card purchase: ₹1,000
      engine.recordExpense(
        TransactionEntity(
          id: 'txn_cc_exp_1',
          profileId: profileId,
          sourceAccountId: ccAccountId,
          type: TransactionType.expense,
          amount: Money.parse('1000.00'),
          transactionDate: DateTime.now(),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      // CC liability is ₹1,000.00
      final ccAfterPurchase = dao.getAccount(ccAccountId, profileId: profileId)!;
      expect(ccAfterPurchase.currentBalance.format(), '₹1,000.00');
      expect(ccAfterPurchase.availableCredit!.format(), '₹19,000.00');

      // 4. Record credit card repayment from bank: ₹600
      engine.recordTransfer(
        TransactionEntity(
          id: 'txn_repay_1',
          profileId: profileId,
          sourceAccountId: bankAccountId,
          destinationAccountId: ccAccountId,
          type: TransactionType.transfer,
          amount: Money.parse('600.00'),
          transactionDate: DateTime.now(),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      // Verification of Task 4M Expected Outcomes:
      // Bank balance: ₹12,900
      final finalBank = dao.getAccount(bankAccountId, profileId: profileId)!;
      expect(finalBank.currentBalance.format(), '₹12,900.00');

      // Credit card outstanding: ₹400
      final finalCC = dao.getAccount(ccAccountId, profileId: profileId)!;
      expect(finalCC.currentBalance.format(), '₹400.00');

      // Available credit: ₹19,600
      expect(finalCC.availableCredit!.format(), '₹19,600.00');

      // Credit utilization: 2% (400 / 20000 = 0.02)
      expect(finalCC.creditUtilizationRatio, 0.02);

      // Financial Summary:
      final summary = engine.computeSummary(profileId);
      // Total income: ₹5,000
      expect(summary.totalIncome.format(), '₹5,000.00');
      // Total expenses: ₹2,500 (1500 bank + 1000 CC purchase. CC repayment is NOT an expense!)
      expect(summary.totalExpenses.format(), '₹2,500.00');
      // Net cash flow: ₹2,500
      expect(summary.netCashFlow.format(), '₹2,500.00');
      // Net worth: Assets (12900) - Liabilities (400) = ₹12,500
      expect(summary.netWorth.format(), '₹12,500.00');
    });

    test('profile isolation prohibits cross-profile access', () {
      const otherProfileId = 'prof_02';
      dao.insertProfile(
        ProfileEntity(
          id: otherProfileId,
          name: 'Other User',
          type: ProfileType.personal,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      // User from profile 2 cannot retrieve profile 1 bank account
      expect(dao.getAccount(bankAccountId, profileId: otherProfileId), isNull);
    });

    test('rejects transfer to same account', () {
      expect(
        () => engine.recordTransfer(
          TransactionEntity(
            id: 'txn_same',
            profileId: profileId,
            sourceAccountId: bankAccountId,
            destinationAccountId: bankAccountId,
            type: TransactionType.transfer,
            amount: Money.parse('100.00'),
            transactionDate: DateTime.now(),
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Security & Lockout Service', () {
    test('enforces 5 failed attempts lockout', () {
      final pinService = PinSecurityService()..setPin('1234');
      expect(pinService.isPinConfigured, isTrue);

      for (var i = 1; i <= 4; i++) {
        expect(pinService.verifyPin('0000'), PinAuthStatus.incorrect);
        expect(pinService.isLockedOut, isFalse);
      }

      // 5th failed attempt triggers lockout
      expect(pinService.verifyPin('0000'), PinAuthStatus.lockedOut);
      expect(pinService.isLockedOut, isTrue);
    });
  });

  group('Budget Calculator', () {
    test('calculates daily allowance accurately', () {
      final allowance = BudgetCalculator.calculateDailyAllowance(
        totalBudget: Money.parse('30000.00'),
        totalSpent: Money.parse('15000.00'),
        daysRemainingInMonth: 15,
      );
      expect(allowance.format(), '₹1,000.00');
    });
  });
}
