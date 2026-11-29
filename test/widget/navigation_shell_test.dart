import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager/app/app.dart';
import 'package:money_manager/core/config/app_environment.dart';

void main() {
  setUp(() {
    AppEnvironment.current = AppEnvironment.qa();
  });

  group('Five-Tab Application Shell Navigation', () {
    testWidgets('renders all 5 navigation tabs and starts on Dashboard',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MoneyManagerApp(),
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
        const ProviderScope(
          child: MoneyManagerApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap on Ledger tab
      await tester.tap(find.text('Ledger'));
      await tester.pumpAndSettle();

      // Check Ledger header
      expect(find.text('Transaction Register'), findsOneWidget);
    });

    testWidgets('navigates to More tab and shows Theme switcher',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MoneyManagerApp(),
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
