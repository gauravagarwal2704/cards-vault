import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/material.dart';

import '../data/card_designs.dart';
import '../models/card_image_placement.dart';
import 'card_custom_image.dart';
import 'card_background_reveal.dart';
import 'card_logo_contrast.dart';
import '../data/card_logo_colors.dart';
import '../utils/card_contrast.dart';
import '../utils/image_utils.dart';

/// Shared renderer for built-in, custom-gradient, and image card backgrounds.
/// Using one surface keeps the add/edit previews and saved wallet cards in sync.
class CardBackgroundSurface extends StatelessWidget {
  final CardDesign? design;
  final Object? revealKey;
  final int? customGradientStartColor;
  final int? customGradientEndColor;
  final double customGradientAngle;
  final String? customBackgroundImagePath;
  final double backgroundImageBlur;
  final CardImagePlacement backgroundImagePlacement;
  final Color fallbackPrimaryColor;
  final Color fallbackSecondaryColor;
  final BorderRadius borderRadius;
  final Widget child;
  final bool showShadow;

  const CardBackgroundSurface({
    super.key,
    this.design,
    this.revealKey,
    this.customGradientStartColor,
    this.customGradientEndColor,
    this.customGradientAngle = 135,
    this.customBackgroundImagePath,
    this.backgroundImageBlur = 0,
    this.backgroundImagePlacement = const CardImagePlacement(),
    required this.fallbackPrimaryColor,
    required this.fallbackSecondaryColor,
    required this.borderRadius,
    required this.child,
    this.showShadow = true,
  });

  Color get primaryColor {
    if (customGradientStartColor != null) {
      return Color(customGradientStartColor!);
    }
    return design?.primaryColor ?? fallbackPrimaryColor;
  }

  Color get secondaryColor {
    if (customGradientEndColor != null) {
      return Color(customGradientEndColor!);
    }
    return design?.secondaryColor ?? fallbackSecondaryColor;
  }

  @override
  Widget build(BuildContext context) {
    final imagePath = customBackgroundImagePath;
    final hasImage = imagePath != null && imagePath.isNotEmpty;
    final colors = <Color>[
      primaryColor,
      if (design?.accentColor != null && customGradientStartColor == null)
        design!.accentColor!,
      secondaryColor,
    ];
    final foreground =
        design?.foregroundColor ??
        (hasImage ? CardContrast.ivory : CardContrast.bestForeground(colors));
    final customGradientNeedsScrim =
        design == null &&
        !hasImage &&
        CardContrast.needsScrim(foreground, colors);
    final scrimOpacity = hasImage
        ? 0.32
        : design?.foregroundScrimOpacity ??
              (customGradientNeedsScrim ? 0.2 : 0);
    final scrimColor = foreground == CardContrast.charcoal
        ? CardContrast.ivory
        : const Color(0xFF111318);

    final catalogColors = cardLogoBackgroundColors[design?.assetPath];
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors,
      transform: GradientRotation(customGradientAngle * math.pi / 180),
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: (hasImage ? Colors.black : primaryColor).withValues(
                    alpha: 0.28,
                  ),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cacheWidth = ImageUtils.cardDisplayCacheWidth(
              constraints.maxWidth,
              MediaQuery.devicePixelRatioOf(context),
            );
            final size = constraints.biggest;
            List<Color> swatches(List<Color>? catalog, Rect area) {
              final colors = hasImage
                  ? const [Colors.black, Color(0xFF777777), Colors.white]
                  : catalog ?? _gradientSwatches(gradient, size, area);
              return [
                for (final color in colors)
                  Color.alphaBlend(
                    scrimColor.withValues(
                      alpha: scrimOpacity * (area.center.dy < 0.5 ? 0.7 : 0.8),
                    ),
                    color,
                  ),
              ];
            }

            return Stack(
              fit: StackFit.expand,
              children: [
                if (revealKey != null)
                  CardBackgroundReveal(
                    backgroundKey: revealKey!,
                    imageProvider: !hasImage && design == null
                        ? null
                        : ResizeImage.resizeIfNeeded(
                            cacheWidth,
                            null,
                            hasImage
                                ? FileImage(File(imagePath))
                                : AssetImage(design!.assetPath),
                          ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: _backgroundLayers(
                        hasImage,
                        gradient,
                        cacheWidth,
                        imagePath,
                        scrimOpacity,
                        scrimColor,
                      ),
                    ),
                  )
                else
                  ..._backgroundLayers(
                    hasImage,
                    gradient,
                    cacheWidth,
                    imagePath,
                    scrimOpacity,
                    scrimColor,
                  ),
                CardLogoBackground(
                  issuer: swatches(
                    catalogColors?.$1,
                    CardLogoBackground.issuerRegion,
                  ),
                  network: swatches(
                    catalogColors?.$2,
                    CardLogoBackground.networkRegion,
                  ),
                  child: child,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _backgroundLayers(
    bool hasImage,
    LinearGradient gradient,
    int? cacheWidth,
    String? imagePath,
    double scrimOpacity,
    Color scrimColor,
  ) => [
    if (hasImage)
      const ColoredBox(color: Color(0xFF111318))
    else
      DecoratedBox(decoration: BoxDecoration(gradient: gradient)),
    if (design != null && !hasImage)
      _buildImageLayer(
        Image.asset(
          design!.assetPath,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          filterQuality: FilterQuality.high,
          cacheWidth: cacheWidth,
        ),
        blur: design!.style == CardDesignStyle.image,
      ),
    if (hasImage)
      _buildImageLayer(
        CardCustomImage(
          path: imagePath!,
          placement: backgroundImagePlacement,
          cacheWidth: cacheWidth,
        ),
        blur: true,
      ),
    if (scrimOpacity > 0)
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              scrimColor.withValues(alpha: scrimOpacity * 0.82),
              scrimColor.withValues(alpha: scrimOpacity * 0.18),
              scrimColor.withValues(alpha: scrimOpacity),
            ],
          ),
        ),
      ),
  ];

