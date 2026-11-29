import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager/app/app.dart';
import 'package:money_manager/core/config/app_environment.dart';

void main() {
  setUp(() {
    AppEnvironment.current = AppEnvironment.qa();
  });

  testWidgets('App smoke test - verifies initial bootstrap and shell',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MoneyManagerApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Money Manager V2'), findsOneWidget);
    expect(find.text('Dashboard'), findsWidgets);
  });
}
