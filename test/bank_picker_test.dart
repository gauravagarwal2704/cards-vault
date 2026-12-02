import 'package:cards_wallet/providers/theme_provider.dart';
import 'package:cards_wallet/screens/card_edit_screen.dart';
import 'package:cards_wallet/screens/manual_add_card_screen.dart';
import 'package:cards_wallet/services/ocr_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const editors = {
    'manual add': ManualAddCardScreen(),
    'card editor': CardEditScreen(
      ocrResult: OCRResult(cardNumber: '4111111111111111', cardType: 'Visa'),
    ),
  };
  for (final entry in editors.entries) {
    testWidgets('${entry.key} plus opens the searchable bank list', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
          child: MaterialApp(home: entry.value),
        ),
      );
      await tester.pumpAndSettle();

      final browse = find.byTooltip('Browse banks');
      final hdfc = find.widgetWithText(ChoiceChip, 'HDFC');
      final bankChoices = find.ancestor(of: hdfc, matching: find.byType(Wrap));
      expect(
        find.descendant(of: bankChoices, matching: browse),
        findsOneWidget,
      );
      expect(
        find.widgetWithIcon(ActionChip, Icons.add_rounded),
        findsOneWidget,
      );
      await tester.ensureVisible(browse);
      await tester.pumpAndSettle();
      await tester.tap(browse);
      await tester.pumpAndSettle();

      final search = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Search banks...',
      );
      await tester.enterText(search, 'slice bank');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Slice Small Finance Bank'));
      await tester.pumpAndSettle();

      expect(search, findsNothing);
      final slice = find.widgetWithText(ChoiceChip, 'Slice Small Finance Bank');
      expect(find.descendant(of: bankChoices, matching: slice), findsOneWidget);
      expect(tester.widget<ChoiceChip>(slice).selected, isTrue);
      expect(tester.widget<Wrap>(bankChoices).children.last, isA<ActionChip>());

      await Scrollable.ensureVisible(tester.element(hdfc), alignment: 0.7);
      await tester.pumpAndSettle();
      await tester.tap(hdfc);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(hdfc).selected, isTrue);
      expect(slice, findsNothing);
    });
  }
}
