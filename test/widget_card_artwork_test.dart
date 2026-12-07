import 'dart:io';
import 'dart:typed_data';

import 'package:cards_wallet/data/banks.dart';
import 'package:cards_wallet/data/card_designs.dart';
import 'package:cards_wallet/models/card_data.dart';
import 'package:cards_wallet/services/widget_card_artwork.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

CardData _card(
  String network, {
  String? design,
  int? start,
  int? end,
  String? path,
}) => CardData(
  id: 'artwork-test',
  encryptedCardNumber: 'never-export',
  encryptedExpiryDate: 'never-export',
  encryptedCvv: 'never-export',
  lastFourDigits: '4242',
  cardType: network,
  bankId: 'hdfc',
  designId: design,
  customGradientStartColor: start,
  customGradientEndColor: end,
  customGradientAngle: 63,
  customBackgroundImagePath: path,
);

void main() {
  testWidgets(
    'widget artwork uses saved design assets and actual cropped network logos',
    (tester) async {
      final fixtures = [
        _card('Visa', design: CardDesigns.gradient.first.id),
        _card('Mastercard', design: CardDesigns.dualTone.first.id),
        _card('RuPay', design: CardDesigns.abstract.first.id),
        _card('American Express', design: CardDesigns.monochrome.first.id),
      ];
      final output = <Map<String, Object>>[];
      for (var i = 0; i < fixtures.length; i++) {
        final result = await tester.runAsync(
          () => WidgetCardArtwork.render(
            fixtures[i],
            fallbackPrimary: Banks.all.first.primaryColor,
            fallbackSecondary: Banks.all.first.secondaryColor,
          ),
        );
        expect(result, isNotNull);
        final artwork = result!;
        final background = img.decodeJpg(artwork['background'] as Uint8List);
        final logo = img.decodePng(artwork['logo'] as Uint8List);
        final bankLogo = img.decodePng(artwork['bankLogo'] as Uint8List);
        expect(background?.width, WidgetCardArtwork.width);
        expect(background?.height, WidgetCardArtwork.height);
        expect(logo, isNotNull);
        expect(bankLogo, isNotNull);
        expect((artwork['background'] as Uint8List).length, lessThan(131072));
        expect(artwork.keys.toSet(), {
          'background',
          'foreground',
          'logo',
          'bankLogo',
          'customArtwork',
        });
        expect(artwork['customArtwork'], false);
        if (const bool.fromEnvironment('WRITE_WIDGET_PREVIEWS')) {
          await tester.runAsync(() async {
            final dir = Directory('build/widget-previews');
            await dir.create(recursive: true);
            await File('${dir.path}/foreground-$i.txt')
                .writeAsString('${artwork['foreground']}');
            await File('${dir.path}/artwork-$i.jpg')
                .writeAsBytes(artwork['background'] as Uint8List);
            await File('${dir.path}/logo-$i.png')
                .writeAsBytes(artwork['logo'] as Uint8List);
            await File('${dir.path}/bank-logo-$i.png')
                .writeAsBytes(artwork['bankLogo'] as Uint8List);
          });
        }
        output.add(artwork);
      }
      expect(output[0]['background'], isNot(equals(output[1]['background'])));
      final changedFields = await tester.runAsync(
        () => WidgetCardArtwork.render(
          fixtures.first.copyWith(
            lastFourDigits: '9999',
            cardNickname: 'DO NOT EXPORT',
            notes: 'DO NOT EXPORT',
          ),
          fallbackPrimary: Banks.all.first.primaryColor,
          fallbackSecondary: Banks.all.first.secondaryColor,
        ),
      );
      expect(
        changedFields!['background'],
        orderedEquals(output[0]['background'] as Uint8List),
        reason: 'Background rendering must not capture card numbers, names, notes or other wallet overlays.',
      );
    },
  );

  testWidgets(
    'custom gradients work without bank substitution or external image access',
    (tester) async {
      final result = await tester.runAsync(
        () => WidgetCardArtwork.render(
          _card(
            'Visa',
            start: 0xFF251247,
            end: 0xFF81D8DB,
            path: '/outside/private-card-photo.png',
          ),
          fallbackPrimary: Colors.red,
          fallbackSecondary: Colors.orange,
          includeCustomImage: true,
        ),
      );
      expect(result!['customArtwork'], false);
      expect(img.decodeJpg(result['background'] as Uint8List), isNotNull);
      expect(result.keys, isNot(contains('customBackgroundImagePath')));
    },
  );

  testWidgets('home widget artwork preserves the official Slice logo colors', (
    tester,
  ) async {
    final result = await tester.runAsync(
      () => WidgetCardArtwork.render(
        _card('Visa').copyWith(bankId: 'slice'),
        fallbackPrimary: Colors.blue,
        fallbackSecondary: Colors.indigo,
      ),
    );
    final logo = img.decodePng(result!['bankLogo'] as Uint8List)!;
    expect(
      logo.any((pixel) => pixel.r > 120 && pixel.g < 60 && pixel.b > 100),
      isTrue,
    );
  });

  testWidgets('JCB keeps all its colors on a dark widget card', (tester) async {
    final result = await tester.runAsync(
      () => WidgetCardArtwork.render(
        _card('JCB'),
        fallbackPrimary: Colors.black,
        fallbackSecondary: Colors.black,
      ),
    );
    final logo = img.decodePng(result!['logo'] as Uint8List)!;
    expect(logo.any((p) => p.r > 160 && p.g < 80 && p.b < 90), isTrue);
    expect(logo.any((p) => p.g > 100 && p.r < 80 && p.b < 115), isTrue);
    expect(logo.any((p) => p.b > 115 && p.r < 80 && p.g < 115), isTrue);
  });

  testWidgets('Axis widget logo turns white on the low-contrast gradient', (
    tester,
  ) async {
    for (final (id, usesWhite) in [
      ('gradient_08', true),
      ('gradient_09', false),
    ]) {
      final result = await tester.runAsync(
        () => WidgetCardArtwork.render(
          _card('Visa', design: id).copyWith(bankId: 'axis'),
          fallbackPrimary: Colors.black,
          fallbackSecondary: Colors.black,
        ),
      );
      final logo = img.decodePng(result!['bankLogo'] as Uint8List)!;
      expect(
        logo.any(
          (p) => p.a == 255 && p.r == 0xAE && p.g == 0x28 && p.b == 0x5D,
        ),
        !usesWhite,
      );
      expect(
        logo.any((p) => p.a == 255 && p.r == 255 && p.g == 255 && p.b == 255),
        usesWhite,
      );
      // The gaps between the letters stay transparent.
      expect(
        logo.any(
          (p) =>
              p.a == 0 &&
              p.x > logo.width / 3 &&
              p.x < logo.width * .85 &&
              p.y > logo.height / 4 &&
              p.y < logo.height * .75,
        ),
        isTrue,
      );
    }
  });

  testWidgets(
    'requested logos retain their brand pixels on dark and light cards',
    (tester) async {
      for (final design in ['gradient_08', 'gradient_09']) {
        for (final (bank, network, issuerColors, networkColors) in [
          (
            'yes',
            'Visa',
            [0x005192, 0xC4261B],
            [design == 'gradient_08' ? 0xFFFFFF : 0x1434CB],
          ),
          ('kotak', 'Mastercard', [0x003874, 0xED1C24], [0xEB001B, 0xF79E1B]),
          (
            'axis',
            'JCB',
            [design == 'gradient_08' ? 0xFFFFFF : 0xAE285D],
            [0x0A4EA1, 0xEE1C24, 0x05A551],
          ),
        ]) {
          final result = await tester.runAsync(
            () => WidgetCardArtwork.render(
              _card(network, design: design).copyWith(bankId: bank),
              fallbackPrimary: Colors.black,
              fallbackSecondary: Colors.black,
            ),
          );
          for (final (key, expectedColors) in [
            ('bankLogo', issuerColors),
            ('logo', networkColors),
          ]) {
            final logo = img.decodePng(result![key] as Uint8List)!;
            final opaqueColors = {
              for (final pixel in logo)
                if (pixel.a == 255)
                  (pixel.r.toInt() << 16) |
                      (pixel.g.toInt() << 8) |
                      pixel.b.toInt(),
            };
            expect(
              opaqueColors,
              containsAll(expectedColors),
              reason: '$design / $bank / $network / $key',
            );
          }
        }
      }
    },
  );

  testWidgets(
    'ICICI widget artwork turns only the low-contrast lettering white',
    (tester) async {
      for (final (design, usesWhite) in [
        ('gradient_blur_04', true),
        ('gradient_09', false),
      ]) {
        final result = await tester.runAsync(
          () => WidgetCardArtwork.render(
            _card('Visa', design: design).copyWith(bankId: 'icici'),
            fallbackPrimary: Colors.black,
            fallbackSecondary: Colors.black,
          ),
        );
        final logo = img.decodePng(result!['bankLogo'] as Uint8List)!;
        final colors = {
          for (final pixel in logo)
            if (pixel.a == 255)
              (pixel.r.toInt() << 16) |
                  (pixel.g.toInt() << 8) |
                  pixel.b.toInt(),
        };
        expect(colors, containsAll([0xF06321, 0xAE282E]));
        expect(colors.contains(0x004A7F), !usesWhite);
        expect(
          logo.any(
            (pixel) =>
                pixel.x > logo.width / 3 &&
                pixel.a == 255 &&
                pixel.r == 255 &&
                pixel.g == 255 &&
                pixel.b == 255,
          ),
          usesWhite,
        );
      }
    },
  );

  testWidgets('bank without a real logo falls back to its name', (
    tester,
  ) async {
    final result = await tester.runAsync(
      () => WidgetCardArtwork.render(
        _card('Visa').copyWith(bankId: 'other'),
        fallbackPrimary: Colors.blue,
        fallbackSecondary: Colors.indigo,
      ),
    );
    expect(result, isNot(contains('bankLogo')));
  });
}
