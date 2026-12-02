import 'package:cards_wallet/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('onboarding can finish with the keyboard visible', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    final name = find.byKey(const ValueKey('onboarding-name-field'));
    final continueButton = find.byKey(const ValueKey('onboarding-continue'));
    expect(tester.widget<TextField>(name).focusNode!.hasFocus, isTrue);
    tester.view.viewInsets = const FakeViewPadding(bottom: 360);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.enterText(name, 'Avery');
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(continueButton),
      alignment: 1,
    );
    await tester.pumpAndSettle();

    expect(continueButton.hitTestable(), findsOneWidget);
    expect(tester.getBottomRight(continueButton).dy, lessThan(844 - 360));
    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('profile_display_name'), 'Avery');
    expect(tester.takeException(), isNull);
  });
}
