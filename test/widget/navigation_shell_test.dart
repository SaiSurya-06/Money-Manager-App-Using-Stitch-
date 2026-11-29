import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager/app/app.dart';
import 'package:money_manager/core/config/app_environment.dart';
import 'package:money_manager/core/currency/money.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/financial_engine/financial_engine.dart';
import 'package:money_manager/core/providers/financial_providers.dart';
import 'package:money_manager/core/security/pin_security_service.dart';
import 'package:money_manager/features/authentication/application/auth_notifier.dart';

AuthNotifier _authenticatedTestNotifier() {
  final notifier = AuthNotifier(PinSecurityService(iterations: 10));
  notifier.createProfile(name: 'QA User', type: ProfileType.personal);
  notifier.setupPin('1234');
  return notifier;
}

List<Override> _shellOverrides() => [
      authStateProvider.overrideWith((_) => _authenticatedTestNotifier()),
      accountsProvider.overrideWith((_) async => const []),
      categoriesProvider.overrideWith((_) async => const []),
      ledgerTransactionsProvider.overrideWith((_) async => const []),
      financialSummaryProvider.overrideWith(
        (_) async => const FinancialSummary(
          totalAssets: Money.zero,
          totalLiabilities: Money.zero,
          netWorth: Money.zero,
          totalIncome: Money.zero,
          totalExpenses: Money.zero,
          netCashFlow: Money.zero,
        ),
      ),
    ];

void main() {
  setUp(() {
    AppEnvironment.current = AppEnvironment.qa();
  });

  group('Five-Tab Application Shell Navigation', () {
    testWidgets('renders all 5 navigation tabs and starts on Dashboard',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: _shellOverrides(),
          child: const MoneyManagerApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Check all 5 tabs exist in the NavigationBar
      expect(find.text('Dashboard'), findsWidgets);
      expect(find.text('Ledger'), findsOneWidget);
      expect(find.text('Accounts'), findsOneWidget);
      expect(find.text('Money Map'), findsOneWidget);
      expect(find.text('More'), findsOneWidget);

      // Verify initial screen is Dashboard
      expect(find.text('Money Manager V2'), findsOneWidget);
    });

    testWidgets('navigates to Ledger tab on tap', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: _shellOverrides(),
          child: const MoneyManagerApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap on Ledger tab
      await tester.tap(find.text('Ledger'));
      await tester.pumpAndSettle();

      // Check Ledger search bar
      expect(find.text('Search transactions...'), findsOneWidget);
    });

    testWidgets('navigates to More tab and shows Theme switcher',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: _shellOverrides(),
          child: const MoneyManagerApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap on More tab
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();

      // Check Appearance and Component Gallery entry
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Google Stitch Component Gallery'), findsOneWidget);
    });
  });
}
