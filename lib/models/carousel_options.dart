enum CarouselSwipe {
  precise('Precise'),
  balanced('Balanced'),
  gliding('Gliding');

  const CarouselSwipe(this.label);
  final String label;
}

enum CarouselSpacing {
  close('Close', 0.14, 0.68, 0.76),
  standard('Standard', 0.22, 1, 0.76),
  wide('Wide', 0.32, 1, 0.56);

  const CarouselSpacing(
    this.label,
    this.peekFraction,
    this.fitFraction,
    this.depthCompression,
  );
  final String label;
  final double peekFraction;
  final double fitFraction;
  final double depthCompression;
}

enum CarouselSize {
  small('Small', 0.74),
  standard('Standard', 0.85),
  large('Large', 0.94);

  const CarouselSize(this.label, this.widthFraction);
  final String label;
  final double widthFraction;
}

typedef CarouselOptions = ({
  CarouselSwipe swipe,
  CarouselSpacing spacing,
  CarouselSize size,
});

const CarouselOptions defaultCarouselOptions = (
  swipe: CarouselSwipe.balanced,
  spacing: CarouselSpacing.standard,
  size: CarouselSize.standard,
);
