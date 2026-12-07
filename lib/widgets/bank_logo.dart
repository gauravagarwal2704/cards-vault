import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/banks.dart';
import '../theme/app_typography.dart';
import 'card_logo_contrast.dart';

class BankLogo extends StatelessWidget {
  static const String dummyLogoSmall = 'assets/banks-logo-small/dummy.svg';
  static const String dummyLogoLarge = dummyLogoSmall;

  /// Large logos that are wide wordmarks rather than square marks.
  /// Values are the asset aspect ratios (every large logo is 24 units tall),
  /// used to give the wordmark a correctly proportioned box rather than a
  /// square one.
  static const Map<String, double> _wideLogoAspectRatios = {
    'amex': 512 / 187,
    'axis': 95 / 24,
    'hdfc': 139 / 24,
    'yes': 67 / 24,
    'kotak': 81 / 24,
    'icici': 120 / 24,
    'federal': 78 / 24,
    'idfc': 68 / 24,
    'idbi': 115 / 24,
    'csb': 81 / 24,
    'dcb': 98 / 24,
    'pnb': 122 / 24,
    'psb': 88 / 24,
    'deutsche': 123 / 24,
  };

  final BankInfo? bank;
  final double size;
  final bool showFallback;
  final bool useSmall;
  final Color? backgroundColor;

  /// Upper bound for wide wordmarks.
  final double? maxWidth;

  const BankLogo({
    super.key,
    required this.bank,
    this.size = 24,
    this.showFallback = true,
    this.useSmall = true,
    this.backgroundColor,
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    if (bank == null) {
      return showFallback ? _buildFallback(null) : const SizedBox.shrink();
    }

    final bankId = bank!.id.toLowerCase();
    final logoPath = bankId == 'amex' && !useSmall
        ? 'assets/networks/amex.svg'
        : useSmall
        ? bank!.logoPathSmall ?? bank!.logoPath
        : bank!.logoPathLarge ?? bank!.logoPath;
    if (logoPath == null) {
      return showFallback ? _buildFallback(bank) : const SizedBox.shrink();
    }
    final aspectRatio = useSmall
        ? null
        : bank!.logoAspectRatio ?? _wideLogoAspectRatios[bankId];

    final surface =
        CardLogoBackground.of(context)?.issuer ?? [?backgroundColor];
    final (:mapper, :outline) = CardLogoContrast.treatment(logoPath, surface);
    final widthLimit = maxWidth ?? size * 4.5;
    final naturalWidth = size * (aspectRatio ?? 1);
    final logoWidth = naturalWidth > widthLimit ? widthLimit : naturalWidth;
    final logoHeight = logoWidth / (aspectRatio ?? 1);
    final artwork = logoPath.endsWith('.webp')
        ? Image.asset(
            logoPath,
            width: logoWidth,
            height: logoHeight,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => _buildFallback(bank),
          )
        : SvgPicture.asset(
            logoPath,
            colorMapper: mapper,
            width: logoWidth,
            height: logoHeight,
            fit: BoxFit.contain,
            placeholderBuilder: (context) => _buildFallback(bank),
            errorBuilder: (context, error, stackTrace) => _buildFallback(bank),
          );

    return outline == null
        ? artwork
        : CardLogoOutline(color: outline, child: artwork);
  }

  Widget _buildFallback(BankInfo? bankInfo) {
    final color = bankInfo?.primaryColor ?? Colors.grey;
    final short = bankInfo?.shortName ?? '?';
    final initials = short.length >= 2 ? short.substring(0, 2) : short;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(size / 4),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Center(
        child: Text(
          initials,
          style: AppTypography.style(
            fontSize: size * 0.4,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }
}
