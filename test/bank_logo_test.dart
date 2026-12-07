import 'package:cards_wallet/data/banks.dart';
import 'package:cards_wallet/data/card_designs.dart';
import 'package:cards_wallet/widgets/card_background_surface.dart';
import 'package:cards_wallet/widgets/card_logo_contrast.dart';
import 'package:cards_wallet/widgets/bank_logo.dart';
import 'package:cards_wallet/widgets/wallet_card.dart';
import 'package:cards_wallet/widgets/wallet_card_face.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('official issuer logos load in compact and card previews', (
    tester,
  ) async {
    final issuers = Banks.all
        .where((bank) => bank.logoPathLarge?.endsWith('.webp') == true)
        .toList();
    expect(issuers, hasLength(17));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Wrap(
              children: [
                for (final bank in issuers) ...[
                  BankLogo(bank: bank, size: 18),
                  BankLogo(bank: bank, size: 30, useSmall: false, maxWidth: 96),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final logos = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(logos, hasLength(34));
    for (var i = 0; i < issuers.length; i++) {
      final compact = logos[i * 2];
      final card = logos[i * 2 + 1];
      expect((compact.image as AssetImage).assetName, issuers[i].logoPathSmall);
      expect((card.image as AssetImage).assetName, issuers[i].logoPathLarge);
      expect(card.color, isNull);
      expect(card.width, lessThanOrEqualTo(96));
    }
    await tester.runAsync(() async {
      final context = tester.element(find.byType(Image).first);
      for (final provider in logos.map((logo) => logo.image).toSet()) {
        await precacheImage(
          provider,
          context,
          onError: (error, stackTrace) =>
              fail('Could not load issuer logo: $error'),
        );
      }
    });
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Axis turns white on the low-contrast gradient only', (
    tester,
  ) async {
    for (final (id, usesWhite) in [
      ('gradient_08', true),
      ('gradient_09', false),
    ]) {
      final design = CardDesigns.getById(id)!;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                height: 227,
                child: CardBackgroundSurface(
                  design: design,
                  fallbackPrimaryColor: design.primaryColor,
                  fallbackSecondaryColor: design.secondaryColor,
                  borderRadius: BorderRadius.zero,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: BankLogo(
                      bank: Banks.getById('axis'),
                      useSmall: false,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final logo = tester.widget<SvgPicture>(find.byType(SvgPicture).last);
      final loader = logo.bytesLoader as SvgAssetLoader;
      expect(loader.assetName, 'assets/banks-logo-large/axis.svg');
      expect(loader.colorMapper, usesWhite ? isNotNull : isNull);
      expect(logo.colorFilter, isNull);
      expect(find.byType(CardLogoOutline), findsNothing);
    }
  });

  testWidgets('American Express issuer uses the full wordmark on dark cards', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BankLogo(
            bank: Banks.getById('amex'),
            size: 30,
            useSmall: false,
            backgroundColor: Colors.black,
          ),
        ),
      ),
    );

    final logo = tester.widget<SvgPicture>(find.byType(SvgPicture).last);
    final loader = logo.bytesLoader as SvgAssetLoader;
    expect(loader.assetName, 'assets/networks/amex.svg');
    expect(logo.colorFilter, isNull);
  });

  testWidgets('AMEX preview puts full issuer and compact network logos', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 227,
            child: WalletCardFace(
              bank: null,
              network: CardNetwork.amex,
              categoryName: 'Credit',
              nickname: 'Travel',
              cardNumber: '•••• •••••• •1007',
              cardholderName: 'Test User',
              expiryDate: '12/30',
              backgroundColor: Color(0xFF1144CC),
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(BankLogo), findsOneWidget);
    final logos = tester
        .widgetList<SvgPicture>(find.byType(SvgPicture))
        .toList();
    final assetNames = logos
        .map((logo) => (logo.bytesLoader as SvgAssetLoader).assetName)
        .toSet();

    expect(assetNames, {
      'assets/networks/amex.svg',
      'assets/networks/amex-small.svg',
    });
    expect(logos.every((logo) => logo.colorFilter == null), isTrue);
  });
}
