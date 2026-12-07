import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cards_wallet/data/banks.dart';
import 'package:cards_wallet/data/card_designs.dart';
import 'package:cards_wallet/data/card_logo_colors.dart';
import 'package:cards_wallet/utils/card_contrast.dart';
import 'package:cards_wallet/widgets/card_logo_contrast.dart';
import 'package:cards_wallet/widgets/card_network_logo.dart';
import 'package:cards_wallet/widgets/wallet_card.dart';
import 'package:cards_wallet/widgets/wallet_card_face.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('JCB keeps its colors and gets one dark stroke on light cards', (
    tester,
  ) async {
    for (final background in [Colors.black, Colors.white]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CardLogoBackground(
              issuer: const [],
              network: [background],
              child: const Center(
                child: CardNetworkLogo(
                  cardNumber: '',
                  forceNetwork: CardNetwork.jcb,
                  height: 48,
                ),
              ),
            ),
          ),
        ),
      );

      final logo = tester.widget<SvgPicture>(find.byType(SvgPicture).last);
      expect(logo.colorFilter, isNull);
      expect((logo.bytesLoader as SvgAssetLoader).colorMapper, isNull);
      final outline = find.byType(CardLogoOutline);
      if (background == Colors.white) {
        expect(
          tester.widget<CardLogoOutline>(outline).color,
          CardContrast.charcoal,
        );
        expect(find.byType(ImageFiltered), findsOneWidget);
      } else {
        expect(outline, findsNothing);
      }
    }
  });

  testWidgets('Visa and RuPay align by the same lower-right artwork edge', (
    tester,
  ) async {
    Offset? corner;
    for (final editing in [false, true]) {
      for (final network in [
        CardNetwork.visa,
        CardNetwork.rupay,
        CardNetwork.mastercard,
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 360,
                  height: 227,
                  child: WalletCardFace(
                    bank: null,
                    network: network,
                    categoryName: 'Debit',
                    nickname: '',
                    cardNumber: '•••• •••• •••• 4242',
                    cardholderName: 'CARDHOLDER',
                    expiryDate: '12/30',
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    onNetworkTap: editing ? () {} : null,
                  ),
                ),
              ),
            ),
          ),
        );
        final logo = find.byType(CardNetworkLogo);
        corner ??= tester.getBottomRight(logo);
        expect(tester.getBottomRight(logo), corner);
        expect(tester.getSize(logo).aspectRatio, greaterThan(1.2));
      }
    }
  });

  test('network SVG viewBoxes hug the visible artwork vertically', () async {
    for (final network in CardNetwork.values) {
      final asset = CardNetworkLogo.assetPath(network);
      if (asset == null) continue;
      final logo = await _renderLogo(asset);
      final occupiedRows = <int>{
        for (final p in logo)
          if (p.a > 32) p.y,
      };
      expect(occupiedRows.first, lessThanOrEqualTo(1), reason: asset);
      expect(
        logo.height - 1 - occupiedRows.last,
        lessThanOrEqualTo(1),
        reason: asset,
      );
    }
  });

  test('contrasting strokes appear only on clashing palette samples', () {
    for (final (asset, ink) in [
      ('assets/banks-logo-large/axis.svg', const Color(0xFFAE285D)),
      ('assets/banks-logo-large/yes.svg', const Color(0xFF005192)),
      ('assets/banks-logo-large/kotak.svg', const Color(0xFF003874)),
      ('assets/networks/visa.svg', const Color(0xFF1434CB)),
    ]) {
      expect(
        CardLogoContrast.outlineColor(asset, [ink]),
        Colors.white,
        reason: asset,
      );
    }
    expect(
      CardLogoContrast.outlineColor('assets/networks/visa.svg', [Colors.white]),
      isNull,
    );
  });

  test('starred artwork keeps the chosen treatment on catalog cards', () {
    for (final (asset, designId, network, usesWhite) in [
      ('banks-logo-large/icici.svg', 'gradient_blur_04', false, true),
      ('banks-logo-large/yes.svg', 'dual_tone_01', false, false),
      ('banks-logo-large/kotak.svg', 'monochrome_02', false, false),
      ('banks-logo-large/hdfc.svg', 'gradient_blur_05', false, false),
      ('banks-logo-large/federal.svg', 'designer_2_11', false, false),
      ('networks/visa.svg', 'dual_tone_11', true, true),
      ('networks/mastercard.svg', 'glassmorphism_02', true, false),
      ('networks/jcb.svg', 'dual_tone_08', true, false),
      ('networks/rupay.svg', 'dual_tone_09', true, true),
      ('networks/amex-small.svg', 'dual_tone_02', true, false),
      ('networks/discover.svg', 'dual_tone_03', true, true),
      ('networks/diners-club.svg', 'gradient_blur_07', true, false),
      ('networks/union-pay.svg', 'dual_tone_07', true, false),
      ('networks/maestro.svg', 'gradient_blur_08', true, false),
    ]) {
      final design = CardDesigns.getById(designId)!;
      final (issuer, scheme) = cardLogoBackgroundColors[design.assetPath]!;
      final scrim = design.foregroundColor == CardContrast.charcoal
          ? CardContrast.ivory
          : const Color(0xFF111318);
      final backgrounds = [
        for (final color in network ? scheme : issuer)
          Color.alphaBlend(
            scrim.withValues(
              alpha: design.foregroundScrimOpacity * (network ? .8 : .7),
            ),
            color,
          ),
      ];
      final treatment = CardLogoContrast.treatment(
        'assets/$asset',
        backgrounds,
      );
      expect(treatment.mapper, usesWhite ? isNotNull : isNull, reason: asset);
    }
  });

  test('Mastercard keeps its original artwork across light and dark cards', () {
    const asset = 'assets/networks/mastercard.svg';
    for (final design in CardDesigns.all) {
      final (_, swatches) = cardLogoBackgroundColors[design.assetPath]!;
      final treatment = CardLogoContrast.treatment(asset, swatches);
      expect(treatment.mapper, isNull, reason: design.id);
      expect(treatment.outline, isNull, reason: design.id);
    }
  });

  test('audit every catalog background against every issuer and network', () async {
    final issuers = <String>{
      for (final bank in Banks.all)
        ...[
          bank.logoPath,
          bank.logoPathSmall,
          bank.logoPathLarge,
        ].whereType<String>(),
      'assets/networks/amex.svg',
    };
    final networks = CardNetwork.values
        .map(CardNetworkLogo.assetPath)
        .whereType<String>()
        .toSet();
    final designs = CardDesigns.all;
    final backgroundPaths = designs.map((design) => design.assetPath).toSet();

    // Regenerate when assets are added or changed.
    if (Platform.environment['UPDATE_CARD_LOGO_COLORS'] == '1') {
      await _writeColors({...issuers, ...networks}, backgroundPaths);
      return;
    }

    expect(cardLogoEdgeColors.keys.toSet(), {...issuers, ...networks});
    expect(cardLogoBackgroundColors.keys.toSet(), backgroundPaths);
    var flaggedPairs = 0;
    final checked = <String, int>{};
    final outlined = <String, int>{};
    for (final design in designs) {
      final (issuerColors, networkColors) =
          cardLogoBackgroundColors[design.assetPath]!;
      final scrim = design.foregroundColor == CardContrast.charcoal
          ? CardContrast.ivory
          : const Color(0xFF111318);
      for (final (logos, swatches, strength) in [
        (issuers, issuerColors, 0.7),
        (networks, networkColors, 0.8),
      ]) {
        final colors = [
          for (final swatch in swatches)
            Color.alphaBlend(
              scrim.withValues(alpha: design.foregroundScrimOpacity * strength),
              swatch,
            ),
        ];
        for (final logo in logos) {
          checked.update(logo, (count) => count + 1, ifAbsent: () => 1);
          final outline = CardLogoContrast.outlineColor(logo, colors);
          final treatment = CardLogoContrast.treatment(logo, colors);
          if (treatment.mapper != null) {
            expect(outline, isNotNull, reason: logo);
            expect(treatment.outline, isNull, reason: logo);
            expect(
              colors.every(
                (color) => CardContrast.ratio(Colors.white, color) >= 3,
              ),
              isTrue,
              reason: '${design.id} / $logo',
            );
          } else {
            expect(treatment.outline, outline, reason: logo);
          }
          final insufficient = cardLogoEdgeColors[logo]!.any(
            (ink) =>
                colors
                    .where(
                      (c) =>
                          CardContrast.ratio(ink, c) <
                          CardLogoContrast.minimumContrast,
                    )
                    .length >
                colors.length / 2,
          );
          expect(
            outline != null,
            insufficient && logo != 'assets/networks/mastercard.svg',
            reason: '${design.id} / $logo',
          );
          if (outline == null) continue;
          flaggedPairs++;
          outlined.update(logo, (count) => count + 1, ifAbsent: () => 1);
          expect(
            colors.any((color) => CardContrast.ratio(outline, color) >= 2.5),
            isTrue,
            reason: '${design.id} / $logo',
          );
        }
      }
    }
    expect(flaggedPairs, greaterThan(0));
    expect(
      flaggedPairs,
      lessThan(designs.length * (issuers.length + networks.length)),
    );
    for (final path in [
      'assets/banks-logo-small/yes.svg',
      'assets/banks-logo-large/yes.svg',
      'assets/banks-logo-small/kotak.svg',
      'assets/banks-logo-large/kotak.svg',
      'assets/networks/visa.svg',
      'assets/networks/jcb.svg',
      'assets/networks/rupay.svg',
    ]) {
      expect(checked[path], designs.length, reason: path);
      expect(outlined[path], inInclusiveRange(1, designs.length), reason: path);
    }
    expect(checked['assets/networks/mastercard.svg'], designs.length);
    expect(outlined, isNot(contains('assets/networks/mastercard.svg')));
    debugPrint(
      'Audited ${designs.length} designs, ${issuers.length} issuer artworks, '
      '${networks.length} network artworks, and $flaggedPairs pairs with one contrast outline.',
    );
  });
}