  List<Color> _gradientSwatches(LinearGradient gradient, Size size, Rect area) {
    final rect = Offset.zero & size;
    if (rect.isEmpty || !size.isFinite) return gradient.colors;

    final transform = gradient.transform!.transform(rect)!;
    final start = MatrixUtils.transformPoint(transform, rect.topLeft);
    final end = MatrixUtils.transformPoint(transform, rect.bottomRight);
    final axis = end - start;
    Color sample(double x, double y) {
      final point = Offset(x * size.width, y * size.height) - start;
      final fraction =
          (point.dx * axis.dx + point.dy * axis.dy) / axis.distanceSquared;
      final segment = fraction.clamp(0.0, 1.0) * (gradient.colors.length - 1);
      final index = segment.floor().clamp(0, gradient.colors.length - 2);
      return Color.lerp(
        gradient.colors[index],
        gradient.colors[index + 1],
        segment - index,
      )!;
    }

    return [
      for (final x in [area.left, area.center.dx, area.right])
        for (final y in [area.top, area.center.dy, area.bottom]) sample(x, y),
    ];
  }

  Widget _buildImageLayer(Widget image, {required bool blur}) {
    final sigma = backgroundImageBlur.clamp(0.0, 12.0);
    if (!blur || sigma == 0) return image;

    return ImageFiltered(
      imageFilter: ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: TileMode.mirror,
      ),
      child: image,
    );
  }
}

/// The default Mastercard decoration shared by wallet and widget backgrounds.
class MastercardBackgroundPattern extends StatelessWidget {
  const MastercardBackgroundPattern({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final circleSize = constraints.maxHeight * 0.6;
          return Stack(
            children: [
              Positioned(
                left: 24,
                top: (constraints.maxHeight - circleSize) / 2 + 10,
                child: Container(
                  width: circleSize,
                  height: circleSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFE85D3F).withValues(alpha: 0.9),
                  ),
                ),
              ),
              Positioned(
                left: 24 + circleSize * 0.6,
                top: (constraints.maxHeight - circleSize) / 2 + 10,
                child: Container(
                  width: circleSize,
                  height: circleSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFE85D3F).withValues(alpha: 0.7),
                  ),
                ),
              ),
              Positioned(
                left: 24 + circleSize * 1.2,
                top: (constraints.maxHeight - circleSize) / 2 + 10,
                child: Container(
                  width: circleSize,
                  height: circleSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFE85D3F).withValues(alpha: 0.5),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
