import 'package:cards_wallet/providers/theme_provider.dart';
import 'package:cards_wallet/screens/card_edit_screen.dart';
import 'package:cards_wallet/services/ocr_service.dart';
import 'package:cards_wallet/widgets/card_network_logo.dart';
import 'package:cards_wallet/widgets/wallet_card.dart';
import 'package:cards_wallet/widgets/wallet_card_face.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'card editor uses a compact header save action and previews logo',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final themeProvider = ThemeProvider();
      addTearDown(themeProvider.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: themeProvider,
          child: MaterialApp(
            theme: themeProvider.lightTheme,
            home: const CardEditScreen(
              ocrResult: OCRResult(
                cardNumber: '4160210817418901',
                expiryDate: '07/26',
                cardholderName: 'Gaurav Agarwal',
                cardType: 'Visa',
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final save = find.byKey(const ValueKey('card-editor-save'));
      expect(save, findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: save),
        findsOneWidget,
      );
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
        isNull,
      );

      final logos = tester
          .widgetList<CardNetworkLogo>(find.byType(CardNetworkLogo))
          .toList();
      expect(find.byType(WalletCardFace), findsOneWidget);
      expect(
        tester.widget<WalletCardFace>(find.byType(WalletCardFace)).cardNumber,
        '4160 2108 1741 8901',
      );
      expect(
        logos.any(
          (logo) =>
              logo.forceNetwork == CardNetwork.visa && logo.maxWidth == 100,
        ),
        isTrue,
      );

      await tester.enterText(find.byType(TextField).first, '4160210817411111');
      await tester.pump();
      expect(
        tester.widget<WalletCardFace>(find.byType(WalletCardFace)).cardNumber,
        '4160 2108 1741 1111',
      );
      final inputNetwork = find.byKey(const ValueKey('card-number-network'));
      await tester.ensureVisible(inputNetwork);
      await tester.tap(inputNetwork);
      await tester.pumpAndSettle();
      expect(find.text('Card network'), findsOneWidget);
      expect(find.text('Google Pay'), findsNothing);
      expect(find.widgetWithText(ListTile, 'Visa'), findsWidgets);
      final ruPay = find.widgetWithText(ListTile, 'RuPay');
      await tester.scrollUntilVisible(
        ruPay,
        110,
        scrollable: find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(ruPay);
      await tester.pumpAndSettle();

      final preview = find.byType(WalletCardFace);
      expect(tester.widget<WalletCardFace>(preview).network, CardNetwork.rupay);
      final logo = find.descendant(
        of: preview,
        matching: find.byType(CardNetworkLogo),
      );
      expect(tester.widget<CardNetworkLogo>(logo).maxWidth, 67);

      await tester.tap(find.byKey(const ValueKey('preview-card-network')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Automatic'));
      await tester.pumpAndSettle();
      expect(tester.widget<WalletCardFace>(preview).network, CardNetwork.visa);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('scan review does not expose OCR diagnostic controls', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final themeProvider = ThemeProvider();
    addTearDown(themeProvider.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: themeProvider,
        child: MaterialApp(
          theme: themeProvider.lightTheme,
          home: const CardEditScreen(
            ocrResult: OCRResult(
              cardNumber: '4111111111111111',
              expiryDate: '07/30',
              cardholderName: 'Test User',
              cardType: 'Visa',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('View image sent to OCR'), findsNothing);
    expect(find.textContaining('Brightness'), findsNothing);
    expect(find.textContaining('Sharpness'), findsNothing);
  });

  testWidgets('validation errors keep expiry and CVV fields top-aligned', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final themeProvider = ThemeProvider();
    addTearDown(themeProvider.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: themeProvider,
        child: MaterialApp(
          theme: themeProvider.lightTheme,
          home: const CardEditScreen(
            ocrResult: OCRResult(
              cardNumber: '4111111111111111',
              expiryDate: '07/30',
              cardholderName: 'Test User',
              cardType: 'Visa',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), '1330');
    await tester.tap(find.byKey(const ValueKey('card-editor-save')));
    await tester.pump();

    expect(find.text('Invalid'), findsOneWidget);
    expect(
      tester.getTopLeft(fields.at(1)).dy,
      closeTo(tester.getTopLeft(fields.at(2)).dy, 0.01),
    );
  });
}
