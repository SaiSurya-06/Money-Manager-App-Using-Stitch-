import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager/app/app.dart';
import 'package:money_manager/core/config/app_environment.dart';
import 'package:money_manager/core/domain/entities/financial_entities.dart';
import 'package:money_manager/core/security/pin_security_service.dart';
import 'package:money_manager/features/authentication/application/auth_notifier.dart';

AuthNotifier _authenticatedTestNotifier() {
  final notifier = AuthNotifier(PinSecurityService(iterations: 10));
  notifier.createProfile(name: 'QA User', type: ProfileType.personal);
  notifier.setupPin('1234');
  return notifier;
}

void main() {
  setUp(() {
    AppEnvironment.current = AppEnvironment.qa();
  });

  testWidgets('App smoke test - verifies initial bootstrap and shell',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((_) => _authenticatedTestNotifier()),
        ],
        child: const MoneyManagerApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Money Manager V2'), findsOneWidget);
    expect(find.text('Dashboard'), findsWidgets);
  });
}
