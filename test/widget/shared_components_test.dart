import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager/app/theme/app_theme.dart';
import 'package:money_manager/shared/widgets/app_button.dart';
import 'package:money_manager/shared/widgets/app_card.dart';
import 'package:money_manager/shared/widgets/app_category_chip.dart';
import 'package:money_manager/shared/widgets/app_currency_text.dart';

void main() {
  Widget buildTestableWidget(Widget child, {bool isDark = true}) {
    return MaterialApp(
      theme: isDark ? AppTheme.darkTheme : AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('Shared Stitch UI Components', () {
    testWidgets('AppButton renders label and responds to tap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        buildTestableWidget(
          AppButton(
            label: 'Submit',
            onPressed: () => tapped = true,
          ),
        ),
      );

      expect(find.text('Submit'), findsOneWidget);
      await tester.tap(find.text('Submit'));
      expect(tapped, isTrue);
    });

    testWidgets('AppCard renders child content', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          const AppCard(
            child: Text('Card Content'),
          ),
        ),
      );

      expect(find.text('Card Content'), findsOneWidget);
    });

    testWidgets('AppCurrencyText renders formatted INR amount', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          const AppCurrencyText(paise: 50000),
        ),
      );

      expect(find.text('₹500.00'), findsOneWidget);
    });

    testWidgets('AppCategoryChip displays label and handles selection toggle',
        (tester) async {
      var selected = false;
      await tester.pumpWidget(
        buildTestableWidget(
          StatefulBuilder(
            builder: (ctx, setState) => AppCategoryChip(
              label: 'Food',
              isSelected: selected,
              onTap: () => setState(() => selected = !selected),
            ),
          ),
        ),
      );

      expect(find.text('Food'), findsOneWidget);
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      expect(selected, isTrue);
    });
  });
}
