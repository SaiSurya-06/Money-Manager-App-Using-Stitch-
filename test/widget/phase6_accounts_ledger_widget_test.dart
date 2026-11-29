import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager/app/theme/app_theme.dart';
import 'package:money_manager/core/currency/money.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/financial_engine/financial_engine.dart';
import 'package:money_manager/core/providers/financial_providers.dart';
import 'package:money_manager/core/security/pin_security_service.dart';
import 'package:money_manager/features/accounts/presentation/screens/accounts_screen.dart';
import 'package:money_manager/features/authentication/application/auth_notifier.dart';
import 'package:money_manager/features/ledger/presentation/screens/ledger_screen.dart';

AuthNotifier _authenticatedNotifier() {
  final n = AuthNotifier(PinSecurityService(iterations: 10));
  n.createProfile(name: 'Surya');
  n.setupPin('1234');
  return n;
}

void main() {
  final now = DateTime.now().toUtc();

  group('Phase 6 Accounts & Ledger Widget Tests', () {
    testWidgets('AccountsScreen renders accounts and credit card utilization', (tester) async {
      final accounts = [
        AccountEntity(
          id: 'acc_1',
          profileId: 'profile_primary',
          name: 'HDFC Savings',
          type: AccountType.bank,
          openingBalance: Money.parse('10000.00'),
          currentBalance: Money.parse('10000.00'),
          colorHex: '#1E88E5',
          iconKey: 'account_balance',
          createdAt: now,
          updatedAt: now,
        ),
        AccountEntity(
          id: 'acc_2',
          profileId: 'profile_primary',
          name: 'SBI Card',
          type: AccountType.creditCard,
          openingBalance: Money.parse('400.00'),
          currentBalance: Money.parse('400.00'),
          creditLimit: Money.parse('20000.00'),
          colorHex: '#F5B800',
          iconKey: 'credit_card',
          createdAt: now,
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((_) => _authenticatedNotifier()),
            accountsProvider.overrideWith((_) async => accounts),
            financialSummaryProvider.overrideWith(
              (_) async => FinancialSummary(
                totalAssets: Money.parse('10000.00'),
                totalLiabilities: Money.parse('400.00'),
                netWorth: Money.parse('9600.00'),
                totalIncome: Money.zero,
                totalExpenses: Money.zero,
                netCashFlow: Money.zero,
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AccountsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('HDFC Savings'), findsOneWidget);
      expect(find.text('SBI Card'), findsOneWidget);
      expect(find.text('2.0% used'), findsOneWidget);
    });

    testWidgets('LedgerScreen renders transactions and filter chips in Dark Theme', (tester) async {
      final accounts = [
        AccountEntity(
          id: 'acc_1',
          profileId: 'profile_primary',
          name: 'Main Bank',
          type: AccountType.bank,
          openingBalance: Money.parse('10000.00'),
          currentBalance: Money.parse('10000.00'),
          colorHex: '#1E88E5',
          iconKey: 'account_balance',
          createdAt: now,
          updatedAt: now,
        ),
      ];
      final txns = [
        TransactionEntity(
          id: 't1',
          profileId: 'profile_primary',
          sourceAccountId: 'acc_1',
          type: TransactionType.expense,
          amount: Money.parse('1250.00'),
          transactionDate: now,
          title: 'Weekly Groceries',
          createdAt: now,
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((_) => _authenticatedNotifier()),
            accountsProvider.overrideWith((_) async => accounts),
            categoriesProvider.overrideWith((_) async => const []),
            ledgerTransactionsProvider.overrideWith((_) async => txns),
            financialSummaryProvider.overrideWith(
              (_) async => FinancialSummary(
                totalAssets: Money.parse('8750.00'),
                totalLiabilities: Money.zero,
                netWorth: Money.parse('8750.00'),
                totalIncome: Money.zero,
                totalExpenses: Money.parse('1250.00'),
                netCashFlow: Money.parse('-1250.00'),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const LedgerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Weekly Groceries'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Income'), findsWidgets);
      expect(find.text('Expense'), findsOneWidget);
      expect(find.text('Transfer'), findsOneWidget);
    });
  });
}
