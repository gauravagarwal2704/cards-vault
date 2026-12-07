import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/card_logo_colors.dart';
import '../utils/card_contrast.dart';

/// Background swatches under the two logo slots, after the card scrim.
class CardLogoBackground extends InheritedWidget {
  const CardLogoBackground({
    super.key,
    required this.issuer,
    required this.network,
    required super.child,
  });

  static const issuerRegion = Rect.fromLTRB(.04, .06, .42, .27);
  static const networkRegion = Rect.fromLTRB(.68, .71, .97, .97);

  final List<Color> issuer;
  final List<Color> network;

  static CardLogoBackground? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CardLogoBackground>();

  @override
  bool updateShouldNotify(CardLogoBackground oldWidget) =>
      !listEquals(issuer, oldWidget.issuer) ||
      !listEquals(network, oldWidget.network);
}

abstract final class CardLogoContrast {
  static const minimumContrast = 2.0;
  static const _minimumWhiteContrast = 3.0;

  // These issuer SVGs are single-ink artwork in both sizes.
  static const _whiteIssuerMarks = {
    'axis.svg',
    'deutsche.svg',
    'indusind.svg',
    'iob.svg',
    'southindian.svg',
  };
  static const _whiteNetworkMarks = {
    'assets/networks/discover.svg',
    'assets/networks/rupay.svg',
    'assets/networks/visa.svg',
  };
  static const _iciciLettering = Color(0xFF004A7F);

  static ({ColorMapper? mapper, Color? outline}) treatment(
    String asset,
    List<Color> backgrounds,
  ) {
    final outline = outlineColor(asset, backgrounds);
    if (outline == null ||
        backgrounds.any(
          (color) =>
              CardContrast.ratio(Colors.white, color) < _minimumWhiteContrast,
        )) {
      return (mapper: null, outline: outline);
    }
    if (asset == 'assets/banks-logo-large/icici.svg' &&
        _clashingSamples(_iciciLettering, backgrounds).length >
            backgrounds.length / 2) {
      return (
        mapper: const _WhiteLogoInk(only: _iciciLettering),
        outline: null,
      );
    }
    if (_whiteNetworkMarks.contains(asset) ||
        (asset.startsWith('assets/banks-logo-') &&
            _whiteIssuerMarks.contains(asset.split('/').last))) {
      return (mapper: const _WhiteLogoInk(), outline: null);
    }
    return (mapper: null, outline: outline);
  }

  /// Choose one contrasting stroke if an exposed logo color blends into most
  /// of the sampled area. Assess the stroke against both sides of the edge.
  static Color? outlineColor(String asset, List<Color> backgrounds) {
    if (backgrounds.isEmpty || asset == 'assets/networks/mastercard.svg') {
      return null;
    }

    final poorlySeparated = <Color>{};
    for (final ink in cardLogoEdgeColors[asset] ?? const <Color>[]) {
      final matches = _clashingSamples(ink, backgrounds);
      if (matches.length > backgrounds.length / 2) {
        poorlySeparated.add(ink);
        poorlySeparated.addAll(matches);
      }
    }
    if (poorlySeparated.isEmpty) return null;

    return CardContrast.bestForeground(poorlySeparated) == CardContrast.ivory
        ? Colors.white
        : CardContrast.charcoal;
  }

  static List<Color> _clashingSamples(Color ink, List<Color> backgrounds) =>
      backgrounds
          .where(
            (surface) => CardContrast.ratio(ink, surface) < minimumContrast,
          )
          .toList();
}

class _WhiteLogoInk extends ColorMapper {
  const _WhiteLogoInk({this.only});

  final Color? only;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) => only == null || (attributeName == 'fill' && color == only)
      ? Colors.white.withValues(alpha: color.a)
      : color;
}

class CardLogoOutline extends StatelessWidget {
  const CardLogoOutline({super.key, required this.color, required this.child});

  static const _radius = 0.75;

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              child: ImageFiltered(
                imageFilter: ImageFilter.dilate(
                  radiusX: _radius,
                  radiusY: _radius,
                ),
                child: child,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