Future<void> _writeColors(Set<String> logos, Set<String> backgrounds) async {
  final out = StringBuffer()
    ..writeln("import 'package:flutter/material.dart';")
    ..writeln()
    ..writeln(
      '// Generated by test/card_logo_contrast_test.dart from bundled artwork.',
    )
    ..writeln(
      '// Logo colors are sampled along exposed edges. Background colors are',
    )
    ..writeln(
      '// sampled in the issuer (upper left) and network (lower right) slots.',
    )
    ..writeln('const cardLogoEdgeColors = <String, List<Color>>{');
  for (final path in logos.toList()..sort()) {
    final pixels = await _renderLogo(path);
    final counts = <int, int>{};
    for (var y = 0; y < pixels.height; y++) {
      for (var x = 0; x < pixels.width; x++) {
        final pixel = pixels.getPixel(x, y);
        if (pixel.a < 224) continue;
        if (![(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)].any(
          ((int, int) point) => pixels.getPixelSafe(point.$1, point.$2).a < 72,
        )) {
          continue;
        }
        final rgb =
            (pixel.r.toInt() << 16) | (pixel.g.toInt() << 8) | pixel.b.toInt();
        counts.update(rgb, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final ranked = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final palette = <int, int>{};
    for (final entry in ranked) {
      // Keep nearby colors from filling the palette with antialiasing shades.
      final color = entry.key;
      final bin = color & 0xE0E0E0;
      palette.putIfAbsent(bin, () => color);
      if (palette.length == 10) break;
    }
    if (palette.isEmpty) throw StateError('Missing visible artwork in $path');
    out.writeln("  '$path': ${_colors(palette.values)},");
  }
  out
    ..writeln('};')
    ..writeln()
    ..writeln(
      'const cardLogoBackgroundColors = <String, (List<Color>, List<Color>)>{',
    );
  for (final path in backgrounds.toList()..sort()) {
    final pixels = img.decodeImage(File(path).readAsBytesSync())!;
    final issuer = _sample(pixels, CardLogoBackground.issuerRegion);
    final network = _sample(pixels, CardLogoBackground.networkRegion);
    out.writeln("  '$path': (${_colors(issuer)}, ${_colors(network)}),");
  }
  out.writeln('};');
  File('lib/data/card_logo_colors.dart').writeAsStringSync(out.toString());
}

String _colors(Iterable<int> values) =>
    '[${values.map((color) => 'Color(0x${(color | 0xFF000000).toRadixString(16).toUpperCase()})').join(', ')}]';

List<int> _sample(img.Image pixels, Rect region) {
  final colors = <int>[];
  for (var row = 0; row < 9; row++) {
    for (var column = 0; column < 11; column++) {
      final pixel = pixels.getPixel(
        ((region.left + region.width * column / 10) * pixels.width).round(),
        ((region.top + region.height * row / 8) * pixels.height).round(),
      );
      colors.add(
        (pixel.r.toInt() << 16) | (pixel.g.toInt() << 8) | pixel.b.toInt(),
      );
    }
  }
  colors.sort(
    (a, b) =>
        Color(a | 0xFF000000)
            .computeLuminance()
            .compareTo(Color(b | 0xFF000000).computeLuminance()),
  );
  return {
    for (final percentile in [.05, .25, .50, .75, .95])
      colors[((colors.length - 1) * percentile).round()],
  }.toList();
}

Future<img.Image> _renderLogo(String path) async {
  if (path.endsWith('.webp')) {
    final decoded = img.decodeImage(File(path).readAsBytesSync())!;
    return img.copyResize(
      decoded,
      width: 128,
      interpolation: img.Interpolation.average,
    );
  }
  final picture = await vg.loadPicture(SvgAssetLoader(path), null);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final scale = 160 / math.max(picture.size.width, picture.size.height);
  canvas.scale(scale);
  canvas.drawPicture(picture.picture);
  final raster = recorder.endRecording();
  picture.picture.dispose();
  final image = await raster.toImage(
    (picture.size.width * scale).ceil(),
    (picture.size.height * scale).ceil(),
  );
  raster.dispose();
  final data = (await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  ))!;
  final result = img.Image.fromBytes(
    width: image.width,
    height: image.height,
    bytes: data.buffer,
    bytesOffset: data.offsetInBytes,
    numChannels: 4,
  );
  image.dispose();
  return result;
}
