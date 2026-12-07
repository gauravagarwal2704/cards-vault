import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'wallet_card.dart';
import 'card_logo_contrast.dart';
import '../utils/card_network_utils.dart';

class CardNetworkLogo extends StatelessWidget {
  final String cardNumber;
  final double height;
  final CardNetwork? forceNetwork;
  final Color? backgroundColor;
  final double? maxWidth;
  final bool showPlaceholder;

  const CardNetworkLogo({
    super.key,
    required this.cardNumber,
    this.height = 24,
    this.forceNetwork,
    this.backgroundColor,
    this.maxWidth,
    this.showPlaceholder = false,
  });

  @override
  Widget build(BuildContext context) {
    final network = forceNetwork ?? CardNetworkUtils.detectNetwork(cardNumber);
    final logoPath = assetPath(network);

    if (logoPath == null) {
      if (showPlaceholder) {
        return Icon(
          Icons.credit_card_outlined,
          size: height.clamp(20, 28).toDouble(),
          color: backgroundColor == null
              ? null
              : ThemeData.estimateBrightnessForColor(backgroundColor!) ==
                    Brightness.dark
              ? Colors.white
              : Colors.black87,
        );
      }
      return SizedBox(height: height, width: height * 1.5);
    }

    final aspectRatio = _assetAspectRatio(network);
    // Keep the usual visual width of square-source marks. RuPay already used
    // a wide canvas and has its own width budget.
    final nominalWidth = network == CardNetwork.rupay ? height * 1.6 : height;
    final renderWidth = math.min(
      height * aspectRatio,
      math.min(maxWidth ?? nominalWidth, nominalWidth),
    );
    final surface = CardLogoBackground.of(context)?.network ?? const <Color>[];
    final (:mapper, :outline) = CardLogoContrast.treatment(logoPath, surface);
    final artwork = SvgPicture.asset(
      logoPath,
      colorMapper: mapper,
      width: renderWidth,
      height: renderWidth / aspectRatio,
      fit: BoxFit.contain,
    );
    return outline == null
        ? artwork
        : CardLogoOutline(color: outline, child: artwork);
  }

  /// Width over height of the tightly cropped artwork viewBox.
  double _assetAspectRatio(CardNetwork network) => switch (network) {
    CardNetwork.visa => 512 / 168,
    CardNetwork.mastercard || CardNetwork.maestro => 512 / 401,
    CardNetwork.discover => 512 / 84,
    CardNetwork.jcb => 512 / 397,
    CardNetwork.dinersClub => 512 / 358,
    CardNetwork.unionPay => 512 / 332,
    CardNetwork.rupay => 512 / 138,
    _ => 1,
  };

  static String? assetPath(CardNetwork network) {
    switch (network) {
      case CardNetwork.visa:
        return 'assets/networks/visa.svg';
      case CardNetwork.mastercard:
        return 'assets/networks/mastercard.svg';
      case CardNetwork.amex:
        return 'assets/networks/amex-small.svg';
      case CardNetwork.discover:
        return 'assets/networks/discover.svg';
      case CardNetwork.jcb:
        return 'assets/networks/jcb.svg';
      case CardNetwork.dinersClub:
        return 'assets/networks/diners-club.svg';
      case CardNetwork.unionPay:
        return 'assets/networks/union-pay.svg';
      case CardNetwork.rupay:
        return 'assets/networks/rupay.svg';
      case CardNetwork.maestro:
        return 'assets/networks/maestro.svg';
      case CardNetwork.gpay:
      case CardNetwork.unknown:
        return null;
    }
  }
}
